import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/storage.dart';
import 'data/indian_foods.dart';
import 'recipes_state.dart';

enum MealType {
  breakfast('Breakfast'),
  lunch('Lunch'),
  snack('Snacks'),
  dinner('Dinner');

  const MealType(this.label);
  final String label;
}

class FoodEntry {
  const FoodEntry({
    required this.id,
    required this.date,
    required this.meal,
    required this.foodId,
    required this.name,
    required this.serving,
    required this.qty,
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.fibre = 0,
  });

  final String id;
  final String date; // yyyy-MM-dd
  final MealType meal;
  final String foodId;
  final String name;
  final String serving;
  final double qty; // number of servings
  // Per-serving values (snapshot, so editing a custom food never changes history)
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;
  final double fibre; // g per serving; 0 when unknown

  double get totalKcal => kcal * qty;
  double get totalProtein => protein * qty;
  double get totalCarbs => carbs * qty;
  double get totalFat => fat * qty;
  double get totalFibre => fibre * qty;

  factory FoodEntry.fromFood({
    required FoodItem food,
    required DateTime date,
    required MealType meal,
    required double qty,
  }) =>
      FoodEntry(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        date: dayKey(date),
        meal: meal,
        foodId: food.id,
        name: food.name,
        serving: food.serving,
        qty: qty,
        kcal: food.kcal,
        protein: food.protein,
        carbs: food.carbs,
        fat: food.fat,
        fibre: food.fibre,
      );

  FoodEntry copyForDate(DateTime d) => FoodEntry(
        id: '${DateTime.now().microsecondsSinceEpoch}${foodId.hashCode}',
        date: dayKey(d),
        meal: meal,
        foodId: foodId,
        name: name,
        serving: serving,
        qty: qty,
        kcal: kcal,
        protein: protein,
        carbs: carbs,
        fat: fat,
        fibre: fibre,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'meal': meal.name,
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

  factory FoodEntry.fromJson(Map<String, dynamic> j) => FoodEntry(
        id: j['id'] as String,
        date: j['date'] as String,
        meal: MealType.values.byName(j['meal'] as String),
        foodId: j['foodId'] as String,
        name: j['name'] as String,
        serving: j['serving'] as String? ?? '',
        qty: (j['qty'] as num).toDouble(),
        kcal: (j['kcal'] as num).toDouble(),
        protein: (j['protein'] as num).toDouble(),
        carbs: (j['carbs'] as num).toDouble(),
        fat: (j['fat'] as num).toDouble(),
        // Entries saved before fibre tracking: fill in from the built-in food list.
        fibre: (j['fibre'] as num?)?.toDouble() ??
            builtInFibre(j['foodId'] as String) ??
            0,
      );
}

class DayTotals {
  const DayTotals(this.kcal, this.protein, this.carbs, this.fat, [this.fibre = 0]);
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;
  final double fibre;
}

class FoodLogNotifier extends Notifier<List<FoodEntry>> {
  late final JsonListStore _store;

  @override
  List<FoodEntry> build() {
    _store = JsonListStore(ref.read(sharedPrefsProvider), 'food_log_v1');
    return _store.read().map(FoodEntry.fromJson).toList();
  }

  Future<void> _persist() => _store.write(state.map((e) => e.toJson()).toList());

  Future<void> add(FoodEntry e) async {
    state = [...state, e];
    await _persist();
  }

  Future<void> remove(String id) async {
    state = state.where((e) => e.id != id).toList();
    await _persist();
  }

  Future<void> updateQty(String id, double qty) async {
    state = [
      for (final e in state)
        if (e.id == id)
          FoodEntry(
            id: e.id,
            date: e.date,
            meal: e.meal,
            foodId: e.foodId,
            name: e.name,
            serving: e.serving,
            qty: qty,
            kcal: e.kcal,
            protein: e.protein,
            carbs: e.carbs,
            fat: e.fat,
            fibre: e.fibre,
          )
        else
          e
    ];
    await _persist();
  }

