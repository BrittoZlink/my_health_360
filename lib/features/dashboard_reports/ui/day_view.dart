import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/i18n.dart';
import '../../../core/storage/storage.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/units/units.dart';
import '../../../core/widgets/widgets.dart';
import '../../activity/activity_state.dart';
import '../../nutrition/nutrition_state.dart';
import '../report_data.dart';

/// Everything logged on one day. Pure data: [dayStatsProvider] is for ranges.
final dayStatProvider = Provider.family<DayStat, DateTime>((ref, day) {
  final d = dateOnly(day);
  return buildDayStats(ref.watch(reportInputsProvider), days: 1, end: d).single;
});

/// The "Day" tab of the Progress screen: a date picker row and that day's
/// calories, macros, water, steps, sleep, exercise, weight, meals and workouts.
class DayProgressView extends ConsumerWidget {
  const DayProgressView({super.key, required this.day, required this.onChanged});

  final DateTime day;
  final ValueChanged<DateTime> onChanged;

  Future<void> _pick(BuildContext context, WidgetRef ref) async {
    final today = dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: day.isAfter(today) ? today : day,
      firstDate: DateTime(today.year - 3),
      lastDate: today,
    );
    if (picked != null) onChanged(dateOnly(picked));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = dateOnly(DateTime.now());
    final isToday = day == today;
    final s = ref.watch(dayStatProvider(day));
    final goals = ref.watch(dailyGoalsProvider);
    final units = ref.watch(unitsProvider);
    final key = dayKey(day);
    final meals = ref.watch(foodLogProvider).where((e) => e.date == key).toList();
    final workouts = ref.watch(workoutsProvider).where((w) => w.date == key).toList();
    final text = Theme.of(context).textTheme;
    final nothing = s.meals == 0 &&
        s.waterMl == 0 &&
        s.steps == 0 &&
        s.sleepMin == 0 &&
        workouts.isEmpty &&
        s.weightKg == null &&
        s.trackedKm == 0 &&
        s.rideKm == 0;

    Widget goalRow(IconData icon, Color color, String label, double value, double goal, String shown) {
      final pct = goal <= 0 ? 0.0 : (value / goal).clamp(0, 1).toDouble();
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(label, style: text.labelLarge)),
                Text(shown, style: text.bodySmall),
              ]),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: pct,
                  minHeight: 8,
                  color: color,
                  backgroundColor: color.withValues(alpha: 0.18),
                ),
              ),
            ]),
          ),
        ]),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Row(children: [
            IconButton(
              tooltip: 'Previous day',
              icon: const Icon(Icons.chevron_left),
              onPressed: () => onChanged(day.subtract(const Duration(days: 1))),
            ),
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _pick(context, ref),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(children: [
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Icon(Icons.calendar_month, size: 18, color: AppColors.emerald),
                      const SizedBox(width: 6),
                      Text(isToday ? context.tr('Today') : friendlyDay(day),
                          style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                    ]),
                    Text(DateFormat('EEEE, d MMMM yyyy').format(day), style: text.bodySmall),
                  ]),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Next day',
              icon: const Icon(Icons.chevron_right),
              onPressed: isToday ? null : () => onChanged(day.add(const Duration(days: 1))),
            ),
          ]),
        ),
      ),
      if (!isToday)
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            icon: const Icon(Icons.today, size: 18),
            label: Text(context.tr('Back to today')),
            onPressed: () => onChanged(today),
          ),
        ),
      if (nothing)
        const Card(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Text('Nothing was logged on this day.', textAlign: TextAlign.center),
          ),
        )
      else ...[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              goalRow(Icons.local_fire_department, Colors.orange, 'Calories', s.kcal,
                  goals.kcal.toDouble(), '${s.kcal.round()} / ${goals.kcal} kcal'),
              goalRow(Icons.egg_alt_outlined, AppColors.protein, 'Protein', s.protein,
                  goals.protein.toDouble(), '${s.protein.round()} / ${goals.protein} g'),
              goalRow(Icons.grass, AppColors.fibre, 'Fibre', s.fibre, goals.fibre.toDouble(),
                  '${s.fibre.round()} / ${goals.fibre} g'),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('Carbs ${s.carbs.round()} g   -   Fat ${s.fat.round()} g',
                    style: text.bodySmall),
              ),
            ]),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              goalRow(Icons.water_drop, AppColors.water, 'Water', s.waterMl.toDouble(),
                  goals.waterMl.toDouble(), '${s.waterMl} / ${goals.waterMl} ml'),
              goalRow(Icons.directions_walk, AppColors.steps, 'Steps', s.steps.toDouble(),
                  goals.steps.toDouble(),
                  '${NumberFormat.decimalPattern().format(s.steps)} / ${NumberFormat.decimalPattern().format(goals.steps)}'),
              goalRow(Icons.bedtime, AppColors.sleep, 'Sleep', s.sleepMin.toDouble(),
                  goals.sleepMin.toDouble(),
                  '${(s.sleepMin / 60).toStringAsFixed(1)} / ${(goals.sleepMin / 60).toStringAsFixed(1)} h'),
            ]),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _Cell('${s.workoutMin} min', 'exercise'),
              _Cell('${s.workoutKcal}', 'kcal burned'),
              _Cell(s.trackedKm > 0 ? '${s.trackedKm.toStringAsFixed(1)} km' : '-', 'run / cycle'),
              _Cell(s.rideKm > 0 ? '${s.rideKm.toStringAsFixed(1)} km' : '-', 'ride'),
              _Cell(
                  s.weightKg == null
                      ? '-'
                      : '${units.weightValue(s.weightKg!).toStringAsFixed(1)} ${units.weightLabel}',
                  'weight'),
            ]),
          ),
        ),
        if (meals.isNotEmpty) ...[
          SectionTitle(context.tr('Meals')),
          Card(
            child: Column(children: [
              for (final m in MealType.values)
                if (meals.any((e) => e.meal == m))
                  ExpansionTile(
                    shape: const Border(),
                    collapsedShape: const Border(),
                    title: Text(m.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                    trailing: Text(
                        '${meals.where((e) => e.meal == m).fold(0.0, (a, e) => a + e.totalKcal).round()} kcal'),
                    children: [
                      for (final e in meals.where((e) => e.meal == m))
                        ListTile(
                          dense: true,
                          title: Text(e.name),
                          subtitle: Text('${_qty(e.qty)} x ${e.serving}'),
                          trailing: Text('${e.totalKcal.round()} kcal'),
                        ),
                    ],
                  ),
            ]),
          ),
        ],
        if (workouts.isNotEmpty) ...[
          SectionTitle(context.tr('Exercise')),
          Card(
            child: Column(children: [
              for (final w in workouts)
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.fitness_center, color: AppColors.protein),
                  title: Text(workoutTypeById(w.typeId).name),
                  trailing: Text('${w.minutes} min - ${w.kcal} kcal'),
                ),
            ]),
          ),
        ],
      ],
    ]);
  }

  static String _qty(double q) => q == q.roundToDouble() ? '${q.round()}' : q.toStringAsFixed(1);
}

class _Cell extends StatelessWidget {
  const _Cell(this.value, this.label);
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Expanded(
      child: Column(children: [
        Text(value, style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
        Text(label, style: t.bodySmall, textAlign: TextAlign.center),
      ]),
    );
  }
}
