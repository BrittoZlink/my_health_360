import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/storage/storage.dart';

// ---- Workout types -------------------------------------------------------

class WorkoutType {
  const WorkoutType(this.id, this.name, this.met);
  final String id;
  final String name;
  final double met;
}

const kWorkoutTypes = <WorkoutType>[
  WorkoutType('walk', 'Walking', 3.5),
  WorkoutType('brisk_walk', 'Brisk walking', 4.3),
  WorkoutType('run', 'Running', 9.8),
  WorkoutType('cycle', 'Cycling', 7.5),
  WorkoutType('yoga', 'Yoga', 2.5),
  WorkoutType('surya', 'Surya namaskar', 3.3),
  WorkoutType('strength', 'Gym / strength training', 5.0),
  WorkoutType('hiit', 'HIIT', 8.0),
  WorkoutType('swim', 'Swimming', 6.0),
  WorkoutType('dance', 'Zumba / dance', 5.5),
  WorkoutType('badminton', 'Badminton', 5.5),
  WorkoutType('cricket', 'Cricket', 4.8),
  WorkoutType('football', 'Football', 7.0),
  WorkoutType('skipping', 'Skipping rope', 11.0),
  WorkoutType('stairs', 'Climbing stairs', 8.0),
  WorkoutType('other', 'Other', 4.0),
];

WorkoutType workoutTypeById(String id) =>
    kWorkoutTypes.firstWhere((t) => t.id == id, orElse: () => kWorkoutTypes.last);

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

enum StepStatus { starting, active, permissionDenied, unavailable }

class StepsState {
  const StepsState({this.today = 0, this.status = StepStatus.starting});
  final int today;
  final StepStatus status;

  StepsState copyWith({int? today, StepStatus? status}) =>
      StepsState(today: today ?? this.today, status: status ?? this.status);
}

/// Reads the phone's cumulative step counter and turns it into per-day steps.
/// The Android sensor returns steps since the last reboot, so the first reading
/// of each day is stored as a baseline.
class StepsNotifier extends Notifier<StepsState> {
  static const _baseKey = 'steps_baseline_v1'; // {"date": "...", "base": n}
  static const _histKey = 'steps_history_v1'; // {"yyyy-MM-dd": steps}
  StreamSubscription<StepCount>? _sub;

  @override
  StepsState build() {
    ref.onDispose(() => _sub?.cancel());
    final hist = history();
    final saved = hist[dayKey(DateTime.now())] ?? 0;
    Future.microtask(_start);
    return StepsState(today: saved);
  }

  Map<String, int> history() {
    final raw = ref.read(sharedPrefsProvider).getString(_histKey);
    if (raw == null) return {};
    try {
      return (jsonDecode(raw) as Map<String, dynamic>)
          .map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return {};
    }
  }

  bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> _start() async {
    if (!_supported) {
      state = state.copyWith(status: StepStatus.unavailable);
      return;
    }
    try {
      final perm = await Permission.activityRecognition.request();
      if (!perm.isGranted) {
        state = state.copyWith(status: StepStatus.permissionDenied);
        return;
      }
      await _sub?.cancel();
      _sub = Pedometer.stepCountStream.listen(
        _onCount,
        onError: (_) => state = state.copyWith(status: StepStatus.unavailable),
      );
    } catch (_) {
      state = state.copyWith(status: StepStatus.unavailable);
    }
  }

  /// Ask for permission again (used by the retry button).
  Future<void> retry() => _start();

  void _onCount(StepCount event) {
    final prefs = ref.read(sharedPrefsProvider);
    final today = dayKey(DateTime.now());
    var baseDate = today;
    var base = event.steps;
    final raw = prefs.getString(_baseKey);
    if (raw != null) {
      try {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        if (m['date'] == today) {
          baseDate = today;
          base = (m['base'] as num).toInt();
        }
      } catch (_) {}
    }
    // Reboot resets the sensor counter: start a fresh baseline.
    if (event.steps < base) base = 0;
    prefs.setString(_baseKey, jsonEncode({'date': baseDate, 'base': base}));

    final steps = event.steps - base;
    final hist = history()..[today] = steps;
    prefs.setString(_histKey, jsonEncode(hist));
    state = StepsState(today: steps, status: StepStatus.active);
  }
}

final stepsProvider = NotifierProvider<StepsNotifier, StepsState>(StepsNotifier.new);
