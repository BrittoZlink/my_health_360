import 'report_data.dart';

enum InsightKind { good, tip, warn }

/// A short "what to do next" card built from the last days of data.
class Insight {
  const Insight(this.kind, this.title, this.body, {this.icon = 'info'});
  final InsightKind kind;
  final String title;
  final String body;

  /// Name of the icon family: food, water, steps, sleep, weight, streak, fibre, info.
  final String icon;
}

/// Rule-based insights from the last 7 days ([week], oldest first) and the day
/// before ([previousWeek], optional). Most useful first; at most [max] returned.
List<Insight> buildInsights(
  List<DayStat> week,
  DailyGoals g, {
  List<DayStat> previousWeek = const [],
  int max = 4,
}) {
  final out = <Insight>[];
  final s = summarize(week);
  final todayStat = week.isEmpty ? null : week.last;

  if (s.loggedDays == 0) {
    return [
      const Insight(InsightKind.tip, 'Start with one meal',
          'Log what you eat today. Insights appear after a few days of logging.',
          icon: 'food'),
    ];
  }

  // Calories against the goal.
  if (s.avgKcal > g.kcal * 1.12) {
    out.add(Insight(
        InsightKind.warn,
        'Eating above your goal',
        'You average ${s.avgKcal.round()} kcal a day, ${(s.avgKcal - g.kcal).round()} above your ${g.kcal} kcal goal. '
            'Try a smaller portion of rice or fried snacks.',
        icon: 'food'));
  } else if (s.avgKcal < g.kcal * 0.7) {
    out.add(Insight(
        InsightKind.warn,
        'Eating very little',
        'You average only ${s.avgKcal.round()} kcal. Eating too little slows you down. Add a healthy snack such as nuts, fruit or curd.',
        icon: 'food'));
  } else {
    out.add(Insight(InsightKind.good, 'Calories on track',
        'Your average of ${s.avgKcal.round()} kcal is close to your ${g.kcal} kcal goal.',
        icon: 'food'));
  }

  // Protein.
  if (s.avgProtein < g.protein * 0.75) {
    out.add(Insight(
        InsightKind.tip,
        'Add more protein',
        'You average ${s.avgProtein.round()} g against ${g.protein} g. Dal, paneer, eggs, curd, sprouts and chicken help.',
        icon: 'food'));
  }

  // Fibre.
  if (s.avgFibre > 0 && s.avgFibre < g.fibre * 0.7) {
    out.add(Insight(
        InsightKind.tip,
        'Eat more fibre',
        'Fibre averages ${s.avgFibre.round()} g, goal ${g.fibre} g. Choose whole wheat roti, millets, dal, vegetables and fruit.',
        icon: 'fibre'));
  }

  // Water.
  final waterDays = week.where((d) => d.waterMl > 0).length;
  if (waterDays == 0) {
    out.add(const Insight(InsightKind.tip, 'Track your water',
        'Log your glasses of water to see how hydrated you are.',
        icon: 'water'));
  } else if (s.avgWaterMl < g.waterMl * 0.7) {
    out.add(Insight(
        InsightKind.tip,
        'Drink more water',
        'You drink about ${(s.avgWaterMl / 1000).toStringAsFixed(1)} L a day, goal ${(g.waterMl / 1000).toStringAsFixed(1)} L. Keep a bottle with you.',
        icon: 'water'));
  } else if (s.avgWaterMl >= g.waterMl) {
    out.add(const Insight(InsightKind.good, 'Well hydrated', 'You are meeting your water goal.',
        icon: 'water'));
  }

  // Steps.
  if (s.avgSteps > 0 && s.avgSteps < g.steps * 0.6) {
    out.add(Insight(
        InsightKind.tip,
        'Walk a little more',
        'You average ${s.avgSteps.round()} steps, goal ${g.steps}. A 15 minute walk after a meal adds about 1,500 steps.',
        icon: 'steps'));
  } else if (s.avgSteps >= g.steps) {
    out.add(Insight(InsightKind.good, 'Great walking',
        'You average ${s.avgSteps.round()} steps a day, above your goal.',
        icon: 'steps'));
  }

  // Sleep.
  if (s.avgSleepMin > 0 && s.avgSleepMin < g.sleepMin * 0.85) {
    out.add(Insight(
        InsightKind.warn,
        'Sleep is short',
        'You sleep about ${(s.avgSleepMin / 60).toStringAsFixed(1)} h, goal ${(g.sleepMin / 60).toStringAsFixed(1)} h. Poor sleep makes hunger harder to control.',
        icon: 'sleep'));
  }

  // Weight trend.
  if (s.weightChangeKg != null && s.weightChangeKg!.abs() >= 0.3) {
    final d = s.weightChangeKg!;
    out.add(Insight(
        InsightKind.tip,
        d < 0 ? 'Weight is going down' : 'Weight is going up',
        'Your weight changed by ${d > 0 ? '+' : ''}${d.toStringAsFixed(1)} kg this week.',
        icon: 'weight'));
  }

  // Streak encouragement.
  final streak = computeStreakDays(week);
  if (streak >= 3) {
    out.add(Insight(InsightKind.good, '$streak day logging streak',
        'Keep going. Logging every day is the strongest habit for reaching your goal.',
        icon: 'streak'));
  }

  // Today not logged yet.
  if (todayStat != null && !todayStat.foodLogged) {
    out.add(const Insight(InsightKind.tip, 'Log today\'s meals',
        'Nothing logged yet today. Add your breakfast to keep your streak.',
        icon: 'food'));
  }

  // Compare with the previous week.
  if (previousWeek.isNotEmpty) {
    final p = summarize(previousWeek);
    if (p.avgSteps > 0 && s.avgSteps > p.avgSteps * 1.15) {
      out.add(const Insight(InsightKind.good, 'More active than last week',
          'Your steps are up compared with last week.',
          icon: 'steps'));
    }
  }

  // Warnings first, then tips, then good news.
  int rank(InsightKind k) => switch (k) {
        InsightKind.warn => 0,
        InsightKind.tip => 1,
        InsightKind.good => 2,
      };
  out.sort((a, b) => rank(a.kind).compareTo(rank(b.kind)));
  return out.take(max).toList();
}

int computeStreakDays(List<DayStat> stats) {
  var i = stats.length - 1;
  if (i >= 0 && !stats[i].foodLogged) i--;
  var n = 0;
  while (i >= 0 && stats[i].foodLogged) {
    n++;
    i--;
  }
  return n;
}
