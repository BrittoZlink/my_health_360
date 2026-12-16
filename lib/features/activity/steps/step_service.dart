import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:pedometer/pedometer.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'step_store.dart';

/// Runs inside the Android foreground service (its own isolate) so steps are
/// counted when the app is closed.
@pragma('vm:entry-point')
void stepServiceCallback() {
  FlutterForegroundTask.setTaskHandler(StepTaskHandler());
}

class StepTaskHandler extends TaskHandler {
  StreamSubscription<StepCount>? _sub;
  StepStore? _store;
  int _shown = -1;
  DateTime? _lastNotified;

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    final prefs = await SharedPreferences.getInstance();
    _store = StepStore(prefs);
    _sub = Pedometer.stepCountStream.listen(_onCount, onError: (_) {});
  }

  Future<void> _onCount(StepCount e) async {
    final store = _store;
    if (store == null) return;
    final steps = await store.onSensor(e.steps, DateTime.now());
    await _publish(steps);
  }

  Future<void> _publish(int steps) async {
    if (steps == _shown) return;
    _shown = steps;
    FlutterForegroundTask.sendDataToMain({'steps': steps});
    // Battery: update the notification at most every 20 s.
    final now = DateTime.now();
    if (_lastNotified != null && now.difference(_lastNotified!).inSeconds < 20) return;
    _lastNotified = now;
    await FlutterForegroundTask.updateService(
      notificationTitle: 'My Health 360',
      notificationText: '$steps steps today',
    );
  }

  /// Every 5 minutes: refresh the notification so it resets after midnight.
  @override
  void onRepeatEvent(DateTime timestamp) async {
    final store = _store;
    if (store == null) return;
    await store.reload();
    await _publish(store.stepsFor(DateTime.now()));
  }

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {
    await _sub?.cancel();
  }
}

/// Starts and stops the background step counting service (Android only).
class StepService {
  StepService._();

  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static bool _initialised = false;

  static void init({required bool autoRunOnBoot}) {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'step_counter',
        channelName: 'Step counter',
        channelDescription: 'Shows today\'s steps while counting runs in the background.',
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(showNotification: false),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(300000),
        autoRunOnBoot: autoRunOnBoot,
        autoRunOnMyPackageReplaced: true,
        allowWakeLock: false,
      ),
    );
    _initialised = true;
  }

  static Future<bool> get isRunning => FlutterForegroundTask.isRunningService;

  /// Starts the service (or keeps it running). Returns false if it could not start.
  static Future<bool> start({required bool autoRunOnBoot, required int stepsToday}) async {
    if (!supported) return false;
    // Re-run init so the boot option always matches the setting.
    init(autoRunOnBoot: autoRunOnBoot);
    if (await isRunning) {
      await FlutterForegroundTask.restartService();
      return true;
    }
    final result = await FlutterForegroundTask.startService(
      serviceId: 3601,
      serviceTypes: [ForegroundServiceTypes.health],
      notificationTitle: 'My Health 360',
      notificationText: '$stepsToday steps today',
      callback: stepServiceCallback,
    );
    return result is ServiceRequestSuccess;
  }

  static Future<void> stop() async {
    if (!supported) return;
    if (!_initialised) init(autoRunOnBoot: false);
    if (await isRunning) await FlutterForegroundTask.stopService();
  }

  static Future<bool> get ignoringBatteryOptimisation async =>
      !supported || await FlutterForegroundTask.isIgnoringBatteryOptimizations;

  static Future<void> requestIgnoreBatteryOptimisation() async {
    if (supported) await FlutterForegroundTask.requestIgnoreBatteryOptimization();
  }
}
