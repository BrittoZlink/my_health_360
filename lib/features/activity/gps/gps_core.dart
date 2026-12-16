// Pure GPS tracking maths. No Flutter or plugin imports, so it is easy to test.

import 'dart:convert';
import 'dart:math' as math;

/// What is being tracked.
enum TrackMode {
  running('running', 'Running', 'run', true, true),
  cycling('cycling', 'Cycling', 'cycle', true, false),
  twoWheeler('two_wheeler', 'Two-wheeler', null, false, false),
  car('car', 'Car', null, false, false),
  bus('bus', 'Bus', null, false, false),
  train('train', 'Train', null, false, false);

  const TrackMode(this.id, this.label, this.workoutTypeId, this.showsCalories, this.usesPace);
  final String id;
  final String label;

  /// Id in the workout catalogue used when the session is saved as a workout
  /// (null = not exercise, so no calories and no workout entry).
  final String? workoutTypeId;
  final bool showsCalories;

  /// Running shows pace (min/km); the other modes show speed (km/h).
  final bool usesPace;

  /// A ride in a vehicle, not exercise.
  bool get isVehicle => switch (this) {
        running || cycling => false,
        twoWheeler || car || bus || train => true,
      };

  /// The user may be driving, so show the safety note.
  bool get isDriving => this == twoWheeler || this == car;

  /// Worst GPS accuracy (metres) that is still used. The signal is weaker
  /// inside a bus or a train coach.
  double get maxAccuracyM => this == bus || this == train ? 60 : 30;

  static TrackMode fromId(String id) =>
      TrackMode.values.firstWhere((m) => m.id == id, orElse: () => TrackMode.running);
}

class RoutePoint {
  const RoutePoint(this.lat, this.lon);
  final double lat;
  final double lon;
}

/// One GPS reading.
class Fix {
  const Fix({
    required this.lat,
    required this.lon,
    required this.time,
    this.alt,
    this.accuracy,
    this.speed,
  });
  final double lat;
  final double lon;
  final DateTime time;
  final double? alt; // metres
  final double? accuracy; // metres (radius)
  final double? speed; // metres per second as reported by the sensor
}

class KmSplit {
  const KmSplit(this.km, this.seconds);
  final int km; // 1 = first kilometre
  final int seconds; // moving time for that kilometre

  Map<String, dynamic> toJson() => {'k': km, 's': seconds};
  factory KmSplit.fromJson(Map<String, dynamic> j) =>
      KmSplit((j['k'] as num).toInt(), (j['s'] as num).toInt());
}

// ---- Distance, speed, pace -------------------------------------------------

double haversineM(double lat1, double lon1, double lat2, double lon2) {
  const r = 6371000.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLon = rad(lon2 - lon1);
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.sin(dLon / 2) * math.sin(dLon / 2);
  return 2 * r * math.asin(math.min(1, math.sqrt(a)));
}

double speedKmh(double distanceM, int seconds) =>
    seconds <= 0 ? 0 : distanceM / seconds * 3.6;

/// Seconds per kilometre, or null when there is no distance yet.
double? paceSecPerKm(double distanceM, int seconds) =>
    distanceM < 10 ? null : seconds / (distanceM / 1000);

