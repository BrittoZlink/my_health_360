import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../data/indian_foods.dart';
import '../health_score.dart';
import '../nutrition_state.dart';
import 'food_rating_chip.dart';
import 'quick_log_screen.dart';
import 'recipes_screen.dart';
import '../../../core/i18n/i18n.dart';

class AddFoodScreen extends ConsumerStatefulWidget {
  const AddFoodScreen({super.key, required this.meal, required this.day});
  final MealType meal;
  final DateTime day;

  @override
  ConsumerState<AddFoodScreen> createState() => _AddFoodScreenState();
}

class _AddFoodScreenState extends ConsumerState<AddFoodScreen> {
  String _query = '';

  List<FoodItem> _filter(List<FoodItem> foods) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return foods;
    return foods
        .where((f) => f.name.toLowerCase().contains(q) || f.category.toLowerCase().contains(q))
        .toList();
  }

  Future<void> _addSheet(FoodItem food) async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _QuantitySheet(food: food, meal: widget.meal, day: widget.day),
    );
    if (added == true && mounted) {
      toast(context, '${food.name} added to ${widget.meal.label}');
    }
  }

  Future<void> _createCustom() async {
    final food = await showDialog<FoodItem>(
      context: context,
      builder: (_) => const _CustomFoodDialog(),
    );
    if (food != null && mounted) _addSheet(food);
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(allFoodsProvider);
    final recent = ref.watch(recentFoodsProvider);
    final favIds = ref.watch(favoritesProvider);
    final custom = ref.watch(customFoodsProvider);
    final favorites = all.where((f) => favIds.contains(f.id)).toList();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Add to ${widget.meal.label}'),
          actions: [
            IconButton(
              tooltip: 'Quick log (type or speak)',
              icon: const Icon(Icons.bolt, color: AppColors.cyan),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => QuickLogScreen(meal: widget.meal, day: widget.day))),
            ),
            IconButton(
              tooltip: 'Recipes',
              icon: const Icon(Icons.menu_book_outlined),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => RecipesScreen(meal: widget.meal, day: widget.day))),
            ),
          ],
          bottom: TabBar(tabs: [
            Tab(text: 'All'),
            Tab(text: context.tr('Recent')),
            Tab(text: context.tr('Favourites')),
          ]),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _createCustom,
          icon: const Icon(Icons.add),
          label: Text(context.tr('Custom food')),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  hintText: 'Search roti, dal, idli, paneer...',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _FoodList(
                    foods: _filter(all),
                    groupByCategory: _query.trim().isEmpty,
                    onTap: _addSheet,
                    customIds: {for (final c in custom) c.id},
                  ),
                  _FoodList(
                    foods: _filter(recent),
                    emptyText: 'Foods you log will show up here',
                    onTap: _addSheet,
                    customIds: {for (final c in custom) c.id},
                  ),
                  _FoodList(
                    foods: _filter(favorites),
                    emptyText: 'Tap the star on a food to save it here',
                    onTap: _addSheet,
                    customIds: {for (final c in custom) c.id},
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FoodList extends ConsumerWidget {
  const _FoodList({
    required this.foods,
    required this.onTap,
    required this.customIds,
    this.groupByCategory = false,
    this.emptyText = 'No foods found. Try another search or create a custom food.',
  });
  final List<FoodItem> foods;
  final void Function(FoodItem) onTap;
  final Set<String> customIds;
  final bool groupByCategory;
  final String emptyText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (foods.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(emptyText, textAlign: TextAlign.center),
        ),
      );
    }
    final favs = ref.watch(favoritesProvider);
    final rows = <Widget>[];
    String? lastCat;
    for (final f in foods) {
      if (groupByCategory && f.category != lastCat) {
        lastCat = f.category;
        rows.add(Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
          child: Text(f.category,
              style: Theme.of(context)
                  .textTheme
                  .labelLarge
                  ?.copyWith(color: AppColors.cyan, fontWeight: FontWeight.w700)),
        ));
      }
      rows.add(ListTile(
        title: Text(f.name),
        subtitle: Wrap(
          spacing: 8,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (f.category == 'Recipe' && !groupByCategory)
              const Text('Recipe', style: TextStyle(color: AppColors.cyan, fontWeight: FontWeight.w700)),
            Text('${f.serving}  -  ${f.kcal.round()} kcal'),
            FoodRatingChip(food: f),
          ],
        ),
        onTap: () => onTap(f),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (customIds.contains(f.id))
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 20),
                onPressed: () => ref.read(customFoodsProvider.notifier).remove(f.id),
              ),
            IconButton(
              icon: Icon(favs.contains(f.id) ? Icons.star : Icons.star_border,
                  color: favs.contains(f.id) ? Colors.amber : null),
              onPressed: () => ref.read(favoritesProvider.notifier).toggle(f.id),
            ),
          ],
        ),
      ));
    }
    return ListView(padding: const EdgeInsets.only(bottom: 90), children: rows);
  }
}

