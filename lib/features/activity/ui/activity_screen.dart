import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/health/health_calc.dart';
import '../../../core/storage/storage.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../onboarding_profile/profile_state.dart';
import '../activity_state.dart';
import 'workout_timer_screen.dart';

/// Hosts the Steps and Workouts tabs. [initialTab] 0 = steps, 1 = workouts.
class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        initialIndex: initialTab,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Activity'),
            bottom: const TabBar(tabs: [Tab(text: 'Steps'), Tab(text: 'Workouts')]),
          ),
          body: const TabBarView(children: [_StepsTab(), _WorkoutsTab()]),
        ),
      );
}

class _StepsTab extends ConsumerWidget {
  const _StepsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stepsProvider);
    final goal = ref.watch(stepGoalProvider);
    final profile = ref.watch(profileProvider);
    final h = profile?.heightCm ?? 170;
    final w = profile?.weightKg ?? 65;
    final km = HealthCalc.stepsToKm(s.today, h);
    final kcal = HealthCalc.stepsToCalories(s.today, h, w);
    final text = Theme.of(context).textTheme;
    final hist = ref.read(stepsProvider.notifier).history();
    final days = [for (var i = 6; i >= 0; i--) dateOnly(DateTime.now()).subtract(Duration(days: i))];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        if (s.status == StepStatus.permissionDenied)
          _notice(context, 'Allow "Physical activity" permission to count steps.',
              action: TextButton(
                  onPressed: () => ref.read(stepsProvider.notifier).retry(),
                  child: const Text('Allow'))),
        if (s.status == StepStatus.unavailable)
          _notice(context,
              'Step counting works on Android and iOS phones with a step sensor. It is not available on this device.'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                ProgressRing(
                  value: goal <= 0 ? 0 : s.today / goal,
                  size: 200,
                  strokeWidth: 16,
                  color: AppColors.steps,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.directions_walk, color: AppColors.steps, size: 30),
                      Text(NumberFormat.decimalPattern().format(s.today),
                          style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                      Text('of ${NumberFormat.decimalPattern().format(goal)} steps',
                          style: text.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _stat(text, Icons.straighten, '${km.toStringAsFixed(2)} km', 'Distance'),
                    _stat(text, Icons.local_fire_department, '$kcal kcal', 'Burned'),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SectionTitle('Last 7 days'),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 20, 16, 12),
            child: SizedBox(
              height: 180,
              child: BarChart(
                BarChartData(
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    leftTitles: const AxisTitles(),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (v, _) => Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(DateFormat('E').format(days[v.toInt()]),
                              style: const TextStyle(fontSize: 11)),
                        ),
                      ),
                    ),
                  ),
                  extraLinesData: ExtraLinesData(horizontalLines: [
                    HorizontalLine(
                        y: goal.toDouble(),
                        color: AppColors.cyan,
                        strokeWidth: 1.5,
                        dashArray: [6, 4]),
                  ]),
                  barGroups: [
                    for (var i = 0; i < days.length; i++)
                      BarChartGroupData(x: i, barRods: [
                        BarChartRodData(
                          toY: (i == days.length - 1 ? s.today : (hist[dayKey(days[i])] ?? 0))
                              .toDouble(),
                          width: 18,
                          color: AppColors.steps,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ]),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _stat(TextTheme t, IconData i, String v, String l) => Column(children: [
        Icon(i, color: AppColors.cyan),
        const SizedBox(height: 4),
        Text(v, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
        Text(l, style: t.bodySmall),
      ]);

  Widget _notice(BuildContext context, String msg, {Widget? action}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: Colors.amber),
                const SizedBox(width: 12),
                Expanded(child: Text(msg)),
                ?action,
              ],
            ),
          ),
        ),
      );
}

class _WorkoutsTab extends ConsumerWidget {
  const _WorkoutsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(workoutsProvider);
    final todayKey = dayKey(DateTime.now());
    final today = all.where((w) => w.date == todayKey).toList();
    final earlier = all.where((w) => w.date != todayKey).toList().reversed.take(20).toList();
    final kcalToday = today.fold<int>(0, (s, w) => s + w.kcal);
    final minToday = today.fold<int>(0, (s, w) => s + w.minutes);
    final text = Theme.of(context).textTheme;

