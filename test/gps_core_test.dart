import 'package:flutter_test/flutter_test.dart';
import 'package:my_health_360/features/activity/gps/gps_core.dart';
import 'package:my_health_360/features/activity/gps/tracking_models.dart';
import 'package:my_health_360/features/activity/workout_catalog.dart';

Fix fix(double lat, double lon, int sec, {double? acc = 5, double? speed, double? alt}) => Fix(
      lat: lat,
      lon: lon,
      time: DateTime(2026, 12, 16, 7).add(Duration(seconds: sec)),
      accuracy: acc,
      speed: speed,
      alt: alt,
    );

void main() {
  const lat0 = 12.9716, lon0 = 77.5946;

  group('Distance, pace and format', () {
    test('haversine', () {
      expect(haversineM(0, 0, 1, 0), closeTo(111195, 150));
      expect(haversineM(lat0, lon0, lat0, lon0), 0);
      // 0.0001 degree of latitude is about 11.1 m
      expect(haversineM(lat0, lon0, lat0 + 0.0001, lon0), closeTo(11.12, 0.1));
    });

    test('speed, pace and text', () {
      expect(speedKmh(5000, 1800), closeTo(10, 1e-9));
      expect(speedKmh(100, 0), 0);
      expect(paceSecPerKm(5000, 1800), closeTo(360, 1e-9));
      expect(paceSecPerKm(5, 10), isNull);
      expect(formatPace(360), '6:00');
      expect(formatPace(365.4), '6:05');
      expect(formatPace(null), '--:--');
      expect(formatDuration(59), '00:59');
      expect(formatDuration(3725), '1:02:05');
      expect(formatKm(5234), '5.23');
    });
  });

  group('Calories', () {
    test('MET depends on speed', () {
      expect(runningMet(9.7), closeTo(9.8, 1e-9));
      expect(runningMet(5), lessThan(runningMet(10)));
      expect(runningMet(30), runningMet(16.1)); // clamped
      expect(cyclingMet(16), 4.0);
      expect(cyclingMet(25), 10.0);
      expect(cyclingMet(20), greaterThan(cyclingMet(17)));
      expect(metFor(TrackMode.twoWheeler, 40), isNull);
      expect(metFor(TrackMode.running, 10), isNotNull);
    });

    test('kcal = MET x kg x hours', () {
      expect(kcalFor(met: 10, weightKg: 70, seconds: 1800), closeTo(350, 1e-9));
    });

    test('only running and cycling make workout entries and show calories', () {
      expect(TrackMode.running.workoutTypeId, 'run');
      expect(TrackMode.cycling.workoutTypeId, 'cycle');
      expect(TrackMode.twoWheeler.workoutTypeId, isNull);
      expect(TrackMode.twoWheeler.showsCalories, isFalse);
      expect(TrackMode.running.usesPace, isTrue);
    });
  });

  group('Splits', () {
    test('interpolates the moment each kilometre is passed', () {
      final t = SplitTracker();
      t.add(400, 120);
      t.add(400, 240);
      expect(t.splits, isEmpty);
      t.add(400, 360); // 800 -> 1200 m, boundary half way: 240 + 60 = 300 s
      expect(t.splits.length, 1);
      expect(t.splits.first.seconds, 300);
      t.add(800, 660); // reaches 2000 m exactly at 660 s
      expect(t.splits.length, 2);
      expect(t.splits[1].seconds, 360);
    });

    test('one long segment can complete several kilometres', () {
      final t = SplitTracker();
      t.add(2500, 750);
      expect(t.splits.map((s) => s.seconds), [300, 300]);
    });
  });

  group('Elevation', () {
    test('GPS altitude noise is not counted as climbing', () {
      final e = ElevationTracker();
      for (var i = 0; i < 40; i++) {
        e.add(100 + (i.isEven ? 0.4 : -0.4));
      }
      expect(e.gainM, lessThan(1));
    });

    test('a real climb is counted', () {
      final e = ElevationTracker();
      for (var i = 0; i <= 40; i++) {
        e.add(100 + i * 0.5); // 100 -> 120 m
      }
      expect(e.gainM, inInclusiveRange(10, 20.5));
    });
  });

  group('Auto-pause', () {
    test('pauses after standing still and resumes on movement', () {
      final a = AutoPauseDetector();
      final t0 = DateTime(2026, 12, 16, 7);
      a.onMove(t0);
      expect(a.isPaused(t0.add(const Duration(seconds: 5))), isFalse);
      expect(a.isPaused(t0.add(const Duration(seconds: 9))), isTrue);
      a.onMove(t0.add(const Duration(seconds: 10)));
      expect(a.isPaused(t0.add(const Duration(seconds: 11))), isFalse);
    });
  });

  group('Session accumulator (GPS filter)', () {
    test('adds up distance, speed and route', () {
      final acc = SessionAccumulator();
      var lat = lat0;
      for (var i = 0; i <= 30; i++) {
        expect(acc.addFix(fix(lat, lon0, i * 2, speed: 2.8), i * 2), isTrue);
        lat += 0.00005; // 5.56 m every 2 s
      }
      expect(acc.distanceM, closeTo(30 * 5.56, 5));
      expect(acc.currentSpeedKmh, closeTo(10.1, 0.5));
      expect(acc.maxSpeedKmh, greaterThan(9));
      expect(acc.route.length, lessThan(25)); // a point only every 8 m
      expect(acc.route.length, greaterThan(10));
    });

    test('drops fixes with poor accuracy', () {
      final acc = SessionAccumulator();
      acc.addFix(fix(lat0, lon0, 0), 0);
      expect(acc.addFix(fix(lat0 + 0.001, lon0, 2, acc: 50), 2), isFalse);
      expect(acc.distanceM, 0);
    });

    test('drops GPS jumps (over 60 m/s)', () {
      final acc = SessionAccumulator();
      acc.addFix(fix(lat0, lon0, 0), 0);
      expect(acc.addFix(fix(lat0 + 0.01, lon0, 2), 2), isFalse); // 1.1 km in 2 s
      expect(acc.distanceM, 0);
    });

    test('ignores jitter under 3 m but keeps slow real movement', () {
      final acc = SessionAccumulator();
      acc.addFix(fix(lat0, lon0, 0), 0);
      expect(acc.addFix(fix(lat0 + 0.00001, lon0, 2, speed: 0.1), 2), isFalse); // 1.1 m
      expect(acc.distanceM, 0);
      expect(acc.currentSpeedKmh, 0);
      // The jitter fix was not stored, so the next fix measures from the start.
      expect(acc.addFix(fix(lat0 + 0.00005, lon0, 20, speed: 0.3), 20), isTrue);
      expect(acc.distanceM, closeTo(5.56, 0.2));
    });

    test('a pause does not add the gap as distance', () {
      final acc = SessionAccumulator();
      acc.addFix(fix(lat0, lon0, 0), 0);
      acc.addFix(fix(lat0 + 0.00005, lon0, 2), 2);
      final before = acc.distanceM;
      acc.breakSegment(); // paused, user walked away
      acc.addFix(fix(lat0 + 0.002, lon0, 600), 3);
      expect(acc.distanceM, before);
    });

    test('creates a split for every kilometre', () {
      final acc = SessionAccumulator();
      var lat = lat0;
      var sec = 0;
      acc.addFix(fix(lat, lon0, 0), 0);
      for (var i = 0; i < 300; i++) {
        lat += 0.00005; // 5.56 m
        sec += 2;
        acc.addFix(fix(lat, lon0, sec, speed: 2.8), sec);
      }
      expect(acc.distanceM, closeTo(1668, 15));
      expect(acc.splits.length, 1);
      expect(acc.splits.first.seconds, closeTo(360, 10));
    });
  });

  group('Route storage', () {
    test('encode and decode keeps coordinates to 5 decimals', () {
      final pts = [
        const RoutePoint(12.97160, 77.59460),
        const RoutePoint(12.97171, 77.59482),
        const RoutePoint(12.97150, 77.59400),
      ];
      final back = decodeRoute(encodeRoute(pts));
      expect(back.length, 3);
      for (var i = 0; i < 3; i++) {
        expect(back[i].lat, closeTo(pts[i].lat, 1e-5));
        expect(back[i].lon, closeTo(pts[i].lon, 1e-5));
      }
      expect(decodeRoute(null), isEmpty);
      expect(decodeRoute('not json'), isEmpty);
    });

    test('a saved session survives JSON', () {
      final s = TrackedSession(
        id: '1',
        mode: TrackMode.cycling,
        start: DateTime(2026, 12, 16, 6, 30),
        durationSec: 1800,
        elapsedSec: 1900,
        distanceM: 9000,
        kcal: 210,
        maxSpeedKmh: 31.5,
        elevationGainM: 42,
        splits: const [KmSplit(1, 200), KmSplit(2, 210)],
        hasRoute: true,
      );
      final back = TrackedSession.fromJson(s.toJson());
      expect(back.mode, TrackMode.cycling);
      expect(back.distanceM, 9000);
      expect(back.avgSpeedKmh, closeTo(18, 1e-9));
      expect(back.splits.length, 2);
      expect(back.hasRoute, isTrue);
    });
  });

  group('Activity catalogue', () {
    test('has 150+ activities with unique ids and sane METs', () {
      expect(kWorkoutTypes.length, greaterThanOrEqualTo(150));
      final ids = kWorkoutTypes.map((t) => t.id).toList();
      expect(ids.toSet().length, ids.length);
      for (final t in kWorkoutTypes) {
        expect(t.met, inInclusiveRange(1, 20), reason: t.name);
      }
    });

    test('old ids stay valid', () {
      for (final id in [
        'walk', 'brisk_walk', 'run', 'cycle', 'yoga', 'surya', 'strength', 'hiit',
        'swim', 'dance', 'badminton', 'cricket', 'football', 'skipping', 'stairs', 'other',
      ]) {
        expect(builtInWorkoutType(id), isNotNull, reason: id);
      }
      expect(builtInWorkoutType('run')!.met, 9.8);
    });

    test('custom activities round-trip', () {
      const t = WorkoutType('custom_1', 'Temple walk', 3.2, kCustomGroup);
      final back = WorkoutType.fromJson(t.toJson());
      expect(back.name, 'Temple walk');
      expect(back.met, 3.2);
      expect(back.group, kCustomGroup);
    });
  });
}
