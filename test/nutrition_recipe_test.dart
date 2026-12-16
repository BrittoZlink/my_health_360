import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_health_360/core/storage/storage.dart';
import 'package:my_health_360/features/nutrition/data/indian_foods.dart';
import 'package:my_health_360/features/nutrition/journal_state.dart';
import 'package:my_health_360/features/nutrition/nutrition_state.dart';
import 'package:my_health_360/features/nutrition/recipes_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

FoodItem food(String id) => kIndianFoods.firstWhere((f) => f.id == id);

Future<ProviderContainer> container() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(overrides: [sharedPrefsProvider.overrideWithValue(prefs)]);
  addTearDown(c.dispose);
  return c;
}

void main() {
  group('recipe maths', () {
    test('per serving = ingredient totals / servings', () {
      final ings = [
        RecipeIngredient.fromFood(food('rice'), 4), // 4 x 195 kcal
        RecipeIngredient.fromFood(food('ghee'), 2), // 2 x 45 kcal
      ];
      final n = recipePerServing(ings, 4);
      expect(n.kcal, closeTo((195 * 4 + 45 * 2) / 4, 1e-9));
      expect(n.protein, closeTo(4 * 4 / 4, 1e-9));
      expect(n.carbs, closeTo(43 * 4 / 4, 1e-9));
      expect(n.fat, closeTo((0.4 * 4 + 5 * 2) / 4, 1e-9));
      expect(n.fibre, closeTo(0.6 * 4 / 4, 1e-9));
    });

    test('servings below 1 count as 1 and an empty recipe is zero', () {
      expect(recipePerServing(const [], 3).kcal, 0);
      final ings = [RecipeIngredient.fromFood(food('roti'), 2)];
      expect(recipePerServing(ings, 0).kcal, closeTo(208, 1e-9));
    });

    test('a recipe becomes a food with category Recipe', () {
      final r = Recipe(
        id: 'x',
        name: 'Test thali',
        servings: 2,
        ingredients: [RecipeIngredient.fromFood(food('roti'), 4)],
      );
      final f = r.toFoodItem();
      expect(f.id, 'recipe_x');
      expect(f.category, 'Recipe');
      expect(f.kcal, closeTo(208, 1e-9));
      expect(f.fibre, closeTo(2.7 * 4 / 2, 1e-9));
    });

    test('quantity can be changed without touching the food numbers', () {
      final i = RecipeIngredient.fromFood(food('dosa'), 1).withQty(3);
      expect(i.qty, 3);
      expect(i.kcal, 135);
    });

    test('json round trip', () {
      final r = Recipe(
        id: 'u1',
        name: 'My dal rice',
        servings: 2,
        ingredients: [
          RecipeIngredient.fromFood(food('rice'), 2),
          RecipeIngredient.fromFood(food('dal_tadka'), 2),
        ],
      );
      final back = Recipe.fromJson(r.toJson());
      expect(back.name, r.name);
      expect(back.servings, 2);
      expect(back.perServing.kcal, closeTo(r.perServing.kcal, 1e-9));
    });
  });

  group('built-in recipes', () {
    test('there are 12 and every ingredient resolves with real numbers', () {
      expect(kBuiltInRecipes.length, 12);
      for (final r in kBuiltInRecipes) {
        expect(r.builtIn, isTrue);
        expect(r.ingredients, isNotEmpty, reason: r.name);
        expect(r.perServing.kcal, greaterThan(50), reason: r.name);
      }
      final ids = kBuiltInRecipes.map((r) => r.id).toSet();
      expect(ids.length, 12);
    });
  });

  group('providers', () {
    test('saved recipes appear in the food list and survive a restart', () async {
      final c = await container();
      await c.read(recipesProvider.notifier).save(Recipe(
            id: 'u9',
            name: 'Zzz special',
            servings: 1,
            ingredients: [RecipeIngredient.fromFood(food('idli'), 3)],
          ));
      final foods = c.read(allFoodsProvider);
      final mine = foods.where((f) => f.name == 'Zzz special').toList();
      expect(mine.length, 1);
      expect(mine.first.category, 'Recipe');
      expect(foods.where((f) => f.category == 'Recipe').length, 13);

      final prefs = c.read(sharedPrefsProvider);
      final c2 = ProviderContainer(overrides: [sharedPrefsProvider.overrideWithValue(prefs)]);
      addTearDown(c2.dispose);
      expect(c2.read(recipesProvider).map((r) => r.name), ['Zzz special']);
    });

    test('meal journal saves, replaces and clears', () async {
      final c = await container();
      final day = DateTime(2026, 12, 16);
      final n = c.read(mealJournalProvider.notifier);
      await n.save(day, MealType.lunch, note: ' Felt full ', mood: 4);
      var e = c.read(journalForMealProvider(journalKey('2026-12-16', MealType.lunch)));
      expect(e?.note, 'Felt full');
      expect(e?.mood, 4);
      await n.save(day, MealType.lunch, note: 'Too spicy', mood: 2);
      expect(c.read(mealJournalProvider).length, 1);
      await n.save(day, MealType.lunch, note: '', mood: 0);
      e = c.read(journalForMealProvider(journalKey('2026-12-16', MealType.lunch)));
      expect(e, isNull);
      expect(c.read(mealJournalProvider), isEmpty);
    });
  });
}
