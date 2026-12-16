import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../nutrition_state.dart';
import '../recipes_state.dart';
import 'food_picker.dart';
import '../../../core/i18n/i18n.dart';

/// Recipes: your own plus built-in samples. Tap one to see it and add it to the
/// diary as a single item. When opened from a meal, [meal] and [day] are used.
class RecipesScreen extends ConsumerWidget {
  const RecipesScreen({super.key, this.meal, this.day});
  final MealType? meal;
  final DateTime? day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = ref.watch(recipesProvider);
    final text = Theme.of(context).textTheme;

    Widget tile(Recipe r) {
      final n = r.perServing;
      return ListTile(
        title: Text(r.name),
        subtitle: Text(
            '${_fmt(r.servings)} serving(s)  -  per serving: P ${n.protein.round()}  C ${n.carbs.round()}  F ${n.fat.round()}  Fibre ${n.fibre.round()}'),
        trailing: Text('${n.kcal.round()} kcal', style: const TextStyle(fontWeight: FontWeight.w700)),
        onTap: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (_) => _RecipeSheet(recipe: r, meal: meal, day: day),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Recipes')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const RecipeEditorScreen())),
        icon: const Icon(Icons.add),
        label: const Text('New recipe'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
        children: [
          const SectionTitle('My recipes'),
          Card(
            child: mine.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text('Create a recipe from foods in the list and add it to the diary in one tap.',
                        style: text.bodySmall),
                  )
                : Column(children: [for (final r in mine) tile(r)]),
          ),
          const SectionTitle('Sample recipes'),
          Card(child: Column(children: [for (final r in kBuiltInRecipes) tile(r)])),
        ],
      ),
    );
  }
}

class _RecipeSheet extends ConsumerStatefulWidget {
  const _RecipeSheet({required this.recipe, this.meal, this.day});
  final Recipe recipe;
  final MealType? meal;
  final DateTime? day;

  @override
  ConsumerState<_RecipeSheet> createState() => _RecipeSheetState();
}

class _RecipeSheetState extends ConsumerState<_RecipeSheet> {
  late MealType _meal = widget.meal ?? _mealForNow();
  double _qty = 1;

