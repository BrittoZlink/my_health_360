import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/units/units.dart';
import '../../../core/widgets/widgets.dart';
import '../../body/body_state.dart';
import '../../onboarding_profile/profile_state.dart';
import '../achievements.dart';
import '../insights.dart';
import '../report_data.dart';
import '../../../core/storage/storage.dart' show dateOnly;
import 'achievements_screen.dart';
import 'day_view.dart';
import '../../../core/i18n/i18n.dart';

/// Weekly / monthly charts, the weekly summary, streaks and insights.
class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key});

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  /// 7, 30 or 90 for the range tabs; 0 for the Day tab.
  int _days = 7;
  DateTime _day = dateOnly(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final dayMode = _days == 0;
    final stats = ref.watch(dayStatsProvider(dayMode ? 7 : _days));
    final goals = ref.watch(dailyGoalsProvider);
    final summary = summarize(stats);
    final weekStats = ref.watch(dayStatsProvider(7));
    final prevWeek = ref.watch(dayStatsProvider(14)).take(7).toList();
    final year = ref.watch(dayStatsProvider(365));
    final streaks = computeStreaks(year, goals);
    final insights = buildInsights(weekStats, goals, previousWeek: prevWeek);
    final profile = ref.watch(profileProvider);
    final weights = ref.watch(weightProvider);
    final achievements = computeAchievements(
      year,
      goals,
      startWeightKg: weights.isEmpty ? null : weights.first.kg,
      currentWeightKg: weights.isEmpty ? profile?.weightKg : weights.last.kg,
      goalWeightKg: profile?.goalWeightKg,
    );
    final earned = achievements.where((a) => a.earned).length;
    final units = ref.watch(unitsProvider);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Progress')),
        actions: [
          IconButton(
            tooltip: 'Share weekly summary',
            icon: const Icon(Icons.ios_share),
            onPressed: () => SharePlus.instance.share(
                ShareParams(text: weeklySummaryText(ref.read(dayStatsProvider(7)), goals, units))),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          SegmentedButton<int>(
            showSelectedIcon: false, // the tick took the room "Week" needs
            segments: [
              for (final (days, label) in const [(7, 'Week'), (30, 'Month'), (90, '3 months'), (0, 'Day')])
                ButtonSegment(
                  value: days,
                  // One line always: long or large text shrinks instead of wrapping.
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(context.tr(label), maxLines: 1, softWrap: false),
                  ),
                ),
            ],
            selected: {_days},
            onSelectionChanged: (s) => setState(() {
              _days = s.first;
              // The Day tab always opens on today.
              if (_days == 0) _day = dateOnly(DateTime.now());
            }),
          ),
          const SizedBox(height: 14),
          if (dayMode)
            DayProgressView(day: _day, onChanged: (d) => setState(() => _day = d))
          else ...[
          _StreakRow(streaks: streaks),
          const SizedBox(height: 12),
          _SummaryCard(summary: summary, goals: goals, days: _days, units: units),
          if (insights.isNotEmpty) ...[
            SectionTitle(context.tr('Insights for you')),
            for (final i in insights) InsightCard(insight: i),
          ],
          SectionTitle(context.tr('Calories (kcal)'),
              trailing: Text('goal ${goals.kcal}', style: text.bodySmall)),
          _BarCard(
            stats: stats,
            value: (s) => s.kcal,
            goal: goals.kcal.toDouble(),
            color: AppColors.emerald,
          ),
          SectionTitle('Weight (${units.weightLabel})'),
          _WeightCard(stats: stats, units: units),
          SectionTitle(context.tr('Water (ml)'),
              trailing: Text('goal ${goals.waterMl}', style: text.bodySmall)),
          _BarCard(
              stats: stats,
              value: (s) => s.waterMl.toDouble(),
              goal: goals.waterMl.toDouble(),
              color: AppColors.water),
          SectionTitle(context.tr('Steps'), trailing: Text('goal ${goals.steps}', style: text.bodySmall)),
          _BarCard(
              stats: stats,
              value: (s) => s.steps.toDouble(),
              goal: goals.steps.toDouble(),
              color: AppColors.steps),
          SectionTitle(context.tr('Sleep (hours)'),
              trailing: Text('goal ${(goals.sleepMin / 60).toStringAsFixed(1)} h',
                  style: text.bodySmall)),
          _BarCard(
              stats: stats,
              value: (s) => s.sleepMin / 60,
              goal: goals.sleepMin / 60,
              color: AppColors.sleep,
              decimals: 1),
          SectionTitle(context.tr('Run and cycle (km)')),
          _BarCard(
              stats: stats,
              value: (s) => s.trackedKm,
              goal: null,
              color: AppColors.emerald,
              decimals: 1),
          SectionTitle(context.tr('Rides (km)')),
          _BarCard(
              stats: stats,
              value: (s) => s.rideKm,
              goal: null,
              color: AppColors.carbs,
              decimals: 1),
          SectionTitle('Resting heart rate (bpm)'),
          _HeartCard(stats: stats),
          SectionTitle(context.tr('Exercise (kcal burned)')),
          _BarCard(
              stats: stats,
              value: (s) => s.workoutKcal.toDouble(),
              goal: null,
              color: AppColors.protein),
          SectionTitle(context.tr('Achievements')),
          Card(
            child: ListTile(
              leading: const Icon(Icons.emoji_events, color: AppColors.carbs, size: 32),
              title: Text('$earned of ${achievements.length} badges earned',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Tap to see all badges and your progress'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => AchievementsScreen(achievements: achievements, streaks: streaks))),
            ),
          ),
          ],
        ],
      ),
    );
  }
}