class _QuantitySheet extends ConsumerStatefulWidget {
  const _QuantitySheet({required this.food, required this.meal, required this.day});
  final FoodItem food;
  final MealType meal;
  final DateTime day;

  @override
  ConsumerState<_QuantitySheet> createState() => _QuantitySheetState();
}

class _QuantitySheetState extends ConsumerState<_QuantitySheet> {
  double _qty = 1;

  @override
  Widget build(BuildContext context) {
    final f = widget.food;
    final text = Theme.of(context).textTheme;
    Widget macro(String l, double v, Color c) => Expanded(
          child: Column(children: [
            Text('${v.toStringAsFixed(1)} g',
                style: text.titleSmall?.copyWith(color: c, fontWeight: FontWeight.w700)),
            Text(l, style: text.bodySmall),
          ]),
        );
    return Padding(
      padding: EdgeInsets.fromLTRB(
          24, 0, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(f.name, style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('1 serving = ${f.serving}', style: text.bodySmall),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              FoodRatingChip(food: f),
              const SizedBox(width: 8),
              Flexible(child: Text(rateFood(f).reason, style: text.bodySmall)),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filledTonal(
                onPressed: _qty > 0.5 ? () => setState(() => _qty -= 0.5) : null,
                icon: const Icon(Icons.remove),
              ),
              SizedBox(
                width: 110,
                child: Text(
                  _qty == _qty.roundToDouble() ? '${_qty.toInt()}' : '$_qty',
                  textAlign: TextAlign.center,
                  style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              IconButton.filledTonal(
                onPressed: () => setState(() => _qty += 0.5),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text('${(f.kcal * _qty).round()} kcal',
              style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          Row(children: [
            macro('Protein', f.protein * _qty, AppColors.protein),
            macro('Carbs', f.carbs * _qty, AppColors.carbs),
            macro('Fat', f.fat * _qty, AppColors.fat),
            macro('Fibre', f.fibre * _qty, AppColors.fibre),
          ]),
          const SizedBox(height: 22),
          FilledButton(
            onPressed: () async {
              await ref.read(foodLogProvider.notifier).add(FoodEntry.fromFood(
                    food: f,
                    date: widget.day,
                    meal: widget.meal,
                    qty: _qty,
                  ));
              if (context.mounted) Navigator.pop(context, true);
            },
            child: Text('Add to ${widget.meal.label}'),
          ),
        ],
      ),
    );
  }
}

class _CustomFoodDialog extends ConsumerStatefulWidget {
  const _CustomFoodDialog();

  @override
  ConsumerState<_CustomFoodDialog> createState() => _CustomFoodDialogState();
}

class _CustomFoodDialogState extends ConsumerState<_CustomFoodDialog> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _serving = TextEditingController(text: '1 serving');
  final _kcal = TextEditingController();
  final _p = TextEditingController();
  final _c = TextEditingController();
  final _f = TextEditingController();
  final _fi = TextEditingController();

  @override
  void dispose() {
    for (final c in [_name, _serving, _kcal, _p, _c, _f, _fi]) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _num(TextEditingController c, String label, {bool required = false}) => TextFormField(
        controller: c,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label),
        validator: (v) {
          if ((v ?? '').trim().isEmpty) return required ? 'Required' : null;
          final n = parseNum(v);
          return (n == null || n < 0) ? 'Invalid' : null;
        },
      );

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(context.tr('Custom food')),
        content: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(labelText: context.tr('Food name')),
                  validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _serving,
                  decoration: InputDecoration(labelText: context.tr('Serving (e.g. 1 katori)')),
                ),
                const SizedBox(height: 10),
                _num(_kcal, 'Calories per serving (kcal)', required: true),
                const SizedBox(height: 10),
                _num(_p, 'Protein (g)'),
                const SizedBox(height: 10),
                _num(_c, 'Carbs (g)'),
                const SizedBox(height: 10),
                _num(_f, 'Fat (g)'),
                const SizedBox(height: 10),
                _num(_fi, 'Fibre (g)'),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(context.tr('Cancel'))),
          TextButton(
            onPressed: () async {
              if (!_form.currentState!.validate()) return;
              final item = await ref.read(customFoodsProvider.notifier).add(
                    name: _name.text.trim(),
                    serving: _serving.text.trim().isEmpty ? '1 serving' : _serving.text.trim(),
                    kcal: parseNum(_kcal.text)!,
                    protein: parseNum(_p.text) ?? 0,
                    carbs: parseNum(_c.text) ?? 0,
                    fat: parseNum(_f.text) ?? 0,
                    fibre: parseNum(_fi.text) ?? 0,
                  );
              if (context.mounted) Navigator.pop(context, item);
            },
            child: Text(context.tr('Save')),
          ),
        ],
      );
}
