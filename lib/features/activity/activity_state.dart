import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/storage/storage.dart';
import 'steps/step_flusher.dart';
import 'steps/step_service.dart';
import 'workout_catalog.dart';
import 'steps/step_store.dart';

// ---- Workout types -------------------------------------------------------

export 'workout_catalog.dart' show WorkoutType, kWorkoutTypes, kCustomGroup, workoutGroups;

/// Built-in activity by id ("Other" when unknown, e.g. a deleted custom one).
WorkoutType workoutTypeById(String id) =>
    builtInWorkoutType(id) ?? kWorkoutTypes.last;

/// Activities the user added themselves (name + MET), kept in preferences.
class CustomActivitiesNotifier extends Notifier<List<WorkoutType>> {
  late final JsonListStore _store;

  @override
  List<WorkoutType> build() {
    _store = JsonListStore(ref.read(sharedPrefsProvider), 'custom_activities_v1');
    return _store.read().map(WorkoutType.fromJson).toList();
  }

  Future<WorkoutType> add({required String name, required double met}) async {
    final t = WorkoutType('custom_${DateTime.now().microsecondsSinceEpoch}', name.trim(),
        met.clamp(1.0, 20.0).toDouble(), kCustomGroup);
    state = [...state, t];
    await _store.write(state.map((e) => e.toJson()).toList());
    return t;
  }

  Future<void> remove(String id) async {
    state = state.where((e) => e.id != id).toList();
    await _store.write(state.map((e) => e.toJson()).toList());
  }
}

final customActivitiesProvider =
    NotifierProvider<CustomActivitiesNotifier, List<WorkoutType>>(CustomActivitiesNotifier.new);

/// Custom activities first, then the built-in catalogue.
final allWorkoutTypesProvider = Provider<List<WorkoutType>>(
  (ref) => [...ref.watch(customActivitiesProvider), ...kWorkoutTypes],
);

/// Looks an activity up in [all] (custom or built-in).
WorkoutType workoutTypeIn(List<WorkoutType> all, String id) =>
    all.firstWhere((t) => t.id == id, orElse: () => workoutTypeById(id));

class WorkoutEntry {
  const WorkoutEntry({
    required this.id,
    required this.date,
    required this.typeId,
    required this.minutes,
    required this.kcal,
    this.notes = '',
  });
  final String id;
  final String date;
  final String typeId;
  final int minutes;
  final int kcal;
  final String notes;

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'typeId': typeId,
        'minutes': minutes,
        'kcal': kcal,
        'notes': notes,
      };

  factory WorkoutEntry.fromJson(Map<String, dynamic> j) => WorkoutEntry(
        id: j['id'] as String,
        date: j['date'] as String,
        typeId: j['typeId'] as String,
        minutes: (j['minutes'] as num).toInt(),
        kcal: (j['kcal'] as num).toInt(),
        notes: j['notes'] as String? ?? '',
      );
}

class WorkoutNotifier extends Notifier<List<WorkoutEntry>> {
  late final JsonListStore _store;

  @override
  List<WorkoutEntry> build() {
    _store = JsonListStore(ref.read(sharedPrefsProvider), 'workouts_v1');
    return _store.read().map(WorkoutEntry.fromJson).toList();
  }

  Future<void> add({
    required DateTime day,
    required String typeId,
    required int minutes,
    required int kcal,
    String notes = '',
  }) async {
    state = [
      ...state,
      WorkoutEntry(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        date: dayKey(day),
        typeId: typeId,
        minutes: minutes,
        kcal: kcal,
        notes: notes,
      ),
    ];
    await _store.write(state.map((e) => e.toJson()).toList());
  }

  Future<void> remove(String id) async {
    state = state.where((e) => e.id != id).toList();
    await _store.write(state.map((e) => e.toJson()).toList());
  }
}

final workoutsProvider =
    NotifierProvider<WorkoutNotifier, List<WorkoutEntry>>(WorkoutNotifier.new);

final workoutKcalTodayProvider = Provider<int>((ref) {
  final k = dayKey(DateTime.now());
  return ref
      .watch(workoutsProvider)
      .where((w) => w.date == k)
      .fold<int>(0, (s, w) => s + w.kcal);
});

// ---- Steps ---------------------------------------------------------------

enum StepStatus { starting, active, paused, permissionDenied, unavailable }

class StepsState {
  const StepsState({
    this.today = 0,
    this.status = StepStatus.starting,
    this.enabled = true,
    this.startOnBoot = true,
    this.background = false,
    this.intervalSec = StepStore.defaultIntervalSec,
  });
  final int today;
  final StepStatus status;

  /// The user's "count steps" switch.
  final bool enabled;

  /// Restart the background counter when the phone restarts (Android).
  final bool startOnBoot;

  /// True while the Android background service is doing the counting.
  final bool background;

  /// Seconds between two updates of the step count.
  final int intervalSec;

  StepsState copyWith({
    int? today,
    StepStatus? status,
    bool? enabled,
    bool? startOnBoot,
    bool? background,
    int? intervalSec,
  }) =>
      StepsState(
        today: today ?? this.today,
        status: status ?? this.status,
        enabled: enabled ?? this.enabled,
        startOnBoot: startOnBoot ?? this.startOnBoot,
        background: background ?? this.background,
        intervalSec: intervalSec ?? this.intervalSec,
      );
}

class _ResumeObserver with WidgetsBindingObserver {
  _ResumeObserver(this.onResume, this.onPause);
  final VoidCallback onResume;
  final VoidCallback onPause;
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) onResume();
    if (s == AppLifecycleState.paused) onPause();
  }
}

