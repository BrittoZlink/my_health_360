import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../onboarding_profile/profile_state.dart';
import '../activity_state.dart';
import 'gps_core.dart';
import 'tracking_models.dart';

enum TrackStatus { idle, starting, tracking, paused }

class TrackingState {
  const TrackingState({
    this.status = TrackStatus.idle,
    this.mode = TrackMode.running,
    this.movingSec = 0,
    this.elapsedSec = 0,
    this.distanceM = 0,
    this.currentKmh = 0,
    this.maxSpeedKmh = 0,
    this.kcal = 0,
    this.elevationGainM = 0,
    this.route = const [],
    this.splits = const [],
    this.autoPaused = false,
    this.speedAlert = false,
    this.hasFix = false,
    this.message,
    this.needsSettings = false,
    this.lastSaved,
  });

  final TrackStatus status;
  final TrackMode mode;
  final int movingSec;
  final int elapsedSec;
  final double distanceM;
  final double currentKmh;
  final double maxSpeedKmh;
  final int kcal;
  final double elevationGainM;
  final List<RoutePoint> route;
  final List<KmSplit> splits;

  /// Timer stopped automatically because the user is standing still.
  final bool autoPaused;

  /// Vehicle speed is above the alert limit.
  final bool speedAlert;

  /// Usable GPS readings are arriving.
  final bool hasFix;

  /// A message to show the user (permission problems, "too short to save"...).
  final String? message;
  final bool needsSettings;

  /// Set right after a session was saved, so the screen can show a summary.
  final TrackedSession? lastSaved;

  bool get active => status == TrackStatus.tracking || status == TrackStatus.paused;
  double? get pace => paceSecPerKm(distanceM, movingSec);
  double get avgKmh => speedKmh(distanceM, movingSec);
}

class TrackingNotifier extends Notifier<TrackingState> {
  StreamSubscription<Position>? _sub;
  Timer? _timer;
  SessionAccumulator _acc = SessionAccumulator();
  final AutoPauseDetector _auto = AutoPauseDetector();
  int _intervalSec = GpsIntervalNotifier.defaultSec;
  int _listenId = 0;
  DateTime _lastGoodFix = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _lastFix = DateTime.fromMillisecondsSinceEpoch(0);
  int _moving = 0;
  DateTime? _startedAt;
  DateTime _lastAlert = DateTime.fromMillisecondsSinceEpoch(0);
  bool _autoPauseOn = false;
  int _alertKmh = 0;
  bool _autoPaused = false;

  @override
  TrackingState build() {
    // A new interval applies at once, also in the middle of a session.
    ref.listen<int>(gpsIntervalProvider, (_, sec) {
      _setInterval(sec);
      if (state.status == TrackStatus.tracking) _listen();
    });
    ref.onDispose(() {
      _sub?.cancel();
      _timer?.cancel();
    });
    return const TrackingState();
  }

  void _setInterval(int sec) {
    _intervalSec = sec;
    _auto.after = autoPauseAfter(sec);
    // Give the new interval time to deliver its first reading.
    final now = DateTime.now();
    _auto.reset(now);
    _lastGoodFix = now;
  }

  double get _weightKg => ref.read(profileProvider)?.weightKg ?? 65;

