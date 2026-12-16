import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/storage.dart';
import 'data/indian_foods.dart';

/// One ingredient of a recipe. Nutrition is a snapshot per serving of the food,
/// so a recipe keeps its numbers even if a custom food is later deleted.
class RecipeIngredient {
  const RecipeIngredient({
    required this.foodId,
    required this.name,
    required this.serving,
    required this.qty,
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.fibre,
  });

  final String foodId;
  final String name;
  final String serving;

  /// Number of servings of the food used in the whole recipe.
  final double qty;
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;
  final double fibre;

  factory RecipeIngredient.fromFood(FoodItem f, double qty) => RecipeIngredient(
        foodId: f.id,
        name: f.name,
        serving: f.serving,
        qty: qty,
        kcal: f.kcal,
        protein: f.protein,
        carbs: f.carbs,
        fat: f.fat,
        fibre: f.fibre,
      );

  RecipeIngredient withQty(double q) => RecipeIngredient(
        foodId: foodId,
        name: name,
        serving: serving,
        qty: q,
        kcal: kcal,
        protein: protein,
        carbs: carbs,
        fat: fat,
        fibre: fibre,
      );

  Map<String, dynamic> toJson() => {
        'foodId': foodId,
        'name': name,
        'serving': serving,
        'qty': qty,
        'kcal': kcal,
        'protein': protein,
        'carbs': carbs,
        'fat': fat,
        'fibre': fibre,
      };

  factory RecipeIngredient.fromJson(Map<String, dynamic> j) => RecipeIngredient(
        foodId: j['foodId'] as String,
        name: j['name'] as String,
        serving: j['serving'] as String? ?? '',
        qty: (j['qty'] as num).toDouble(),
        kcal: (j['kcal'] as num).toDouble(),
        protein: (j['protein'] as num? ?? 0).toDouble(),
        carbs: (j['carbs'] as num? ?? 0).toDouble(),
        fat: (j['fat'] as num? ?? 0).toDouble(),
        fibre: (j['fibre'] as num? ?? 0).toDouble(),
      );
}

class RecipeNutrition {
  const RecipeNutrition(this.kcal, this.protein, this.carbs, this.fat, this.fibre);
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;
  final double fibre;
}

class Recipe {
  const Recipe({
    required this.id,
    required this.name,
    required this.servings,
    required this.ingredients,
    this.builtIn = false,
  });

  final String id;
  final String name;

  /// How many servings the whole recipe makes (the nutrition is divided by it).
  final double servings;
  final List<RecipeIngredient> ingredients;
  final bool builtIn;

  /// Nutrition of ONE serving of the recipe.
  RecipeNutrition get perServing => recipePerServing(ingredients, servings);

  /// The recipe as a food, so it can be searched and logged like any food.
  FoodItem toFoodItem() {
    final n = perServing;
    return FoodItem('recipe_$id', name, 'Recipe', '1 serving', n.kcal, n.protein, n.carbs,
        n.fat, n.fibre);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'servings': servings,
        'ingredients': ingredients.map((e) => e.toJson()).toList(),
      };

