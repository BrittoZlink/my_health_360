import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/storage/storage.dart';
import '../../core/theme/app_theme.dart';
import '../../core/units/units.dart';
import '../../core/widgets/widgets.dart';
import '../activity/activity_state.dart';
import '../activity/ui/activity_screen.dart';
import '../body/body_state.dart';
import '../body/ui/weight_screen.dart';
import '../dashboard_reports/achievements.dart';
import '../dashboard_reports/insights.dart';
import '../dashboard_reports/report_data.dart';
import '../dashboard_reports/ui/progress_screen.dart' show InsightCard;
import '../nutrition/nutrition_state.dart';
import '../nutrition/ui/water_screen.dart';
import '../onboarding_profile/profile_state.dart';
import '../sleep/sleep_state.dart';
import '../sleep/ui/sleep_screen.dart';

/// Daily overview: calories, macros, quick stats, streak and today's top tip.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, required this.onOpenDiary, this.onOpenProgress});
  final VoidCallback onOpenDiary;
  final VoidCallback? onOpenProgress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final targets = ref.watch(targetsProvider);
    final today = dayKey(DateTime.now());
    final totals = ref.watch(dayTotalsProvider(today));
    final water = ref.watch(waterTodayProvider);
    final steps = ref.watch(stepsProvider).today;
    final stepGoal = ref.watch(stepGoalProvider);
    final burned = ref.watch(workoutKcalTodayProvider);
    final lastSleep = ref.watch(lastSleepProvider);
    final weights = ref.watch(weightProvider);
    final units = ref.watch(unitsProvider);
    final goals = ref.watch(dailyGoalsProvider);
    final week = ref.watch(dayStatsProvider(7));
    final streak = computeStreaks(ref.watch(dayStatsProvider(60)), goals).logging;
    final topInsights = buildInsights(week, goals, max: 1);
    final text = Theme.of(context).textTheme;

    final goal = (targets?.calories ?? 2000);
    final eaten = totals.kcal.round();
    final left = goal - eaten + burned;
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? 'Good morning' : (hour < 17 ? 'Good afternoon' : 'Good evening');

    void open(Widget w) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Row(
              children: [
                const AppLogo(size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$greeting, ${profile?.name.split(' ').first ?? ''}',
                          style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                      Text(DateFormat('EEEE, d MMMM').format(DateTime.now()),
                          style: text.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
            if (streak > 0)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: ActionChip(
                    avatar: const Icon(Icons.local_fire_department, color: Colors.orange, size: 18),
                    label: Text('$streak day logging streak'),
                    onPressed: onOpenProgress,
                  ),
                ),
              ),
            const SizedBox(height: 14),
            Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: onOpenDiary,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          ProgressRing(
                            value: goal <= 0 ? 0 : eaten / (goal + burned),
                            size: 120,
                            strokeWidth: 13,
                            color: left < 0 ? Colors.redAccent : AppColors.emerald,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('${left.abs()}',
                                    style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                                Text(left < 0 ? 'kcal over' : 'kcal left', style: text.labelSmall),
                              ],
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Column(
                              children: [
                                _row('Goal', '$goal'),
                                _row('Food', '$eaten'),
                                _row('Exercise', '$burned'),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          MacroBar(
                              label: 'Protein',
                              value: totals.protein,
                              target: (targets?.macros.proteinG ?? 60).toDouble(),
                              color: AppColors.protein),
                          const SizedBox(width: 12),
                          MacroBar(
                              label: 'Carbs',
                              value: totals.carbs,
                              target: (targets?.macros.carbsG ?? 250).toDouble(),
                              color: AppColors.carbs),
                          const SizedBox(width: 12),
                          MacroBar(
                              label: 'Fat',
                              value: totals.fat,
                              target: (targets?.macros.fatG ?? 60).toDouble(),
                              color: AppColors.fat),
                          const SizedBox(width: 12),
                          MacroBar(
                              label: 'Fibre',
                              value: totals.fibre,
                              target: (targets?.fibreG ?? 30).toDouble(),
                              color: AppColors.fibre),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (topInsights.isNotEmpty) ...[
              const SizedBox(height: 14),
              GestureDetector(onTap: onOpenProgress, child: InsightCard(insight: topInsights.first)),
            ],
            const SizedBox(height: 14),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.25,
              children: [
                StatTile(
                  icon: Icons.water_drop,
                  color: AppColors.water,
                  label: 'Water',
                  value: '${(water / 1000).toStringAsFixed(2)} L',
                  sub: 'Goal ${((targets?.waterMl ?? 2500) / 1000).toStringAsFixed(1)} L',
                  onTap: () => open(const WaterScreen()),
                ),
                StatTile(
                  icon: Icons.directions_walk,
                  color: AppColors.steps,
                  label: 'Steps',
                  value: NumberFormat.decimalPattern().format(steps),
                  sub: 'Goal ${NumberFormat.decimalPattern().format(stepGoal)}',
                  onTap: () => open(const ActivityScreen()),
                ),
                StatTile(
                  icon: Icons.bedtime,
                  color: AppColors.sleep,
                  label: 'Last sleep',
                  value: lastSleep == null ? '-' : formatMinutes(lastSleep.minutes),
                  onTap: () => open(const SleepScreen()),
                ),
                StatTile(
                  icon: Icons.monitor_weight_outlined,
                  color: AppColors.carbs,
                  label: 'Weight',
                  value: units.formatWeight(weights.isNotEmpty ? weights.last.kg : profile?.weightKg ?? 0),
                  sub: profile == null ? null : 'BMI ${targets?.bmi.toStringAsFixed(1)}',
                  onTap: () => open(const WeightScreen()),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [Text(k), Text(v, style: const TextStyle(fontWeight: FontWeight.w700))],
        ),
      );
}