/// Plain-text weekly summary used by the Share button.
String weeklySummaryText(List<DayStat> week, DailyGoals g, Units units) {
  final s = summarize(week);
  final b = StringBuffer('My Health 360 - my week\n');
  b.writeln('Days with food logged: ${s.loggedDays} of ${s.days}');
  b.writeln('Calories: ${s.avgKcal.round()} kcal a day (goal ${g.kcal})');
  b.writeln('Protein: ${s.avgProtein.round()} g, fibre: ${s.avgFibre.round()} g a day');
  b.writeln('Water: ${(s.avgWaterMl / 1000).toStringAsFixed(1)} L a day');
  b.writeln('Steps: ${s.avgSteps.round()} a day (goal ${g.steps})');
  b.writeln('Sleep: ${(s.avgSleepMin / 60).toStringAsFixed(1)} h a night');
  b.writeln('Exercise: ${s.totalWorkoutMin} min, ${s.totalWorkoutKcal} kcal burned');
  if (s.weightChangeKg != null) {
    final wc = units.weightValue(s.weightChangeKg!.abs()) * (s.weightChangeKg! < 0 ? -1 : 1);
    b.writeln('Weight change: ${wc > 0 ? '+' : ''}${wc.toStringAsFixed(1)} ${units.weightLabel}');
  }
  return b.toString().trimRight();
}

class _StreakRow extends StatelessWidget {
  const _StreakRow({required this.streaks});
  final Streaks streaks;

  @override
  Widget build(BuildContext context) {
    Widget chip(IconData i, Color c, int n, String l) => Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(children: [
                Icon(i, color: c),
                const SizedBox(height: 4),
                Text('$n', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                Text(l, style: Theme.of(context).textTheme.bodySmall),
              ]),
            ),
          ),
        );
    return Row(children: [
      chip(Icons.local_fire_department, Colors.orange, streaks.logging, 'day logging streak'),
      chip(Icons.water_drop, AppColors.water, streaks.water, 'day water streak'),
      chip(Icons.directions_walk, AppColors.steps, streaks.steps, 'day step streak'),
    ]);
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard(
      {required this.summary, required this.goals, required this.days, required this.units});
  final Units units;
  final PeriodSummary summary;
  final DailyGoals goals;
  final int days;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget cell(String v, String l) => Expanded(
          child: Column(children: [
            Text(v, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            Text(l, style: text.bodySmall, textAlign: TextAlign.center),
          ]),
        );
    final wc = summary.weightChangeKg == null
        ? null
        : units.weightValue(summary.weightChangeKg!.abs()) * (summary.weightChangeKg! < 0 ? -1 : 1);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Text(days == 7 ? 'This week at a glance' : 'Last $days days at a glance',
              style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Row(children: [
            cell('${summary.avgKcal.round()}', 'avg kcal / day'),
            cell('${summary.avgProtein.round()} g', 'avg protein'),
            cell('${summary.avgFibre.round()} g', 'avg fibre'),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            cell(NumberFormat.decimalPattern().format(summary.avgSteps.round()), 'avg steps'),
            cell((summary.avgWaterMl / 1000).toStringAsFixed(1), 'avg litres water'),
            cell((summary.avgSleepMin / 60).toStringAsFixed(1), 'avg hours sleep'),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            cell('${summary.loggedDays}/${summary.days}', 'days food logged'),
            cell('${summary.totalWorkoutMin} min', 'exercise'),
            cell(wc == null ? '-' : '${wc > 0 ? '+' : ''}${wc.toStringAsFixed(1)} ${units.weightLabel}', 'weight change'),
          ]),
        ]),
      ),
    );
  }
}

class InsightCard extends StatelessWidget {
  const InsightCard({super.key, required this.insight});
  final Insight insight;

  static IconData _icon(String name) => switch (name) {
        'food' => Icons.restaurant,
        'water' => Icons.water_drop,
        'steps' => Icons.directions_walk,
        'sleep' => Icons.bedtime,
        'weight' => Icons.monitor_weight_outlined,
        'streak' => Icons.local_fire_department,
        'fibre' => Icons.grass,
        _ => Icons.lightbulb_outline,
      };