String formatPace(double? secPerKm) {
  if (secPerKm == null || secPerKm.isNaN || secPerKm.isInfinite || secPerKm > 3599) return '--:--';
  final s = secPerKm.round();
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

String formatDuration(int seconds) {
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;
  final mm = m.toString().padLeft(2, '0');
  final ss = s.toString().padLeft(2, '0');
  return h > 0 ? '$h:$mm:$ss' : '$mm:$ss';
}

String formatKm(double metres) => (metres / 1000).toStringAsFixed(2);

// ---- Calories --------------------------------------------------------------

double _interp(double x, List<List<double>> table) {
  if (x <= table.first[0]) return table.first[1];
  if (x >= table.last[0]) return table.last[1];
  for (var i = 1; i < table.length; i++) {
    if (x <= table[i][0]) {
      final a = table[i - 1];
      final b = table[i];
      return a[1] + (b[1] - a[1]) * (x - a[0]) / (b[0] - a[0]);
    }
  }
  return table.last[1];
}

/// MET of running at [kmh] (Compendium of Physical Activities, smoothed).
double runningMet(double kmh) => _interp(kmh, const [
      [4.0, 3.5],
      [6.4, 6.0],
      [8.0, 8.3],
      [9.7, 9.8],
      [11.3, 11.0],
      [12.9, 11.8],
      [14.5, 12.8],
      [16.1, 14.5],
    ]);

/// MET of cycling at [kmh].
double cyclingMet(double kmh) => _interp(kmh, const [
      [8.0, 3.5],
      [16.0, 4.0],
      [19.0, 6.8],
      [22.0, 8.0],
      [25.0, 10.0],
      [30.0, 12.0],
      [35.0, 15.8],
    ]);

/// MET for a mode at an average speed; null for modes without calories.
double? metFor(TrackMode mode, double avgKmh) => switch (mode) {
      TrackMode.running => runningMet(avgKmh),
      TrackMode.cycling => cyclingMet(avgKmh),
      TrackMode.twoWheeler || TrackMode.car || TrackMode.bus || TrackMode.train => null,
    };

/// Calories = MET x weight (kg) x hours.
double kcalFor({required double met, required double weightKg, required int seconds}) =>
    met * weightKg * seconds / 3600;

// ---- Splits ----------------------------------------------------------------

/// Records the moving time of every completed kilometre.
class SplitTracker {
  final List<KmSplit> splits = [];
  double _dist = 0;
  int _time = 0;
  int _lastSplitTime = 0;

  /// [segmentM] metres were covered; [movingSec] is the total moving time at
  /// the end of the segment. Boundaries inside the segment are interpolated.
  void add(double segmentM, int movingSec) {
    final startDist = _dist;
    final startTime = _time;
    _dist += segmentM;
    _time = movingSec;
    var next = (splits.length + 1) * 1000.0;
    while (segmentM > 0 && _dist >= next) {
      final frac = (next - startDist) / segmentM;
      final tAtBoundary = startTime + ((movingSec - startTime) * frac).round();
      splits.add(KmSplit(splits.length + 1, tAtBoundary - _lastSplitTime));
      _lastSplitTime = tAtBoundary;
      next += 1000;
    }
  }
}

// ---- Elevation -------------------------------------------------------------

/// Adds up climbing from noisy altitude readings (low-pass filter plus a 1 m
/// dead band so GPS altitude jitter does not count as climbing).
class ElevationTracker {
  double? _smooth;
  double? _ref;
  double gainM = 0;

  void add(double altitudeM) {
    final s = _smooth == null ? altitudeM : _smooth! + 0.25 * (altitudeM - _smooth!);
    _smooth = s;
    final r = _ref;
    if (r == null) {
      _ref = s;
    } else if (s - r >= 1) {
      gainM += s - r;
      _ref = s;
    } else if (r - s >= 1) {
      _ref = s;
    }
  }
}

// ---- Auto-pause ------------------------------------------------------------

/// Decides that the user has stopped (waiting at a signal, tying a shoe) when
/// no movement was seen for [after].
class AutoPauseDetector {
  AutoPauseDetector({this.after = const Duration(seconds: 8)});
  Duration after;
  DateTime? _lastMove;

  void onMove(DateTime t) => _lastMove = t;
  void reset(DateTime t) => _lastMove = t;

  bool isPaused(DateTime now) {
    final m = _lastMove;
    return m != null && now.difference(m) >= after;
  }
}

// ---- GPS reading interval --------------------------------------------------

/// Without a usable reading for this long, the speed on screen is out of date
/// and is shown as 0. Grows with the interval chosen by the user.
Duration staleAfter(int intervalSec) => Duration(seconds: math.max(6, intervalSec * 2 + 2));

/// How long without movement before auto-pause stops the timer.
Duration autoPauseAfter(int intervalSec) => Duration(seconds: math.max(8, intervalSec * 2 + 2));

// ---- Route storage ---------------------------------------------------------

/// Compact route text: coordinates to 5 decimals (about 1 m), stored as
/// integers with each point as a difference from the previous one.
String encodeRoute(List<RoutePoint> pts) {
  final out = <int>[];
  var pl = 0, po = 0;
  for (final p in pts) {
    final la = (p.lat * 1e5).round();
    final lo = (p.lon * 1e5).round();
    out
      ..add(la - pl)
      ..add(lo - po);
    pl = la;
    po = lo;
  }
  return jsonEncode(out);
}

List<RoutePoint> decodeRoute(String? raw) {
  if (raw == null || raw.isEmpty) return const [];
  try {
    final list = (jsonDecode(raw) as List<dynamic>).cast<num>();
    final pts = <RoutePoint>[];
    var la = 0, lo = 0;
    for (var i = 0; i + 1 < list.length; i += 2) {
      la += list[i].toInt();
      lo += list[i + 1].toInt();
      pts.add(RoutePoint(la / 1e5, lo / 1e5));
    }
    return pts;
  } catch (_) {
    return const [];
  }
}

// ---- Session accumulator ---------------------------------------------------

/// Turns raw GPS fixes into distance, speed, splits, elevation and a route.
class SessionAccumulator {
  SessionAccumulator({
    this.maxAccuracyM = 30,
    this.maxSpeedMps = 60,
    this.minMoveM = 3,
    this.routeStepM = 8,
    this.stillKmh = 1,
    this.stillSlack = 1,
  });

  factory SessionAccumulator.forMode(TrackMode m) => SessionAccumulator(
        maxAccuracyM: m.maxAccuracyM,
        stillKmh: m.isVehicle ? 2 : 1,
        stillSlack: m.isVehicle ? 2 : 1,
      );

  final double maxAccuracyM;
  final double maxSpeedMps;
  final double minMoveM;
  final double routeStepM;

  /// Speeds below this are shown as 0.
  final double stillKmh;

  /// While the sensor reports (almost) no speed, a position change within
  /// [stillSlack] x the GPS accuracy is drift, not movement.
  final double stillSlack;

  double distanceM = 0;
  double currentSpeedKmh = 0;
  double maxSpeedKmh = 0;
  final route = <RoutePoint>[];
  final splitTracker = SplitTracker();
  final elevation = ElevationTracker();

  Fix? _last;
  RoutePoint? _lastRoute;
  DateTime? _lastGood;

  /// The phone has reported a speed at least once.
  bool _hasSpeedSensor = false;
  int _accepted = 0;

  /// Readings good enough to trust, whether or not they added distance.
  int goodFixes = 0;

  List<KmSplit> get splits => splitTracker.splits;
  double get elevationGainM => elevation.gainM;

  /// Forget the last fix, e.g. after a pause, so the gap does not count as distance.
  void breakSegment() => _last = null;

  /// No reading arrived for a while: the last speed is no longer true.
  void signalLost() => currentSpeedKmh = 0;

  void _updateSpeed(double raw, double sinceLastS) {
    if (raw < stillKmh) {
      currentSpeedKmh = 0;
    } else if (currentSpeedKmh == 0 || sinceLastS >= 5) {
      currentSpeedKmh = raw; // readings far apart: averaging would lag behind
    } else {
      currentSpeedKmh = currentSpeedKmh * 0.5 + raw * 0.5;
    }
  }

  /// Returns true when the fix was used. [movingSec] = moving time so far.
  bool addFix(Fix f, int movingSec) {
    final acc = f.accuracy;
    if (acc != null && acc > maxAccuracyM) return false;

    final last = _last;
    if (last == null) {
      _last = f;
      _lastGood = f.time;
      goodFixes++;
      _accepted++;
      _addRoute(f);
      if (f.alt != null) elevation.add(f.alt!);
      return true;
    }

    final dt = f.time.difference(last.time).inMilliseconds / 1000;
    if (dt <= 0) return false;
    final d = haversineM(last.lat, last.lon, f.lat, f.lon);
    if (d / dt > maxSpeedMps) return false; // a GPS jump

    final sinceLastS = f.time.difference(_lastGood ?? last.time).inMilliseconds / 1000;
    _lastGood = f.time;
    goodFixes++;

    // Phones that do not report a speed send 0, the same as standing still.
    final sensor = f.speed ?? 0;
    if (sensor > 0) _hasSpeedSensor = true;
    if (sensor < 0.5 && d < math.max(minMoveM, (acc ?? 0) * stillSlack)) {
      // Standing still: ignore the drift and show zero speed. The last position
      // is kept, so no distance is lost when moving off again.
      // Without a speed sensor, give a slow walker time to cover the distance.
      if (_hasSpeedSensor || dt >= 10) currentSpeedKmh = 0;
      return false;
    }
    if (d < minMoveM) {
      // Moving slowly: wait for more distance but keep the speed up to date.
      _updateSpeed(sensor * 3.6, sinceLastS);
      return false;
    }

    distanceM += d;
    _updateSpeed(sensor > 0 ? sensor * 3.6 : d / dt * 3.6, sinceLastS);
    _accepted++;
    if (_accepted >= 4 && (acc == null || acc <= 20) && currentSpeedKmh > maxSpeedKmh) {
      maxSpeedKmh = currentSpeedKmh;
    }
    splitTracker.add(d, movingSec);
    if (f.alt != null) elevation.add(f.alt!);
    _addRoute(f);
    _last = f;
    return true;
  }

  void _addRoute(Fix f) {
    final lr = _lastRoute;
    if (lr == null || haversineM(lr.lat, lr.lon, f.lat, f.lon) >= routeStepM) {
      final p = RoutePoint(f.lat, f.lon);
      route.add(p);
      _lastRoute = p;
    }
  }
}
