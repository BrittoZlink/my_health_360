import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_health_360/features/vitals/ppg.dart';

/// Camera-like frames: jittery timing around 30 fps, pulse + drift + noise.
List<PpgSample> synth({
  required double bpm,
  double seconds = 25,
  double noise = 0.3,
  double drift = 4,
  double amp = 2,
  int seed = 7,
}) {
  final rnd = math.Random(seed);
  final out = <PpgSample>[];
  var t = 0.0;
  while (t < seconds) {
    final pulse = amp * math.sin(2 * math.pi * bpm / 60 * t);
    final slow = drift * math.sin(2 * math.pi * 0.05 * t);
    final n = (rnd.nextDouble() - 0.5) * 2 * noise;
    // Red drops with each beat; the sample value is brightness.
    out.add(PpgSample(t, 180 - pulse + slow + n));
    t += (1 / 30) + (rnd.nextDouble() - 0.5) * 0.01;
  }
  return out;
}

void main() {
  group('Ppg.analyze', () {
    test('72 bpm sine with noise reads 72 +- 3', () {
      final r = Ppg.analyze(synth(bpm: 72));
      expect(r.ok, isTrue);
      expect(r.bpm, closeTo(72, 3));
      expect(r.confidence, greaterThan(0.6));
    });

    test('works across the resting range', () {
      for (final bpm in [52.0, 64.0, 90.0, 110.0, 135.0]) {
        final r = Ppg.analyze(synth(bpm: bpm, seed: bpm.round()));
        expect(r.bpm, closeTo(bpm, 3), reason: '$bpm bpm');
      }
    });

    test('a flat signal is rejected', () {
      final flat = [for (var i = 0; i < 900; i++) PpgSample(i / 30, 200)];
      final r = Ppg.analyze(flat);
      expect(r.ok, isFalse);
      expect(r.issue, PpgIssue.noSignal);
    });

    test('pure noise is not turned into a confident reading', () {
      final rnd = math.Random(3);
      final noise = [
        for (var i = 0; i < 900; i++) PpgSample(i / 30, 150 + rnd.nextDouble() * 6),
      ];
      final r = Ppg.analyze(noise);
      expect(r.ok && r.confidence > 0.6, isFalse);
    });

    test('too short a recording is rejected', () {
      final r = Ppg.analyze(synth(bpm: 72, seconds: 8));
      expect(r.issue, PpgIssue.tooShort);
    });

    test('a slow drift in brightness alone is not a heartbeat', () {
      final drift = [
        for (var i = 0; i < 900; i++) PpgSample(i / 30, 150 + 10 * math.sin(i / 200)),
      ];
      expect(Ppg.analyze(drift).ok, isFalse);
    });
  });

  group('Ppg helpers', () {
    test('finger detection needs a bright, strongly red frame', () {
      expect(Ppg.fingerPresent(const Rgb(230, 60, 40)), isTrue);
      expect(Ppg.fingerPresent(const Rgb(120, 110, 100)), isFalse); // bare scene
      expect(Ppg.fingerPresent(const Rgb(40, 5, 5)), isFalse); // too dark
    });

    test('yuvToRgb of neutral grey stays grey', () {
      final c = Ppg.yuvToRgb(128, 128, 128);
      expect(c.r, closeTo(128, 1));
      expect(c.g, closeTo(128, 1));
      expect(c.b, closeTo(128, 1));
    });

    test('resample gives an even 30 Hz grid', () {
      final r = Ppg.resample([const PpgSample(0, 0), const PpgSample(1, 30)]);
      expect(r.length, 31);
      expect(r[15], closeTo(15, 1e-9));
    });

    test('resting categories', () {
      expect(Ppg.restingCategory(72), 'Typical resting range');
      expect(Ppg.restingCategory(110), startsWith('High'));
    });

    test('liveWave is normalised', () {
      final w = Ppg.liveWave(synth(bpm: 72, seconds: 12));
      expect(w, isNotEmpty);
      expect(w.every((v) => v >= -1 && v <= 1), isTrue);
    });
  });
}