  factory Recipe.fromJson(Map<String, dynamic> j) => Recipe(
        id: j['id'] as String,
        name: j['name'] as String,
        servings: (j['servings'] as num).toDouble(),
        ingredients: (j['ingredients'] as List<dynamic>)
            .map((e) => RecipeIngredient.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

/// Sum of the ingredients divided by [servings] (at least 1).
RecipeNutrition recipePerServing(List<RecipeIngredient> items, double servings) {
  final s = servings < 1 ? 1.0 : servings;
  var k = 0.0, p = 0.0, c = 0.0, f = 0.0, fi = 0.0;
  for (final i in items) {
    k += i.kcal * i.qty;
    p += i.protein * i.qty;
    c += i.carbs * i.qty;
    f += i.fat * i.qty;
    fi += i.fibre * i.qty;
  }
  return RecipeNutrition(k / s, p / s, c / s, f / s, fi / s);
}

// ---- built-in sample recipes (built from the food list) -----------------------

const _builtInSpecs = <(String, String, double, List<(String, double)>)>[
  ('khichdi_curd', 'Dal khichdi with curd and papad', 1,
      [('khichdi', 1), ('curd', 1), ('papad', 1), ('pickle', 1)]),
  ('roti_dal_sabzi', 'Roti, dal and sabzi plate', 1,
      [('roti', 2), ('dal_tadka', 1), ('mix_veg', 1), ('salad', 1)]),
  ('idli_sambar', 'Idli with sambar and chutney', 1,
      [('idli', 3), ('sambar', 1), ('coconut_chutney', 1)]),
  ('dosa_plate', 'Dosa with sambar and chutney', 1,
      [('dosa', 2), ('sambar', 1), ('coconut_chutney', 1)]),
  ('rajma_chawal', 'Rajma chawal with raita', 1, [('rajma', 1), ('rice', 1), ('raita', 1)]),
  ('veg_pulao_pot', 'Veg pulao (pot for 4)', 4, [('rice', 4), ('mix_veg', 3), ('ghee', 3)]),
  ('paneer_roti', 'Paneer bhurji with roti', 1,
      [('paneer_bhurji', 1), ('roti', 2), ('salad', 1)]),
  ('poha_chai', 'Poha with peanuts and chai', 1, [('poha', 1), ('peanuts', 0.5), ('chai', 1)]),
  ('oats_fruit', 'Oats with banana and almonds', 1,
      [('oats', 1), ('banana', 1), ('almonds', 1)]),
  ('curd_rice_meal', 'Curd rice with pickle and papad', 1,
      [('curd_rice', 1), ('pickle', 1), ('papad', 1)]),
  ('chicken_meal', 'Chicken curry meal', 1,
      [('chicken_curry', 1), ('rice', 1), ('salad', 1)]),
  ('kerala_fish_meal', 'Kerala fish curry meal', 1,
      [('kerala_fish_curry', 1), ('matta_rice', 1), ('thoran', 1)]),
];

final List<Recipe> kBuiltInRecipes = () {
  final byId = {for (final f in kIndianFoods) f.id: f};
  return [
    for (final (id, name, servings, parts) in _builtInSpecs)
      Recipe(
        id: 'builtin_$id',
        name: name,
        servings: servings,
        builtIn: true,
        ingredients: [
          for (final (foodId, qty) in parts) RecipeIngredient.fromFood(byId[foodId]!, qty),
        ],
      ),
  ];
}();

// ---- storage ------------------------------------------------------------------

class RecipesNotifier extends Notifier<List<Recipe>> {
  late final JsonListStore _store;

  @override
  List<Recipe> build() {
    _store = JsonListStore(ref.read(sharedPrefsProvider), 'recipes_v1');
    final out = <Recipe>[];
    for (final j in _store.read()) {
      try {
        out.add(Recipe.fromJson(j));
      } catch (_) {}
    }
    return out;
  }

  Future<void> _persist() => _store.write(state.map((e) => e.toJson()).toList());

  /// Adds a new recipe, or replaces the one with the same id.
  Future<void> save(Recipe r) async {
    final exists = state.any((e) => e.id == r.id);
    state = exists ? [for (final e in state) e.id == r.id ? r : e] : [...state, r];
    await _persist();
  }

  Future<void> remove(String id) async {
    state = state.where((e) => e.id != id).toList();
    await _persist();
  }
}

final recipesProvider = NotifierProvider<RecipesNotifier, List<Recipe>>(RecipesNotifier.new);

/// The user's recipes first, then the built-in samples.
final allRecipesProvider =
    Provider<List<Recipe>>((ref) => [...ref.watch(recipesProvider), ...kBuiltInRecipes]);

/// Recipes as foods (category 'Recipe') for the food search.
final recipeFoodsProvider = Provider<List<FoodItem>>(
  (ref) => ref.watch(allRecipesProvider).map((r) => r.toFoodItem()).toList(),
);
