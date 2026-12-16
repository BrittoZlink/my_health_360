import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/storage.dart';
import '../activity/activity_state.dart';
import '../activity/gps/tracking_models.dart';
import '../body/body_state.dart';
import '../nutrition/nutrition_state.dart';
import '../onboarding_profile/profile_state.dart';
import '../sleep/sleep_state.dart';
import '../vitals/heart_rate_state.dart';

/// Everything logged for one day, used by the reports, streaks and insights.
class DayStat {
  const DayStat({
    required this.date,
    this.kcal = 0,
    this.protein = 0,
    this.carbs = 0,
    this.fat = 0,
    this.fibre = 0,
    this.meals = 0,
    this.waterMl = 0,
    this.steps = 0,
    this.sleepMin = 0,
    this.workoutKcal = 0,
    this.workoutMin = 0,
    this.weightKg,
    this.trackedKm = 0,
    this.rideKm = 0,
    this.restingBpm,
  });

  final DateTime date;
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;
  final double fibre;
  final int meals; // food entries logged
  final int waterMl;
  final int steps;
  final int sleepMin;
  final int workoutKcal;
  final int workoutMin;
  final double? weightKg;

  /// Distance of GPS runs and cycle rides.
  final double trackedKm;

  /// Distance in vehicles (two-wheeler, car, bus, train). Not exercise.
  final double rideKm;

  /// Average resting heart rate measured that day.
  final double? restingBpm;

  bool get foodLogged => meals > 0;
}

/// Plain data the report builder needs (so it can be tested without Riverpod).
class ReportInputs {
  const ReportInputs({
    this.food = const [],
    this.water = const {},
    this.steps = const {},
    this.sleep = const [],
    this.workouts = const [],
    this.weights = const [],
    this.sessions = const [],
    this.heartRates = const [],
  });
  final List<TrackedSession> sessions;
  final List<HeartRateReading> heartRates;
  final List<FoodEntry> food;
  final Map<String, int> water;
  final Map<String, int> steps;
  final List<SleepEntry> sleep;
  final List<WorkoutEntry> workouts;
  final List<WeightEntry> weights;
}

/// One [DayStat] per day, oldest first, for the [days] days ending on [end].
List<DayStat> buildDayStats(ReportInputs d, {required int days, DateTime? end}) {
  final last = dateOnly(end ?? DateTime.now());
  final out = <DayStat>[];

  // Index the inputs by day once.
  final foodBy = <String, List<FoodEntry>>{};
  for (final e in d.food) {
    (foodBy[e.date] ??= []).add(e);
  }
  final sleepBy = <String, int>{};
  for (final s in d.sleep) {
    sleepBy[s.date] = (sleepBy[s.date] ?? 0) + s.minutes;
  }
  final wkBy = <String, List<WorkoutEntry>>{};
  for (final w in d.workouts) {
    (wkBy[w.date] ??= []).add(w);
  }
  final weightBy = <String, double>{};
  for (final w in d.weights) {
    weightBy[w.date] = w.kg; // the last entry of a day wins
  }

  final kmBy = <String, double>{};
  final rideBy = <String, double>{};
  for (final t in d.sessions) {
    final k = dayKey(t.start);
    final by = t.mode.isVehicle ? rideBy : kmBy;
    by[k] = (by[k] ?? 0) + t.distanceM / 1000;
  }
  final hrBy = <String, List<int>>{};
  for (final h in d.heartRates) {
    if (h.resting && h.confidence >= 0.5) (hrBy[dayKey(h.time)] ??= []).add(h.bpm);
  }

  for (var i = days - 1; i >= 0; i--) {
    final day = last.subtract(Duration(days: i));
    final k = dayKey(day);
    final f = foodBy[k] ?? const <FoodEntry>[];
    final w = wkBy[k] ?? const <WorkoutEntry>[];
    out.add(DayStat(
      date: day,
      kcal: f.fold(0.0, (s, e) => s + e.totalKcal),
      protein: f.fold(0.0, (s, e) => s + e.totalProtein),
      carbs: f.fold(0.0, (s, e) => s + e.totalCarbs),
      fat: f.fold(0.0, (s, e) => s + e.totalFat),
      fibre: f.fold(0.0, (s, e) => s + e.totalFibre),
      meals: f.length,
      waterMl: d.water[k] ?? 0,
      steps: d.steps[k] ?? 0,
      sleepMin: sleepBy[k] ?? 0,
      workoutKcal: w.fold(0, (s, e) => s + e.kcal),
      workoutMin: w.fold(0, (s, e) => s + e.minutes),
      weightKg: weightBy[k],
      trackedKm: kmBy[k] ?? 0,
      rideKm: rideBy[k] ?? 0,
      restingBpm: hrBy[k] == null
          ? null
          : hrBy[k]!.reduce((a, b) => a + b) / hrBy[k]!.length,
    ));
  }
  return out;
}

