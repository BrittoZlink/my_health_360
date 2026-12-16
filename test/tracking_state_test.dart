import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:my_health_360/core/storage/storage.dart';
import 'package:my_health_360/features/activity/gps/gps_core.dart';
import 'package:my_health_360/features/activity/gps/tracking_models.dart';
import 'package:my_health_360/features/activity/gps/tracking_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeGps extends GeolocatorPlatform {
  final settings = <AndroidSettings>[];
  int listening = 0;
  int maxListening = 0;
  late StreamController<Position> _c;

  @override
  Future<bool> isLocationServiceEnabled() async => true;
  @override
  Future<LocationPermission> checkPermission() async => LocationPermission.whileInUse;
  @override
  Stream<Position> getPositionStream({LocationSettings? locationSettings}) {
    settings.add(locationSettings! as AndroidSettings);
    _c = StreamController<Position>(
      onListen: () {
        listening++;
        if (listening > maxListening) maxListening = listening;
      },
      onCancel: () => listening--,
    );
    return _c.stream;
  }

  Future<void> send(double lat, double speed, DateTime at) async {
    _c.add(Position(
        latitude: lat, longitude: 77.5, timestamp: at, accuracy: 5, altitude: 0,
        altitudeAccuracy: 0, heading: 0, headingAccuracy: 0, speed: speed, speedAccuracy: 0));
    await pumpEventQueue();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _FakeGps gps;
  late ProviderContainer c;

  setUp(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('flutter.baseflow.com/permissions/methods'),
        (call) async => {for (final p in call.arguments as List) p: 1});
    GeolocatorPlatform.instance = gps = _FakeGps();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    c = ProviderContainer(overrides: [sharedPrefsProvider.overrideWithValue(prefs)]);
    c.listen(trackingProvider, (_, _) {});
  });
  tearDown(() => c.dispose());

  test('a car trip: speed shows, drops to 0 when stopped, and is saved', () async {
    final n = c.read(trackingProvider.notifier);
    await n.start(TrackMode.car);
    await pumpEventQueue();
    expect(gps.settings.single.distanceFilter, 0);
    expect(gps.settings.single.intervalDuration, const Duration(seconds: 2));

    final t0 = DateTime.now();
    for (var i = 0; i < 10; i++) {
      await gps.send(12.9 + i * 0.0002, 11, t0.add(Duration(seconds: i * 2)));
    }
    expect(c.read(trackingProvider).currentKmh, closeTo(39.6, 0.1));
    await gps.send(12.9 + 9 * 0.0002, 0, t0.add(const Duration(seconds: 20)));
    expect(c.read(trackingProvider).currentKmh, 0);

    await Future<void>.delayed(const Duration(milliseconds: 5300)); // needs 5 s to be saved
    await n.stop();
    expect(gps.listening, 0);
    final saved = c.read(trackedSessionsProvider).single;
    expect(saved.mode, TrackMode.car);
    expect(saved.kcal, 0);
    expect(saved.distanceM, closeTo(200, 3));
  });

  test('when GPS readings stop, the speed goes to 0 by itself', () async {
    final n = c.read(trackingProvider.notifier);
    await n.start(TrackMode.twoWheeler);
    await pumpEventQueue();
    final t0 = DateTime.now();
    await gps.send(12.9, 11, t0);
    await gps.send(12.9002, 11, t0.add(const Duration(seconds: 2)));
    expect(c.read(trackingProvider).currentKmh, greaterThan(30));
    await Future<void>.delayed(const Duration(milliseconds: 7300));
    expect(c.read(trackingProvider).currentKmh, 0);
    expect(c.read(trackingProvider).hasFix, isFalse);
    await n.discard();
  });

  test('a new interval applies during a session, with one GPS stream only', () async {
    final n = c.read(trackingProvider.notifier);
    await n.start(TrackMode.running);
    await pumpEventQueue();
    await c.read(gpsIntervalProvider.notifier).set(1);
    await pumpEventQueue();
    expect(gps.settings.last.intervalDuration, const Duration(seconds: 1));
    expect(gps.listening, 1);
    expect(gps.maxListening, 1);

    // While paused nothing restarts; resuming uses the newest interval.
    n.pause();
    await pumpEventQueue();
    await c.read(gpsIntervalProvider.notifier).set(30);
    await pumpEventQueue();
    expect(gps.listening, 0);
    n.resume();
    await pumpEventQueue();
    expect(gps.settings.last.intervalDuration, const Duration(seconds: 30));
    expect(gps.listening, 1);

    // Stopping right after a change must not leave GPS running.
    await c.read(gpsIntervalProvider.notifier).set(5);
    await n.discard();
    await pumpEventQueue();
    expect(gps.listening, 0);
  });

  test('the interval is kept within 1 second and 1 hour and is remembered', () async {
    await c.read(gpsIntervalProvider.notifier).set(0);
    expect(c.read(gpsIntervalProvider), 1);
    await c.read(gpsIntervalProvider.notifier).set(99999);
    expect(c.read(gpsIntervalProvider), 3600);
    expect(c.read(sharedPrefsProvider).getInt(GpsIntervalNotifier.key), 3600);
  });
}