  static MealType _mealForNow() {
    final h = DateTime.now().hour;
    if (h < 11) return MealType.breakfast;
    if (h < 15) return MealType.lunch;
    if (h < 18) return MealType.snack;
    return MealType.dinner;
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.recipe;
    final n = r.perServing;
    final text = Theme.of(context).textTheme;
    Widget macro(String l, double v, Color c) => Expanded(
          child: Column(children: [
            Text('${v.toStringAsFixed(1)} g',
                style: text.titleSmall?.copyWith(color: c, fontWeight: FontWeight.w700)),
            Text(l, style: text.bodySmall),
          ]),
        );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(r.name, style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            Text('Makes ${_fmt(r.servings)} serving(s)', style: text.bodySmall),
            const SizedBox(height: 10),
            for (final i in r.ingredients)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text('${_fmt(i.qty)} x ${i.name}  (${i.serving})'),
              ),
            const SizedBox(height: 14),
            Center(
              child: Text('Per serving: ${(n.kcal * _qty).round()} kcal',
                  style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 8),
            Row(children: [
              macro('Protein', n.protein * _qty, AppColors.protein),
              macro('Carbs', n.carbs * _qty, AppColors.carbs),
              macro('Fat', n.fat * _qty, AppColors.fat),
              macro('Fibre', n.fibre * _qty, AppColors.fibre),
            ]),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.filledTonal(
                  onPressed: _qty > 0.5 ? () => setState(() => _qty -= 0.5) : null,
                  icon: const Icon(Icons.remove),
                ),
                SizedBox(
                  width: 90,
                  child: Text('${_fmt(_qty)} serving',
                      textAlign: TextAlign.center,
                      style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                ),
                IconButton.filledTonal(
                  onPressed: () => setState(() => _qty += 0.5),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                for (final m in MealType.values)
                  ChoiceChip(
                    label: Text(m.label),
                    selected: _meal == m,
                    onSelected: (_) => setState(() => _meal = m),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              icon: const Icon(Icons.add),
              label: Text('Add to ${_meal.label}'),
              onPressed: () async {
                final day = widget.day ?? DateTime.now();
                await ref.read(foodLogProvider.notifier).add(FoodEntry.fromFood(
                    food: r.toFoodItem(), date: day, meal: _meal, qty: _qty));
                if (!context.mounted) return;
                Navigator.pop(context);
                toast(context, '${r.name} added to ${_meal.label}');
              },
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (r.builtIn)
                  TextButton.icon(
                    icon: const Icon(Icons.copy_outlined, size: 18),
                    label: const Text('Make my copy'),
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => RecipeEditorScreen(
                          initial: Recipe(
                            id: 'user_${DateTime.now().microsecondsSinceEpoch}',
                            name: '${r.name} (mine)',
                            servings: r.servings,
                            ingredients: r.ingredients,
                          ),
                        ),
                      ));
                    },
                  )
                else ...[
                  TextButton.icon(
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: Text(context.tr('Edit')),
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => RecipeEditorScreen(initial: r)));
                    },
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: Text(context.tr('Delete')),
                    onPressed: () async {
                      await ref.read(recipesProvider.notifier).remove(r.id);
                      if (context.mounted) Navigator.pop(context);
                    },
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Create or edit a recipe: name, servings and ingredients with live nutrition.
class RecipeEditorScreen extends ConsumerStatefulWidget {
  const RecipeEditorScreen({super.key, this.initial});
  final Recipe? initial;

  @override
  ConsumerState<RecipeEditorScreen> createState() => _RecipeEditorScreenState();
}

class _RecipeEditorScreenState extends ConsumerState<RecipeEditorScreen> {
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  late double _servings = widget.initial?.servings ?? 1;
  late List<RecipeIngredient> _items = [...?widget.initial?.ingredients];

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _addIngredient() async {
    final foods = ref.read(allFoodsProvider).where((f) => f.category != 'Recipe').toList();
    final f = await pickFood(context, foods, title: 'Add an ingredient');
    if (f == null) return;
    setState(() => _items = [..._items, RecipeIngredient.fromFood(f, 1)]);
  }

  void _setQty(int i, double q) {
    if (q < 0.25) return;
    setState(() => _items = [
          for (var k = 0; k < _items.length; k++) k == i ? _items[k].withQty(q) : _items[k]
        ]);
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      toast(context, 'Give the recipe a name');
      return;
    }
    if (_items.isEmpty) {
      toast(context, 'Add at least one ingredient');
      return;
    }
    final r = Recipe(
      id: widget.initial?.id ?? 'user_${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      servings: _servings,
      ingredients: _items,
    );
    await ref.read(recipesProvider.notifier).save(r);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final n = recipePerServing(_items, _servings);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.initial == null ? 'New recipe' : 'Edit recipe'),
        actions: [TextButton(onPressed: _save, child: Text(context.tr('Save')))],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Recipe name'),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Text('Makes'),
              const SizedBox(width: 10),
              IconButton.filledTonal(
                onPressed: _servings > 1 ? () => setState(() => _servings -= 1) : null,
                icon: const Icon(Icons.remove),
              ),
              SizedBox(
                width: 48,
                child: Text(_fmt(_servings),
                    textAlign: TextAlign.center,
                    style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              ),
              IconButton.filledTonal(
                onPressed: () => setState(() => _servings += 1),
                icon: const Icon(Icons.add),
              ),
              const SizedBox(width: 8),
              const Text('serving(s)'),
            ],
          ),
          const SectionTitle('Ingredients'),
          if (_items.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text('Add foods used in the whole recipe, e.g. 3 x Steamed rice.',
                    style: text.bodySmall),
              ),
            ),
          for (var i = 0; i < _items.length; i++)
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_items[i].name, style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text('1 serving = ${_items[i].serving}', style: text.bodySmall),
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _setQty(i, _items[i].qty - 0.5),
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text(_fmt(_items[i].qty), style: const TextStyle(fontWeight: FontWeight.w800)),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _setQty(i, _items[i].qty + 0.5),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => setState(() => _items = [
                            for (var k = 0; k < _items.length; k++)
                              if (k != i) _items[k]
                          ]),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
              ),
            ),
          OutlinedButton.icon(
            onPressed: _addIngredient,
            icon: const Icon(Icons.add),
            label: const Text('Add ingredient'),
          ),
          const SectionTitle('Per serving'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text('${n.kcal.round()} kcal',
                      style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _macro(text, 'Protein', n.protein, AppColors.protein),
                      _macro(text, 'Carbs', n.carbs, AppColors.carbs),
                      _macro(text, 'Fat', n.fat, AppColors.fat),
                      _macro(text, 'Fibre', n.fibre, AppColors.fibre),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _macro(TextTheme t, String l, double v, Color c) => Column(children: [
        Text('${v.toStringAsFixed(1)} g',
            style: t.titleSmall?.copyWith(color: c, fontWeight: FontWeight.w700)),
        Text(l, style: t.bodySmall),
      ]);
}

String _fmt(double q) => q == q.roundToDouble() ? q.toInt().toString() : q.toString();
