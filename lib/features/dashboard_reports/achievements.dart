import 'report_data.dart';

/// A streak: consecutive days (ending today, or yesterday if today is not done
/// yet) for which [hit] is true.
int currentStreak(List<DayStat> stats, bool Function(DayStat) hit) {
  var i = stats.length - 1;
  // Today may still be in progress: do not break the streak for it.
  if (i >= 0 && !hit(stats[i])) i--;
  var n = 0;
  while (i >= 0 && hit(stats[i])) {
    n++;
    i--;
  }
  return n;
}

/// The longest run of days for which [hit] is true.
int bestStreak(List<DayStat> stats, bool Function(DayStat) hit) {
  var best = 0, run = 0;
  for (final s in stats) {
    run = hit(s) ? run + 1 : 0;
    if (run > best) best = run;
  }
  return best;
}

class Streaks {
  const Streaks({required this.logging, required this.water, required this.steps, required this.best});
  final int logging;
  final int water;
  final int steps;
  final int best; // best logging streak in the data
}

Streaks computeStreaks(List<DayStat> stats, DailyGoals g) => Streaks(
      logging: currentStreak(stats, (s) => s.foodLogged),
      water: currentStreak(stats, (s) => s.waterMl >= g.waterMl),
      steps: currentStreak(stats, (s) => s.steps >= g.steps),
      best: bestStreak(stats, (s) => s.foodLogged),
    );

class Achievement {
  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.progress,
    required this.target,
  });
  final String id;
  final String title;
  final String description;
  final num progress;
  final num target;

  bool get earned => progress >= target;
  double get fraction => target <= 0 ? 0 : (progress / target).clamp(0, 1).toDouble();
}

/// All badges and how far along each is. [stats] should cover a long period
/// (for example 365 days). [goalWeightKg] and [startWeightKg] drive the weight
/// milestones (positive = losing weight is the goal).
List<Achievement> computeAchievements(
  List<DayStat> stats,
  DailyGoals g, {
  double? startWeightKg,
  double? currentWeightKg,
  double? goalWeightKg,
}) {
  final loggedDays = stats.where((s) => s.foodLogged).length;
  final best = bestStreak(stats, (s) => s.foodLogged);
  final bestWater = bestStreak(stats, (s) => s.waterMl >= g.waterMl);
  final bestSteps = bestStreak(stats, (s) => s.steps >= g.steps);
  final maxSteps = stats.fold<int>(0, (m, s) => s.steps > m ? s.steps : m);
  final workouts = stats.where((s) => s.workoutMin > 0).length;
  final sleepOk = bestStreak(stats, (s) => s.sleepMin >= g.sleepMin * 0.9);
  final fibreDays = stats.where((s) => s.fibre >= g.fibre).length;
  final proteinDays = stats.where((s) => s.protein >= g.protein).length;

  double toGoal = 0;
  if (startWeightKg != null && currentWeightKg != null && goalWeightKg != null) {
    final total = (startWeightKg - goalWeightKg).abs();
    final done = (startWeightKg - currentWeightKg) * (startWeightKg > goalWeightKg ? 1 : -1);
    toGoal = total == 0 ? 0 : (done / total * 100).clamp(0, 100).toDouble();
  }

  return [
    Achievement(
        id: 'first_log',
        title: 'First step',
        description: 'Log your first meal',
        progress: loggedDays,
        target: 1),
    Achievement(
        id: 'log_7',
        title: 'One week strong',
        description: 'Log food 7 days in a row',
        progress: best,
        target: 7),
    Achievement(
        id: 'log_30',
        title: 'Habit builder',
        description: 'Log food 30 days in a row',
        progress: best,
        target: 30),
    Achievement(
        id: 'water_7',
        title: 'Hydration hero',
        description: 'Reach your water goal 7 days in a row',
        progress: bestWater,
        target: 7),
    Achievement(
        id: 'steps_goal_7',
        title: 'Step streak',
        description: 'Reach your step goal 7 days in a row',
        progress: bestSteps,
        target: 7),
    Achievement(
        id: 'steps_10k',
        title: '10,000 club',
        description: 'Walk 10,000 steps in a day',
        progress: maxSteps,
        target: 10000),
    Achievement(
        id: 'workout_10',
        title: 'Getting active',
        description: 'Work out on 10 different days',
        progress: workouts,
        target: 10),
    Achievement(
        id: 'sleep_5',
        title: 'Well rested',
        description: 'Meet your sleep goal 5 days in a row',
        progress: sleepOk,
        target: 5),
    Achievement(
        id: 'fibre_14',
        title: 'Fibre friend',
        description: 'Hit your fibre goal on 14 days',
        progress: fibreDays,
        target: 14),
    Achievement(
        id: 'protein_14',
        title: 'Protein pro',
        description: 'Hit your protein goal on 14 days',
        progress: proteinDays,
        target: 14),
    Achievement(
        id: 'goal_25',
        title: 'Quarter way',
        description: '25% of the way to your goal weight',
        progress: toGoal,
        target: 25),
    Achievement(
        id: 'goal_50',
        title: 'Halfway there',
        description: '50% of the way to your goal weight',
        progress: toGoal,
        target: 50),
    Achievement(
        id: 'goal_100',
        title: 'Goal reached',
        description: 'Reach your goal weight',
        progress: toGoal,
        target: 100),
  ];
}