  @override
  Widget build(BuildContext context) {
    final color = switch (insight.kind) {
      InsightKind.good => AppColors.emerald,
      InsightKind.tip => AppColors.cyan,
      InsightKind.warn => Colors.amber,
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.16),
              child: Icon(_icon(insight.icon), color: color)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(insight.title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(insight.body, style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _BarCard extends StatelessWidget {
  const _BarCard({
    required this.stats,
    required this.value,
    required this.goal,
    required this.color,
    this.decimals = 0,
  });
  final List<DayStat> stats;
  final double Function(DayStat) value;
  final double? goal;
  final Color color;
  final int decimals;

  @override
  Widget build(BuildContext context) {
    final values = [for (final s in stats) value(s)];
    final maxV = values.fold<double>(goal ?? 0, math.max);
    if (maxV <= 0) {
      return Card(
          child: Padding(padding: EdgeInsets.all(20), child: Text(context.tr('No data for this period yet.'))));
    }
    final n = stats.length;
    final labelEvery = (n / 7).ceil();
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 18, 14, 8),
        child: SizedBox(
          height: 170,
          child: BarChart(
            BarChartData(
              maxY: maxV * 1.15,
              gridData: const FlGridData(show: false),
              borderData: FlBorderData(show: false),
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipItem: (g, gi, rod, ri) => BarTooltipItem(
                    '${DateFormat('d MMM').format(stats[g.x].date)}\n${rod.toY.toStringAsFixed(decimals)}',
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                  ),
                ),
              ),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                leftTitles: const AxisTitles(),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 24,
                    getTitlesWidget: (v, _) {
                      final i = v.toInt();
                      if (i < 0 || i >= n || (n - 1 - i) % labelEvery != 0) return const SizedBox();
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(DateFormat(n <= 7 ? 'E' : 'd/M').format(stats[i].date),
                            style: const TextStyle(fontSize: 10)),
                      );
                    },
                  ),
                ),
              ),
              extraLinesData: goal == null
                  ? null
                  : ExtraLinesData(horizontalLines: [
                      HorizontalLine(
                          y: goal!, color: AppColors.cyan, strokeWidth: 1.4, dashArray: [6, 4]),
                    ]),
              barGroups: [
                for (var i = 0; i < n; i++)
                  BarChartGroupData(x: i, barRods: [
                    BarChartRodData(
                      toY: values[i],
                      width: n <= 7 ? 18 : (n <= 30 ? 6 : 2.5),
                      color: color,
                      borderRadius: BorderRadius.circular(n <= 7 ? 6 : 2),
                    ),
                  ]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeartCard extends StatelessWidget {
  const _HeartCard({required this.stats});
  final List<DayStat> stats;

  @override
  Widget build(BuildContext context) {
    final pts = <FlSpot>[
      for (var i = 0; i < stats.length; i++)
        if (stats[i].restingBpm != null) FlSpot(i.toDouble(), stats[i].restingBpm!),
    ];
    if (pts.isEmpty) {
      return const Card(
          child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('Measure your heart rate at rest to see the trend.')));
    }
    final ys = pts.map((p) => p.y);
    final lo = ys.reduce(math.min) - 8, hi = ys.reduce(math.max) + 8;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 18, 18, 8),
        child: SizedBox(
          height: 150,
          child: LineChart(LineChartData(
            minX: 0,
            maxX: (stats.length - 1).toDouble(),
            minY: lo,
            maxY: hi,
            gridData: const FlGridData(show: false),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 34,
                      getTitlesWidget: (v, m) =>
                          Text(v.toStringAsFixed(0), style: const TextStyle(fontSize: 10)))),
              bottomTitles: const AxisTitles(),
            ),
            lineBarsData: [
              LineChartBarData(
                  spots: pts,
                  isCurved: true,
                  color: Colors.redAccent,
                  barWidth: 3,
                  dotData: const FlDotData(show: true)),
            ],
          )),
        ),
      ),
    );
  }
}

class _WeightCard extends StatelessWidget {
  const _WeightCard({required this.stats, required this.units});
  final List<DayStat> stats;
  final Units units;

  @override
  Widget build(BuildContext context) {
    final pts = <FlSpot>[
      for (var i = 0; i < stats.length; i++)
        if (stats[i].weightKg != null) FlSpot(i.toDouble(), units.weightValue(stats[i].weightKg!)),
    ];
    if (pts.length < 2) {
      return const Card(
          child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('Log your weight at least twice in this period to see the trend.')));
    }
    final ys = pts.map((p) => p.y);
    final minY = ys.reduce(math.min), maxY = ys.reduce(math.max);
    final pad = math.max(0.5, (maxY - minY) * 0.25);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 18, 18, 8),
        child: SizedBox(
          height: 170,
          child: LineChart(
            LineChartData(
              minX: 0,
              maxX: (stats.length - 1).toDouble(),
              minY: minY - pad,
              maxY: maxY + pad,
              gridData: const FlGridData(show: false),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 38,
                    getTitlesWidget: (v, meta) => Text(v.toStringAsFixed(0),
                        style: const TextStyle(fontSize: 10)),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 24,
                    interval: math.max(1, (stats.length / 6).floorToDouble()),
                    getTitlesWidget: (v, _) {
                      final i = v.toInt();
                      if (i < 0 || i >= stats.length) return const SizedBox();
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(DateFormat('d/M').format(stats[i].date),
                            style: const TextStyle(fontSize: 10)),
                      );
                    },
                  ),
                ),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: pts,
                  isCurved: true,
                  color: AppColors.carbs,
                  barWidth: 3,
                  dotData: const FlDotData(show: true),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
