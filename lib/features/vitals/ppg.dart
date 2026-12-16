// Camera heart rate (photoplethysmography, PPG) signal processing.
// Pure Dart, no Flutter imports, so it is easy to unit test.
//
// A fingertip over the camera lens with the torch on gets slightly darker with
// every heartbeat (more blood = more light absorbed). The app records the mean
// red brightness of every camera frame; this file turns that signal into beats
// per minute and says how much to trust the answer. It is a wellness estimate,
// not a medical measurement.

import 'dart:math' as math;

/// One camera frame: time in seconds and the mean red (or luma) value.
class PpgSample {
  const PpgSample(this.t, this.value);
  final double t;
  final double value;
}

enum PpgIssue {
  /// Not enough recording time yet.
  tooShort,

  /// The signal is flat: finger not covering the lens, or no light change.
  noSignal,

  /// Beats are too irregular to read (finger moved, pressed too hard or light).
  unstable,

  /// The result is outside what a resting phone reading can be (40 to 200 bpm).
  outOfRange,
}

class PpgResult {
  const PpgResult({this.bpm, this.confidence = 0, this.issue, this.beats = 0});
  final int? bpm;

  /// 0 (do not trust) to 1 (clean signal).
  final double confidence;
  final PpgIssue? issue;
  final int beats;

  bool get ok => bpm != null && issue == null;
}

/// Colour of one pixel/frame average as red, green, blue (0..255).
class Rgb {
  const Rgb(this.r, this.g, this.b);
  final double r;
  final double g;
  final double b;
}

class Ppg {
  Ppg._();

  static const sampleRate = 30.0; // Hz, resampled
  static const minSeconds = 15.0;
  static const minBpm = 40;
  static const maxBpm = 200;

  /// YUV (BT.601, as used by Android cameras) to RGB.
  static Rgb yuvToRgb(double y, double u, double v) {
    double c(double x) => x.clamp(0, 255).toDouble();
    return Rgb(
      c(y + 1.402 * (v - 128)),
      c(y - 0.344136 * (u - 128) - 0.714136 * (v - 128)),
      c(y + 1.772 * (u - 128)),
    );
  }

  /// True when the frame looks like a fingertip lit by the torch: bright and
  /// strongly red. A bare lens shows a scene with similar red, green and blue.
  static bool fingerPresent(Rgb c) => c.r > 90 && c.r > 1.5 * c.g && c.r > 1.8 * c.b;

  /// Resamples irregular camera frames to an even [sampleRate] by linear
  /// interpolation. Returns an empty list for fewer than 2 samples.
  static List<double> resample(List<PpgSample> samples) {
    if (samples.length < 2) return const [];
    final t0 = samples.first.t;
    final dur = samples.last.t - t0;
    if (dur <= 0) return const [];
    final n = (dur * sampleRate).floor() + 1;
    final out = List<double>.filled(n, 0);
    var j = 0;
    for (var i = 0; i < n; i++) {
      final t = t0 + i / sampleRate;
      while (j < samples.length - 2 && samples[j + 1].t < t) {
        j++;
      }
      final a = samples[j];
      final b = samples[j + 1];
      final span = b.t - a.t;
      final f = span <= 0 ? 0.0 : ((t - a.t) / span).clamp(0.0, 1.0);
      out[i] = a.value + (b.value - a.value) * f;
    }
    return out;
  }

  static List<double> _movingAverage(List<double> x, int window) {
    if (x.isEmpty) return const [];
    final w = math.max(1, window);
    final out = List<double>.filled(x.length, 0);
    var sum = 0.0;
    final half = w ~/ 2;
    // Centred window, shrinking at the edges.
    var lo = 0;
    var hi = -1;
    for (var i = 0; i < x.length; i++) {
      final nlo = math.max(0, i - half);
      final nhi = math.min(x.length - 1, i + half);
      while (hi < nhi) {
        hi++;
        sum += x[hi];
      }
      while (lo < nlo) {
        sum -= x[lo];
        lo++;
      }
      out[i] = sum / (hi - lo + 1);
    }
    return out;
  }

  /// Band-pass (about 0.7 to 3.5 Hz = 42 to 210 bpm): subtract a 1.5 s moving
  /// average (removes drift and brightness changes), then smooth with a 0.13 s
  /// average (removes camera noise). The sign is flipped so that a heartbeat
  /// (more blood, darker image) is a peak.
  static List<double> bandpass(List<double> resampled) {
    if (resampled.length < 10) return const [];
    final slow = _movingAverage(resampled, (1.5 * sampleRate).round() | 1);
    final detrended = [for (var i = 0; i < resampled.length; i++) slow[i] - resampled[i]];
    return _movingAverage(detrended, 5);
  }

  static double _std(List<double> x) {
    if (x.length < 2) return 0;
    final m = x.reduce((a, b) => a + b) / x.length;
    var s = 0.0;
    for (final v in x) {
      s += (v - m) * (v - m);
    }
    return math.sqrt(s / x.length);
  }