  /// Checks that GPS is on and permission is granted. Returns a message or null.
  Future<TrackingState?> _checkPermissions() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return const TrackingState(
          message: 'Location (GPS) is switched off. Turn it on in the phone settings, then try again.');
    }
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
    if (p == LocationPermission.denied) {
      return const TrackingState(
          message: 'Allow location access so the app can measure your distance and route.');
    }
    if (p == LocationPermission.deniedForever) {
      return const TrackingState(
          message: 'Location access is blocked. Allow it for My Health 360 in the phone settings.',
          needsSettings: true);
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      // Needed on Android 13+ to show the "tracking" notification while the screen is off.
      await Permission.notification.request();
    }
    return null;
  }

  Future<void> start(TrackMode mode) async {
    if (state.active || state.status == TrackStatus.starting) return;
    state = TrackingState(status: TrackStatus.starting, mode: mode);
    final problem = await _checkPermissions();
    if (problem != null) {
      state = TrackingState(
          mode: mode, message: problem.message, needsSettings: problem.needsSettings);
      return;
    }
    _acc = SessionAccumulator.forMode(mode);
    _moving = 0;
    _startedAt = DateTime.now();
    _autoPauseOn = ref.read(autoPauseProvider) && !mode.isVehicle;
    _setInterval(ref.read(gpsIntervalProvider));
    _alertKmh = mode.isVehicle ? ref.read(speedAlertProvider) : 0;
    _auto.reset(_startedAt!);
    _autoPaused = false;
    state = TrackingState(status: TrackStatus.tracking, mode: mode);
    _listen();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  LocationSettings _settings() {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: _accuracy(),
        // No distance filter: readings must also arrive while standing still,
        // otherwise the last speed would stay on screen.
        distanceFilter: 0,
        intervalDuration: Duration(seconds: _intervalSec),
        foregroundNotificationConfig: ForegroundNotificationConfig(
          notificationTitle: 'My Health 360',
          notificationText: '${state.mode.label} is being tracked',
          notificationChannelName: 'Activity tracking',
          enableWakeLock: true,
          setOngoing: true,
        ),
      );
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      return AppleSettings(
        accuracy: _accuracy(),
        activityType:
            state.mode.isVehicle ? ActivityType.automotiveNavigation : ActivityType.fitness,
        distanceFilter: 0,
        pauseLocationUpdatesAutomatically: false,
        showBackgroundLocationIndicator: true,
        allowBackgroundLocationUpdates: true,
      );
    }
    return const LocationSettings(accuracy: LocationAccuracy.best);
  }

  /// Full-power GPS only for vehicles; running and cycling use `high`. Battery
  /// use is mostly set by the reading interval the user picks.
  LocationAccuracy _accuracy() =>
      state.mode.isVehicle ? LocationAccuracy.best : LocationAccuracy.high;

  Future<void> _listen() async {
    final id = ++_listenId;
    final old = _sub;
    _sub = null;
    await old?.cancel();
    // Stopped, paused or restarted again while waiting.
    if (id != _listenId || state.status != TrackStatus.tracking) return;
    _lastFix = DateTime.fromMillisecondsSinceEpoch(0);
    _sub = Geolocator.getPositionStream(locationSettings: _settings()).listen(
      _onPosition,
      onError: (_) {
        state = _copy(message: 'GPS signal lost. Check that location is on.');
      },
    );
  }

  void _onPosition(Position p) {
    if (state.status != TrackStatus.tracking) return;
    final now = DateTime.now();
    // Only Android applies the interval itself; elsewhere skip the extra readings.
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      if (now.difference(_lastFix).inMilliseconds < _intervalSec * 1000 - 300) return;
    }
    _lastFix = now;
    final fix = Fix(
      lat: p.latitude,
      lon: p.longitude,
      time: p.timestamp,
      alt: p.altitude,
      accuracy: p.accuracy,
      speed: p.speed,
    );
    final before = _acc.goodFixes;
    _acc.addFix(fix, _moving);
    if (_acc.goodFixes == before) return; // too inaccurate to use
    _lastGoodFix = now;
    if (_acc.currentSpeedKmh >= 2) _auto.onMove(now);
    state = _snapshot(hasFix: true);
  }

  void _tick() {
    if (state.status != TrackStatus.tracking) return;
    final now = DateTime.now();
    _autoPaused = _autoPauseOn && _auto.isPaused(now);
    if (!_autoPaused) _moving++;
    final stale = now.difference(_lastGoodFix) >= staleAfter(_intervalSec);
    if (stale) _acc.signalLost();
    state = _snapshot(hasFix: stale ? false : null);
  }

  TrackingState _snapshot({bool? hasFix}) {
    final now = DateTime.now();
    final avg = speedKmh(_acc.distanceM, _moving);
    final met = metFor(state.mode, avg);
    final kcal = (met == null || !state.mode.showsCalories)
        ? 0
        : kcalFor(met: met, weightKg: _weightKg, seconds: _moving).round();
    var alert = false;
    if (_alertKmh > 0 && _acc.currentSpeedKmh > _alertKmh) {
      alert = true;
      if (now.difference(_lastAlert).inSeconds >= 6) {
        _lastAlert = now;
        HapticFeedback.heavyImpact();
        SystemSound.play(SystemSoundType.alert);
      }
    }
    return TrackingState(
      status: state.status,
      mode: state.mode,
      movingSec: _moving,
      elapsedSec: _startedAt == null ? 0 : now.difference(_startedAt!).inSeconds,
      distanceM: _acc.distanceM,
      currentKmh: _autoPaused ? 0 : _acc.currentSpeedKmh,
      maxSpeedKmh: _acc.maxSpeedKmh,
      kcal: kcal,
      elevationGainM: _acc.elevationGainM,
      route: List.of(_acc.route),
      splits: List.of(_acc.splits),
      autoPaused: _autoPaused,
      speedAlert: alert,
      hasFix: hasFix ?? state.hasFix,
      message: state.message,
    );
  }

  TrackingState _copy({String? message}) => TrackingState(
        status: state.status,
        mode: state.mode,
        movingSec: state.movingSec,
        elapsedSec: state.elapsedSec,
        distanceM: state.distanceM,
        currentKmh: state.currentKmh,
        maxSpeedKmh: state.maxSpeedKmh,
        kcal: state.kcal,
        elevationGainM: state.elevationGainM,
        route: state.route,
        splits: state.splits,
        autoPaused: state.autoPaused,
        speedAlert: state.speedAlert,
        hasFix: state.hasFix,
        message: message,
      );

  void pause() {
    if (state.status != TrackStatus.tracking) return;
    _listenId++;
    _sub?.cancel(); // also stops the background notification
    _sub = null;
    _acc.breakSegment();
    state = TrackingState(
      status: TrackStatus.paused,
      mode: state.mode,
      movingSec: state.movingSec,
      elapsedSec: state.elapsedSec,
      distanceM: state.distanceM,
      currentKmh: 0,
      maxSpeedKmh: state.maxSpeedKmh,
      kcal: state.kcal,
      elevationGainM: state.elevationGainM,
      route: state.route,
      splits: state.splits,
      hasFix: state.hasFix,
    );
  }

  void resume() {
    if (state.status != TrackStatus.paused) return;
    _setInterval(ref.read(gpsIntervalProvider));
    state = TrackingState(
      status: TrackStatus.tracking,
      mode: state.mode,
      movingSec: state.movingSec,
      elapsedSec: state.elapsedSec,
      distanceM: state.distanceM,
      maxSpeedKmh: state.maxSpeedKmh,
      kcal: state.kcal,
      elevationGainM: state.elevationGainM,
      route: state.route,
      splits: state.splits,
      hasFix: state.hasFix,
    );
    _listen();
  }

  /// Ends the session. Saves it unless [save] is false or it was too short.
  Future<void> stop({bool save = true}) async {
    if (!state.active) return;
    _listenId++;
    _sub?.cancel();
    _sub = null;
    _timer?.cancel();
    _timer = null;
    final end = _snapshot();
    final mode = state.mode;
    TrackedSession? saved;
    String? message;
    if (save && (_acc.distanceM >= 20 && _moving >= 5)) {
      final s = TrackedSession(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        mode: mode,
        start: _startedAt ?? DateTime.now(),
        durationSec: _moving,
        elapsedSec: end.elapsedSec,
        distanceM: _acc.distanceM,
        kcal: end.kcal,
        maxSpeedKmh: _acc.maxSpeedKmh,
        elevationGainM: _acc.elevationGainM,
        splits: List.of(_acc.splits),
        hasRoute: _acc.route.length >= 2,
      );
      await ref.read(trackedSessionsStoreProvider.notifier).add(s, List.of(_acc.route));
      final typeId = mode.workoutTypeId;
      if (typeId != null) {
        await ref.read(workoutsProvider.notifier).add(
              day: s.start,
              typeId: typeId,
              minutes: (s.durationSec / 60).round().clamp(1, 1440),
              kcal: s.kcal,
              notes: '${mode.label} tracked: ${formatKm(s.distanceM)} km',
            );
      }
      saved = s;
    } else if (save) {
      message = 'Session too short to save.';
    }
    _acc = SessionAccumulator();
    _moving = 0;
    _startedAt = null;
    state = TrackingState(mode: mode, lastSaved: saved, message: message);
  }

  Future<void> discard() => stop(save: false);

  void clearMessage() {
    if (state.message != null || state.lastSaved != null) {
      state = TrackingState(mode: state.mode);
    }
  }
}

final trackingProvider = NotifierProvider<TrackingNotifier, TrackingState>(TrackingNotifier.new);