/// Averages over the days that have data (so empty days do not drag them down).
class PeriodSummary {
  const PeriodSummary({
    required this.days,
    required this.avgKcal,
    required this.avgProtein,
    required this.avgFibre,
    required this.avgWaterMl,
    required this.avgSteps,
    required this.avgSleepMin,
    required this.totalWorkoutKcal,
    required this.totalWorkoutMin,
    required this.loggedDays,
    this.weightChangeKg,
    this.startWeight,
    this.endWeight,
  });

  final int days;
  final double avgKcal;
  final double avgProtein;
  final double avgFibre;
  final double avgWaterMl;
  final double avgSteps;
  final double avgSleepMin;
  final int totalWorkoutKcal;
  final int totalWorkoutMin;
  final int loggedDays; // days with any food logged
  final double? weightChangeKg;
  final double? startWeight;
  final double? endWeight;
}

PeriodSummary summarize(List<DayStat> stats) {
  double avg(Iterable<double> v) => v.isEmpty ? 0 : v.reduce((a, b) => a + b) / v.length;
  final food = stats.where((s) => s.foodLogged).toList();
  final water = stats.where((s) => s.waterMl > 0);
  final steps = stats.where((s) => s.steps > 0);
  final sleep = stats.where((s) => s.sleepMin > 0);
  final weights = stats.where((s) => s.weightKg != null).toList();
  final start = weights.isEmpty ? null : weights.first.weightKg;
  final end = weights.isEmpty ? null : weights.last.weightKg;
  return PeriodSummary(
    days: stats.length,
    avgKcal: avg(food.map((s) => s.kcal)),
    avgProtein: avg(food.map((s) => s.protein)),
    avgFibre: avg(food.map((s) => s.fibre)),
    avgWaterMl: avg(water.map((s) => s.waterMl.toDouble())),
    avgSteps: avg(steps.map((s) => s.steps.toDouble())),
    avgSleepMin: avg(sleep.map((s) => s.sleepMin.toDouble())),
    totalWorkoutKcal: stats.fold(0, (a, s) => a + s.workoutKcal),
    totalWorkoutMin: stats.fold(0, (a, s) => a + s.workoutMin),
    loggedDays: food.length,
    weightChangeKg: (start != null && end != null && weights.length > 1) ? end - start : null,
    startWeight: start,
    endWeight: end,
  );
}

/// Inputs gathered from the live providers.
final reportInputsProvider = Provider<ReportInputs>((ref) {
  // Rebuild when today's steps change so the history stays current.
  ref.watch(stepsProvider);
  return ReportInputs(
    food: ref.watch(foodLogProvider),
    water: ref.watch(waterProvider),
    steps: ref.read(stepsProvider.notifier).history(),
    sleep: ref.watch(sleepProvider),
    workouts: ref.watch(workoutsProvider),
    weights: ref.watch(weightProvider),
    sessions: ref.watch(trackedSessionsProvider),
    heartRates: ref.watch(heartRateReadingsProvider),
  );
});

/// Day stats for the last [days] days (7, 30, 90...).
final dayStatsProvider = Provider.family<List<DayStat>, int>(
  (ref, days) => buildDayStats(ref.watch(reportInputsProvider), days: days),
);

/// The user's daily targets, with fall-backs while there is no profile.
class DailyGoals {
  const DailyGoals({
    required this.kcal,
    required this.protein,
    required this.fibre,
    required this.waterMl,
    required this.steps,
    required this.sleepMin,
  });
  final int kcal;
  final int protein;
  final int fibre;
  final int waterMl;
  final int steps;
  final int sleepMin;
}

final dailyGoalsProvider = Provider<DailyGoals>((ref) {
  final t = ref.watch(targetsProvider);
  return DailyGoals(
    kcal: t?.calories ?? 2000,
    protein: t?.macros.proteinG ?? 60,
    fibre: t?.fibreG ?? 30,
    waterMl: t?.waterMl ?? 2500,
    steps: ref.watch(stepGoalProvider),
    sleepMin: ref.watch(sleepGoalProvider),
  );
});