    Widget tile(WorkoutEntry w) => ListTile(
          leading: const CircleAvatar(
            backgroundColor: Color(0x3300BEFF),
            child: Icon(Icons.fitness_center, color: AppColors.cyan),
          ),
          title: Text(workoutTypeById(w.typeId).name),
          subtitle: Text(
              '${w.minutes} min  -  ${w.kcal} kcal${w.date == todayKey ? '' : '  -  ${DateFormat('d MMM').format(DateTime.parse(w.date))}'}'
              '${w.notes.isEmpty ? '' : '\n${w.notes}'}'),
          isThreeLine: w.notes.isNotEmpty,
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => ref.read(workoutsProvider.notifier).remove(w.id),
          ),
        );

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(children: [
                      Text('$kcalToday',
                          style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                      Text('kcal burned today', style: text.bodySmall),
                    ]),
                    Column(children: [
                      Text('$minToday',
                          style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                      Text('minutes today', style: text.bodySmall),
                    ]),
                  ],
                ),
              ),
            ),
            const SectionTitle('Today'),
            Card(
              child: today.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(16), child: Text('No workouts logged today'))
                  : Column(children: [for (final w in today) tile(w)]),
            ),
            if (earlier.isNotEmpty) ...[
              const SectionTitle('Earlier'),
              Card(child: Column(children: [for (final w in earlier) tile(w)])),
            ],
          ],
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              FloatingActionButton.small(
                heroTag: 'timer',
                tooltip: 'Workout timer',
                onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const WorkoutTimerScreen())),
                child: const Icon(Icons.timer_outlined),
              ),
              const SizedBox(height: 12),
              FloatingActionButton.extended(
                heroTag: 'add_workout',
                onPressed: () => showAddWorkout(context, ref),
                icon: const Icon(Icons.add),
                label: const Text('Log workout'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Shared by the workouts tab and the timer screen ("save as workout").
Future<void> showAddWorkout(
  BuildContext context,
  WidgetRef ref, {
  int initialMinutes = 30,
  String initialType = 'brisk_walk',
}) async {
  final weight = ref.read(profileProvider)?.weightKg ?? 65;
  var type = workoutTypeById(initialType);
  final minutes = TextEditingController(text: '$initialMinutes');
  final kcal = TextEditingController();
  final notes = TextEditingController();
  var kcalEdited = false;

  int auto() => HealthCalc.workoutCalories(
      met: type.met, weightKg: weight, minutes: parseNum(minutes.text)?.round() ?? 0);

  kcal.text = '${auto()}';

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        title: const Text('Log workout'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<WorkoutType>(
                initialValue: type,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Activity'),
                items: [
                  for (final t in kWorkoutTypes) DropdownMenuItem(value: t, child: Text(t.name)),
                ],
                onChanged: (t) => setS(() {
                  type = t ?? type;
                  if (!kcalEdited) kcal.text = '${auto()}';
                }),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: minutes,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Duration (minutes)'),
                onChanged: (_) => setS(() {
                  if (!kcalEdited) kcal.text = '${auto()}';
                }),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: kcal,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                    labelText: 'Calories burned (kcal)',
                    helperText: 'Estimated from your weight. You can edit it.'),
                onChanged: (_) => kcalEdited = true,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notes,
                decoration: const InputDecoration(labelText: 'Notes (optional)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              final m = parseNum(minutes.text)?.round();
              final k = parseNum(kcal.text)?.round();
              if (m == null || m <= 0 || m > 1440 || k == null || k < 0) return;
              await ref.read(workoutsProvider.notifier).add(
                    day: DateTime.now(),
                    typeId: type.id,
                    minutes: m,
                    kcal: k,
                    notes: notes.text.trim(),
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
  minutes.dispose();
  kcal.dispose();
  notes.dispose();
}