/// Counts steps all day. On Android a background (foreground-service) counter
/// keeps running with the app closed; on other platforms, or if that service
/// cannot start, the app counts while it is open and catches up on the next
/// sensor reading. See [StepStore] for how the counter becomes daily steps.
class StepsNotifier extends Notifier<StepsState> {
  late final StepStore _store;
  StreamSubscription<StepCount>? _sub;
  late final _ResumeObserver _observer;
  bool _starting = false;

  /// Used only while the app itself counts (no background service).
  StepFlusher? _flusher;

  @override
  StepsState build() {
    _store = StepStore(ref.read(sharedPrefsProvider));
    _observer = _ResumeObserver(refresh, () => _flusher?.flush());
    WidgetsBinding.instance.addObserver(_observer);
    ref.onDispose(() {
      WidgetsBinding.instance.removeObserver(_observer);
      _sub?.cancel();
      if (StepService.supported) FlutterForegroundTask.removeTaskDataCallback(_onTaskData);
    });
    Future.microtask(_start);
    return StepsState(
      today: _store.stepsFor(DateTime.now()),
      enabled: _store.enabled,
      startOnBoot: _store.startOnBoot,
      intervalSec: _store.intervalSec,
    );
  }

  Map<String, int> history() => _store.history();

  bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> _start() async {
    if (_starting) return;
    _starting = true;
    try {
      if (!_supported) {
        state = state.copyWith(status: StepStatus.unavailable);
        return;
      }
      if (!_store.enabled) {
        await _sub?.cancel();
        _sub = null;
        await StepService.stop();
        state = state.copyWith(status: StepStatus.paused, background: false);
        return;
      }
      final perm = await Permission.activityRecognition.request();
      if (!perm.isGranted) {
        state = state.copyWith(status: StepStatus.permissionDenied);
        return;
      }
      if (StepService.supported) {
        // Android 13+ needs this to show the "steps today" notification.
        final np = await FlutterForegroundTask.checkNotificationPermission();
        if (np != NotificationPermission.granted && !_store.notificationAsked) {
          await _store.setNotificationAsked();
          await FlutterForegroundTask.requestNotificationPermission();
        }
        FlutterForegroundTask.addTaskDataCallback(_onTaskData);
        final ok = await StepService.start(
            autoRunOnBoot: _store.startOnBoot, stepsToday: state.today);
        if (ok) {
          await _sub?.cancel();
          _sub = null;
          await _store.reload();
          state = state.copyWith(
              today: _store.stepsFor(DateTime.now()),
              status: StepStatus.active,
              background: true);
          return;
        }
      }
      _listenInApp();
    } catch (_) {
      state = state.copyWith(status: StepStatus.unavailable);
    } finally {
      _starting = false;
    }
  }

  void _listenInApp() {
    _flusher?.flush();
    _sub?.cancel();
    state = state.copyWith(background: false);
    final flusher = _flusher = StepFlusher(
      interval: Duration(seconds: _store.intervalSec),
      save: (counter, at) async {
        await _store.onSensor(counter, at);
        if (!ref.mounted) return;
        state = state.copyWith(
            today: _store.stepsFor(DateTime.now()), status: StepStatus.active);
      },
    );
    _sub = Pedometer.stepCountStream.listen(
      (e) => flusher.onReading(e.steps),
      onError: (_) => state = state.copyWith(status: StepStatus.unavailable),
    );
  }

  /// Called by the background service whenever the step total changes.
  void _onTaskData(Object data) async {
    if (data is! Map) return;
    if (data['flushed'] == true) StepService.onFlushed();
    if (data['steps'] is! num) return;
    await _store.reload();
    state = state.copyWith(
      today: _store.stepsFor(DateTime.now()),
      status: StepStatus.active,
      background: true,
    );
  }

  /// Re-reads today's total; restarts counting if the system stopped it.
  Future<void> refresh() async {
    await _flusher?.flush();
    await StepService.flush();
    await _store.reload();
    state = state.copyWith(today: _store.stepsFor(DateTime.now()));
    if (_store.enabled && StepService.supported && !await StepService.isRunning) {
      await _start();
    }
  }

  /// Ask for permission again (used by the retry button).
  Future<void> retry() => _start();

  /// Start or stop counting steps. Steps walked while off are not counted.
  Future<void> setEnabled(bool value) async {
    if (!value) {
      // Keep the steps walked up to now.
      await _flusher?.flush();
      await StepService.flush();
    }
    await _store.setEnabled(value);
    state = state.copyWith(
        enabled: value, status: value ? StepStatus.starting : StepStatus.paused);
    await _start();
  }

  /// Changes how often the count is saved and shown.
  Future<void> setIntervalSec(int sec) async {
    await _store.setIntervalSec(sec);
    state = state.copyWith(intervalSec: _store.intervalSec);
    _flusher?.setInterval(Duration(seconds: _store.intervalSec));
    await StepService.setInterval(_store.intervalSec);
  }

  Future<void> setStartOnBoot(bool value) async {
    await _store.setStartOnBoot(value);
    state = state.copyWith(startOnBoot: value);
    if (_store.enabled && StepService.supported && await StepService.isRunning) {
      await StepService.start(autoRunOnBoot: value, stepsToday: state.today);
    }
  }
}

final stepsProvider = NotifierProvider<StepsNotifier, StepsState>(StepsNotifier.new);