  /// Copies every entry of [meal] from [from] to [to]. Returns how many were copied.
  Future<int> copyMeal(MealType meal, DateTime from, DateTime to) async {
    final src = state.where((e) => e.date == dayKey(from) && e.meal == meal).toList();
    if (src.isEmpty) return 0;
    state = [...state, ...src.map((e) => e.copyForDate(to))];
    await _persist();
    return src.length;
  }
}

final foodLogProvider =
    NotifierProvider<FoodLogNotifier, List<FoodEntry>>(FoodLogNotifier.new);

final entriesForDayProvider = Provider.family<List<FoodEntry>, String>(
  (ref, day) => ref.watch(foodLogProvider).where((e) => e.date == day).toList(),
);

final dayTotalsProvider = Provider.family<DayTotals, String>((ref, day) {
  final list = ref.watch(entriesForDayProvider(day));
  var k = 0.0, p = 0.0, c = 0.0, f = 0.0, fi = 0.0;
  for (final e in list) {
    k += e.totalKcal;
    p += e.totalProtein;
    c += e.totalCarbs;
    f += e.totalFat;
    fi += e.totalFibre;
  }
  return DayTotals(k, p, c, f, fi);
});

// ---- Custom foods + favourites ------------------------------------------

class CustomFoodsNotifier extends Notifier<List<FoodItem>> {
  late final JsonListStore _store;

  @override
  List<FoodItem> build() {
    _store = JsonListStore(ref.read(sharedPrefsProvider), 'custom_foods_v1');
    return _store.read().map(FoodItem.fromJson).toList();
  }

  Future<FoodItem> add({
    required String name,
    required String serving,
    required double kcal,
    required double protein,
    required double carbs,
    required double fat,
    double fibre = 0,
  }) async {
    final item = FoodItem('custom_${DateTime.now().microsecondsSinceEpoch}', name, 'Custom',
        serving, kcal, protein, carbs, fat, fibre);
    state = [...state, item];
    await _store.write(state.map((e) => e.toJson()).toList());
    return item;
  }

  Future<void> remove(String id) async {
    state = state.where((e) => e.id != id).toList();
    await _store.write(state.map((e) => e.toJson()).toList());
  }
}

final customFoodsProvider =
    NotifierProvider<CustomFoodsNotifier, List<FoodItem>>(CustomFoodsNotifier.new);

class FavoritesNotifier extends Notifier<Set<String>> {
  static const _key = 'favorite_foods_v1';

  @override
  Set<String> build() =>
      (ref.read(sharedPrefsProvider).getStringList(_key) ?? const []).toSet();

  Future<void> toggle(String id) async {
    final next = {...state};
    if (!next.remove(id)) next.add(id);
    state = next;
    await ref.read(sharedPrefsProvider).setStringList(_key, next.toList());
  }
}

final favoritesProvider =
    NotifierProvider<FavoritesNotifier, Set<String>>(FavoritesNotifier.new);

/// All foods the user can pick from: custom foods, recipes and the built-in list.
final allFoodsProvider = Provider<List<FoodItem>>(
  (ref) => [
    ...ref.watch(customFoodsProvider),
    ...ref.watch(recipeFoodsProvider),
    ...kIndianFoods,
  ],
);

/// Most recently logged distinct foods (newest first), resolved to food items.
final recentFoodsProvider = Provider<List<FoodItem>>((ref) {
  final log = ref.watch(foodLogProvider);
  final foods = {for (final f in ref.watch(allFoodsProvider)) f.id: f};
  final seen = <String>{};
  final out = <FoodItem>[];
  for (final e in log.reversed) {
    final f = foods[e.foodId];
    if (f != null && seen.add(f.id)) out.add(f);
    if (out.length >= 20) break;
  }
  return out;
});

// ---- Water ---------------------------------------------------------------

class WaterNotifier extends Notifier<Map<String, int>> {
  static const _key = 'water_v1';

  @override
  Map<String, int> build() {
    final raw = ref.read(sharedPrefsProvider).getString(_key);
    if (raw == null) return {};
    try {
      return (jsonDecode(raw) as Map<String, dynamic>)
          .map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return {};
    }
  }

  Future<void> add(DateTime day, int ml) async {
    final k = dayKey(day);
    final next = {...state};
    final v = (next[k] ?? 0) + ml;
    next[k] = v < 0 ? 0 : v;
    state = next;
    await ref.read(sharedPrefsProvider).setString(_key, jsonEncode(next));
  }
}

final waterProvider =
    NotifierProvider<WaterNotifier, Map<String, int>>(WaterNotifier.new);

final waterTodayProvider = Provider<int>(
  (ref) => ref.watch(waterProvider)[dayKey(DateTime.now())] ?? 0,
);
