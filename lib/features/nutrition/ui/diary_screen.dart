import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/storage.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../onboarding_profile/profile_state.dart';
import '../journal_state.dart';
import '../meal_score_state.dart';
import '../nutrition_state.dart';
import 'add_food_screen.dart';
import 'food_rating_chip.dart';
import 'meal_journal.dart';
import 'quick_log_screen.dart';
import 'recipes_screen.dart';
import '../../../core/i18n/i18n.dart';

class DiaryScreen extends ConsumerStatefulWidget {
  const DiaryScreen({super.key});

  @override
  ConsumerState<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends ConsumerState<DiaryScreen> {
  DateTime _day = dateOnly(DateTime.now());

  void _shift(int days) => setState(() => _day = _day.add(Duration(days: days)));

  Future<void> _pickDay() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (d != null) setState(() => _day = dateOnly(d));
  }

  @override
  Widget build(BuildContext context) {
    final key = dayKey(_day);
    final totals = ref.watch(dayTotalsProvider(key));
    final targets = ref.watch(targetsProvider);
    final entries = ref.watch(entriesForDayProvider(key));
    final goal = (targets?.calories ?? 2000).toDouble();
    final remaining = goal - totals.kcal;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Food diary'),
        actions: [
          IconButton(
            tooltip: 'Recipes',
            icon: const Icon(Icons.menu_book_outlined),
            onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => RecipesScreen(day: _day))),
          ),
          IconButton(icon: const Icon(Icons.calendar_month_outlined), onPressed: _pickDay),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => _shift(-1)),
              Text(friendlyDay(_day), style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => _shift(1)),
            ],
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Row(
                    children: [
                      ProgressRing(
                        value: goal <= 0 ? 0 : totals.kcal / goal,
                        size: 110,
                        color: remaining < 0 ? Colors.redAccent : AppColors.emerald,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(remaining.abs().round().toString(),
                                style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                            Text(remaining < 0 ? 'over' : 'left', style: text.labelSmall),
                          ],
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _kv('Goal', '${goal.round()} kcal'),
                            _kv('Eaten', '${totals.kcal.round()} kcal'),
                            _kv('Meals logged', '${entries.length}'),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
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
                  _DayScore(dayKey: key),
                ],
              ),
            ),
          ),
          for (final meal in MealType.values)
            _MealSection(
              meal: meal,
              day: _day,
              entries: entries.where((e) => e.meal == meal).toList(),
            ),
        ],
      ),
    );
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [Text(k), Text(v, style: const TextStyle(fontWeight: FontWeight.w700))],
        ),
      );
}

class _MealSection extends ConsumerWidget {
  const _MealSection({required this.meal, required this.day, required this.entries});
  final MealType meal;
  final DateTime day;
  final List<FoodEntry> entries;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kcal = entries.fold<double>(0, (s, e) => s + e.totalKcal);
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(
          '${meal.label}  -  ${kcal.round()} kcal',
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: context.tr('Copy from previous day'),
                icon: const Icon(Icons.content_copy_outlined, size: 20),
                onPressed: () async {
                  final n = await ref
                      .read(foodLogProvider.notifier)
                      .copyMeal(meal, day.subtract(const Duration(days: 1)), day);
                  if (context.mounted) {
                    toast(context, n == 0
                        ? 'Nothing to copy: no ${meal.label.toLowerCase()} logged the day before'
                        : 'Copied $n item(s)');
                  }
                },
              ),
              IconButton(
                tooltip: 'Quick log (type or speak)',
                icon: const Icon(Icons.bolt, size: 22, color: AppColors.cyan),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => QuickLogScreen(meal: meal, day: day)),
                ),
              ),
              IconButton(
                tooltip: context.tr('Add food'),
                icon: const Icon(Icons.add_circle, color: AppColors.emerald),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => AddFoodScreen(meal: meal, day: day)),
                ),
              ),
            ],
          ),
        ),
        _MealScore(day: day, meal: meal),
        if (entries.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Nothing logged yet', style: text.bodySmall),
            ),
          )
        else
          Card(
            child: Column(
              children: [
                for (var i = 0; i < entries.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  Dismissible(
                    key: ValueKey(entries[i].id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      color: Colors.redAccent,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      child: const Icon(Icons.delete, color: Colors.white),
                    ),
                    onDismissed: (_) =>
                        ref.read(foodLogProvider.notifier).remove(entries[i].id),
                    child: ListTile(
                      title: Text(entries[i].name),
                      subtitle: Text(
                          '${_fmtQty(entries[i].qty)} x ${entries[i].serving}  -  '
                          'P ${entries[i].totalProtein.round()}  C ${entries[i].totalCarbs.round()}  F ${entries[i].totalFat.round()}'),
                      trailing: Text('${entries[i].totalKcal.round()} kcal',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ],
            ),
          ),
        MealJournalRow(day: day, meal: meal),
      ],
    );
  }
}

/// Meal health score badge with a one-line reason.
class _MealScore extends ConsumerWidget {
  const _MealScore({required this.day, required this.meal});
  final DateTime day;
  final MealType meal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(mealScoreProvider(journalKey(dayKey(day), meal)));
    if (r == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          ScoreBadge(result: r),
          const SizedBox(width: 8),
          Expanded(
            child: Text('${r.label}: ${r.why}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}

/// Day health score row inside the summary card.
class _DayScore extends ConsumerWidget {
  const _DayScore({required this.dayKey});
  final String dayKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(dayScoreProvider(dayKey));
    if (r == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        children: [
          ScoreBadge(result: r, large: true),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Day health score  -  ${r.label}',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(r.why, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _fmtQty(double q) => q == q.roundToDouble() ? q.toInt().toString() : q.toString();
