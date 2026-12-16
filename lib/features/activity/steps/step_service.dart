import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:pedometer/pedometer.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'step_flusher.dart';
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
  StepFlusher? _flusher;
  int _shown = -1;

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    final prefs = await SharedPreferences.getInstance();
    final store = _store = StepStore(prefs);
    await store.reload();
    final flusher = _flusher = StepFlusher(
      interval: Duration(seconds: store.intervalSec),
      save: (counter, at) async {
        await store.onSensor(counter, at);
        await _publish(store.stepsFor(DateTime.now()));
      },
    );
    _sub = Pedometer.stepCountStream.listen((e) => flusher.onReading(e.steps), onError: (_) {});
  }

  /// Messages from the app: save now, or use a new interval.
  @override
  void onReceiveData(Object data) async {
    final flusher = _flusher;
    if (flusher == null || data is! Map) return;
    final sec = data['interval'];
    if (sec is num) flusher.setInterval(Duration(seconds: sec.toInt()));
    if (data['flush'] == true) {
      await flusher.flush();
      FlutterForegroundTask.sendDataToMain({'flushed': true});
    }
  }

  Future<void> _publish(int steps) async {
    if (steps == _shown) return;
    _shown = steps;
    FlutterForegroundTask.sendDataToMain({'steps': steps});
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
    await _flusher?.flush();
    await store.reload();
    await _publish(store.stepsFor(DateTime.now()));
  }

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {
    await _sub?.cancel();
    await _flusher?.dispose();
  }
}

/// Starts and stops the background step counting service (Android only).
class StepService {
  StepService._();

  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static const channelId = 'step_counter';

  static bool _initialised = false;

  static Completer<void>? _flushed;

  /// Asks the background counter to save its waiting reading and waits for it
  /// (at most one second, in case the service does not answer).
  static Future<void> flush() async {
    if (!supported) return;
    try {
      if (!await isRunning) return;
      final done = _flushed ??= Completer<void>();
      FlutterForegroundTask.sendDataToTask({'flush': true});
      await done.future.timeout(const Duration(seconds: 1), onTimeout: () {});
      if (identical(_flushed, done)) _flushed = null;
    } catch (_) {
      // The waiting reading is saved later by the service itself.
    }
  }

  /// Called when the background counter reports that it has saved.
  static void onFlushed() {
    final done = _flushed;
    _flushed = null;
    if (done != null && !done.isCompleted) done.complete();
  }

  /// Uses a new interval at once, without restarting the counter.
  static Future<void> setInterval(int sec) async {
    if (!supported) return;
    try {
      if (await isRunning) FlutterForegroundTask.sendDataToTask({'interval': sec});
    } catch (_) {
      // The service reads the saved interval when it starts.
    }
  }

  static void init({required bool autoRunOnBoot}) {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: channelId,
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
      await flush(); // the old counter must not save after the new one starts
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
