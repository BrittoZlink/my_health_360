import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/health/health_calc.dart';
import '../../../core/storage/storage.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../onboarding_profile/profile_state.dart';
import '../activity_state.dart';
import '../steps/step_service.dart';
import 'activity_picker.dart';
import 'tracking_settings_tiles.dart';
import 'workout_timer_screen.dart';
import '../../../core/i18n/i18n.dart';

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
            title: Text(context.tr('Activity')),
            bottom: TabBar(tabs: [Tab(text: context.tr('Steps')), Tab(text: context.tr('Workouts'))]),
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
                  child: Text(context.tr('Allow')))),
        if (s.status == StepStatus.unavailable)
          _notice(context,
              'Step counting works on Android and iOS phones with a step sensor. It is not available on this device.'),
        const _StepControls(),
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
        SectionTitle(context.tr('Last 7 days')),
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

/// Start / stop switch for automatic step counting and its background options.
class _StepControls extends ConsumerWidget {
  const _StepControls();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stepsProvider);
    final n = ref.read(stepsProvider.notifier);
    final text = Theme.of(context).textTheme;
    final android = StepService.supported;
    final String sub;
    if (!s.enabled) {
      sub = 'Counting is stopped. Steps you walk now are not counted.';
    } else if (s.background) {
      sub = 'Counting all day, even when the app is closed.';
    } else {
      sub = android
          ? 'Starting the background counter...'
          : 'Counting while the app is open.';
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Column(
          children: [
            SwitchListTile(
              secondary: Icon(s.enabled ? Icons.play_circle_outline : Icons.pause_circle_outline,
                  color: AppColors.steps),
              title: Text(context.tr('Count steps automatically'),
                  style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(sub, style: text.bodySmall),
              value: s.enabled,
              onChanged: (v) => n.setEnabled(v),
            ),
            if (s.enabled) ...[const Divider(height: 1), const StepIntervalTile()],
            if (android && s.enabled) ...[
              const Divider(height: 1),
              SwitchListTile(
                secondary: const Icon(Icons.restart_alt, color: AppColors.cyan),
                title: Text(context.tr('Start when the phone restarts')),
                value: s.startOnBoot,
                onChanged: (v) => n.setStartOnBoot(v),
              ),
              const StepNotificationTile(),
              FutureBuilder<bool>(
                future: StepService.ignoringBatteryOptimisation,
                builder: (context, snap) => snap.data == false
                    ? ListTile(
                        leading: const Icon(Icons.battery_alert, color: Colors.amber),
                        title: Text(context.tr('Allow background running')),
                        subtitle: const Text(
                            'Some phones stop counting to save battery. Allow it so steps keep counting.'),
                        trailing: TextButton(
                          onPressed: () async {
                            await StepService.requestIgnoreBatteryOptimisation();
                            if (context.mounted) (context as Element).markNeedsBuild();
                          },
                          child: Text(context.tr('Allow')),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ],
        ),
      ),
    );
  }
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
    final allTypes = ref.watch(allWorkoutTypesProvider);

    Widget tile(WorkoutEntry w) => ListTile(
          leading: const CircleAvatar(
            backgroundColor: Color(0x3300BEFF),
            child: Icon(Icons.fitness_center, color: AppColors.cyan),
          ),
          title: Text(workoutTypeIn(allTypes, w.typeId).name),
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
                      Text(context.tr('kcal burned today'), style: text.bodySmall),
                    ]),
                    Column(children: [
                      Text('$minToday',
                          style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                      Text(context.tr('minutes today'), style: text.bodySmall),
                    ]),
                  ],
                ),
              ),
            ),
            SectionTitle(context.tr('Today')),
            Card(
              child: today.isEmpty
                  ? Padding(
                      padding: EdgeInsets.all(16), child: Text(context.tr('No workouts logged today')))
                  : Column(children: [for (final w in today) tile(w)]),
            ),
            if (earlier.isNotEmpty) ...[
              SectionTitle(context.tr('Earlier')),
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
                tooltip: context.tr('Workout timer'),
                onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const WorkoutTimerScreen())),
                child: const Icon(Icons.timer_outlined),
              ),
              const SizedBox(height: 12),
              FloatingActionButton.extended(
                heroTag: 'add_workout',
                onPressed: () => showAddWorkout(context, ref),
                icon: const Icon(Icons.add),
                label: Text(context.tr('Log workout')),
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
  var type = workoutTypeIn(ref.read(allWorkoutTypesProvider), initialType);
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
        title: Text(context.tr('Log workout')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () async {
                  final t = await pickWorkoutType(ctx, selectedId: type.id);
                  if (t == null) return;
                  setS(() {
                    type = t;
                    if (!kcalEdited) kcal.text = '${auto()}';
                  });
                },
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: context.tr('Activity'),
                    suffixIcon: Icon(Icons.arrow_drop_down),
                  ),
                  child: Text('${type.name}  (MET ${type.met.toStringAsFixed(1)})'),
                ),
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
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(context.tr('Cancel'))),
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
            child: Text(context.tr('Save')),
          ),
        ],
      ),
    ),
  );
  minutes.dispose();
  kcal.dispose();
  notes.dispose();
}