  static double _median(List<double> x) {
    final s = [...x]..sort();
    final n = s.length;
    return n.isOdd ? s[n ~/ 2] : (s[n ~/ 2 - 1] + s[n ~/ 2]) / 2;
  }

  /// Peak positions in samples (sub-sample precision by parabolic fit).
  static List<double> findPeaks(List<double> f) {
    final sd = _std(f);
    if (sd <= 0) return const [];
    final minGap = (60 / maxBpm * sampleRate).floor(); // refractory period
    final peaks = <double>[];
    var lastIdx = -minGap;
    for (var i = 1; i < f.length - 1; i++) {
      if (f[i] > f[i - 1] && f[i] >= f[i + 1] && f[i] > 0.3 * sd) {
        if (i - lastIdx < minGap) {
          // Keep the taller of two close peaks.
          if (peaks.isNotEmpty && f[i] > f[lastIdx]) {
            peaks.removeLast();
          } else {
            continue;
          }
        }
        final a = f[i - 1], b = f[i], c = f[i + 1];
        final den = a - 2 * b + c;
        final off = den == 0 ? 0.0 : 0.5 * (a - c) / den;
        peaks.add(i + off.clamp(-0.5, 0.5));
        lastIdx = i;
      }
    }
    return peaks;
  }

  /// Full pipeline: samples (any frame rate) to a [PpgResult].
  static PpgResult analyze(List<PpgSample> samples) {
    if (samples.length < 2 || samples.last.t - samples.first.t < minSeconds) {
      return const PpgResult(issue: PpgIssue.tooShort);
    }
    final resampled = resample(samples);
    final raw = _std(resampled);
    final f = bandpass(resampled);
    // Skip the first and last second: the filter is not settled at the edges.
    final skip = sampleRate.round();
    if (f.length <= 2 * skip + 10) return const PpgResult(issue: PpgIssue.tooShort);
    final core = f.sublist(skip, f.length - skip);
    final sd = _std(core);
    // A flat line (or a signal with almost no pulse compared to its noise floor).
    if (raw < 1e-6 || sd < 0.05) return const PpgResult(issue: PpgIssue.noSignal);

    final peaks = findPeaks(core);
    if (peaks.length < 6) {
      return PpgResult(issue: PpgIssue.unstable, beats: peaks.length);
    }
    final intervals = <double>[
      for (var i = 1; i < peaks.length; i++) (peaks[i] - peaks[i - 1]) / sampleRate,
    ];
    final med = _median(intervals);
    // Throw away missed or doubled beats (far from the typical interval).
    final good = intervals.where((x) => x > 0.7 * med && x < 1.3 * med).toList();
    if (good.length < 5) return PpgResult(issue: PpgIssue.unstable, beats: peaks.length);
    final mean = good.reduce((a, b) => a + b) / good.length;
    final bpm = (60 / mean).round();
    final cv = _std(good) / mean; // beat to beat variation
    final keptRatio = good.length / intervals.length;

    if (bpm < minBpm || bpm > maxBpm) {
      return PpgResult(issue: PpgIssue.outOfRange, bpm: bpm, beats: peaks.length);
    }
    // Resting heart rhythm varies by a few percent; a lot more means noise.
    if (cv > 0.2 || keptRatio < 0.6) {
      return PpgResult(issue: PpgIssue.unstable, beats: peaks.length, confidence: 0.2);
    }
    final steadiness = (1 - cv / 0.2).clamp(0.0, 1.0);
    final confidence = (0.6 * steadiness + 0.4 * keptRatio).clamp(0.0, 1.0);
    return PpgResult(bpm: bpm, confidence: confidence, beats: peaks.length);
  }

  /// Text for a confidence value.
  static String confidenceLabel(double c) =>
      c >= 0.75 ? 'Good signal' : (c >= 0.5 ? 'Fair signal' : 'Weak signal');

  /// Wellness (not medical) label for an adult resting rate.
  static String restingCategory(int bpm) {
    if (bpm < 50) return 'Low (common in very fit people)';
    if (bpm < 60) return 'Slightly low';
    if (bpm <= 100) return 'Typical resting range';
    return 'High for resting';
  }

  /// Short, normalised waveform for drawing live (last [seconds] of the signal).
  static List<double> liveWave(List<PpgSample> samples, {double seconds = 6}) {
    if (samples.length < 20) return const [];
    final last = samples.last.t;
    final recent = samples.where((s) => s.t >= last - seconds - 2).toList();
    final f = bandpass(resample(recent));
    if (f.isEmpty) return const [];
    final keep = math.min(f.length, (seconds * sampleRate).round());
    final w = f.sublist(f.length - keep);
    final sd = _std(w);
    if (sd <= 0) return List<double>.filled(w.length, 0);
    return [for (final v in w) (v / (3 * sd)).clamp(-1.0, 1.0)];
  }
}
