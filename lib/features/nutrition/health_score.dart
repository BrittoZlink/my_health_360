// Rule-based food rating and meal / day health score. Pure Dart (no Flutter),
// so it is easy to test. This is wellness guidance based on simple nutrition
// rules (fibre, protein, fried and sugary foods, calorie density, variety),
// not medical advice.

import 'data/indian_foods.dart';
import 'serving.dart';

enum FoodRating { healthy, okay, limit }

extension FoodRatingLabel on FoodRating {
  String get label => switch (this) {
        FoodRating.healthy => 'Healthy',
        FoodRating.okay => 'Okay',
        FoodRating.limit => 'Limit',
      };
}

/// Totals of one food in a meal (already multiplied by the quantity).
class ScoreItem {
  const ScoreItem({
    required this.name,
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.fibre,
    this.grams,
  });

  final String name;
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;
  final double fibre;

  /// Total weight (g or ml) when the serving text tells it.
  final double? grams;

  factory ScoreItem.fromFood(FoodItem f, [double qty = 1]) {
    final g = parseServing(f.serving).grams;
    return ScoreItem(
      name: f.name,
      kcal: f.kcal * qty,
      protein: f.protein * qty,
      carbs: f.carbs * qty,
      fat: f.fat * qty,
      fibre: f.fibre * qty,
      grams: g == null ? null : g * qty,
    );
  }
}

class ScoreResult {
  const ScoreResult(this.score, this.why);

  /// 0 (poor) to 10 (excellent), one decimal.
  final double score;

  /// One short line explaining the main reasons.
  final String why;

  String get label => scoreLabel(score);
}

String scoreLabel(double s) {
  if (s >= 8) return 'Excellent';
  if (s >= 6.5) return 'Good';
  if (s >= 4) return 'Fair';
  return 'Poor';
}

class FoodRatingResult {
  const FoodRatingResult(this.rating, this.reason);
  final FoodRating rating;
  final String reason;
}

// ---- name based hints -------------------------------------------------------

const _deepFried = [
  'pakora',
  'pakoda',
  'bajji',
  'bhajiya',
  'vada',
  'samosa',
  'puri',
  'bhatura',
  'bhature',
  'murukku',
  'chakli',
  'mixture',
  'chips',
  'pazham pori',
  'chicken 65',
  'chicken fry',
  'fish fry',
  'mutton fry',
  'prawn fry',
  'jalebi',
  'gulab jamun',
  'unniyappam',
  'bonda',
  'kachori',
  'cutlet',
  'fritter',
  'tikki',
  'french fries',
  'namkeen',
  'sev',
];
// Shallow / pan fried or oily: counts half.
const _panFried = ['fry', 'fried', 'parotta', 'paratha', 'kothu', 'thepla', 'burger'];
const _sweet = [
  'jalebi',
  'gulab jamun',
  'rasgulla',
  'rasmalai',
  'halwa',
  'laddu',
  'ladoo',
  'kheer',
  'payasam',
  'sweet',
  'ice cream',
  'mysore pak',
  'barfi',
  'peda',
  'soft drink',
  'cola',
  'fruit juice',
  'sandesh',
  'rasagulla',
  'cake',
  'pastry',
  'chocolate',
  'biscuit',
  'cookie',
  'sherbet',
  'shrikhand',
  'gajar',
  'jaggery',
  'sugarcane',
];

/// How fried (0..1) an item name suggests.
double friedWeight(String name) {
  final n = name.toLowerCase();
  if (n.contains('fried rice')) return 0.4;
  if (n.contains('pani puri') || n.contains('bhel') || n.contains('pizza')) return 0.4;
  // 'sev' as a whole word only (not sevai / seviyan).
  for (final k in _deepFried) {
    if (k == 'sev') {
      if (RegExp(r'\bsev\b').hasMatch(n) && !n.contains('sev puri')) return 1;
    } else if (n.contains(k)) {
      return 1;
    }
  }
  for (final k in _panFried) {
    if (n.contains(k)) return 0.5;
  }
  return 0;
}

/// How sugary (0..1) an item name suggests.
double sugaryWeight(String name) {
  final n = name.toLowerCase();
  if (n == 'sugar') return 1;
  if (n.contains('no sugar') || n.contains('sugarless') || n.contains('unsweetened')) return 0;
  if (n.contains('milk + sugar') || n.contains('& sugar') || n.contains('with sugar')) {
    return 0.5;
  }
  for (final k in _sweet) {
    if (n.contains(k)) return 1;
  }
  return 0;
}

// ---- scoring ------------------------------------------------------------------

class _Reason {
  const _Reason(this.weight, this.text);
  final double weight; // absolute impact, used to pick the main reasons
  final String text;
}

ScoreResult? _assess(List<ScoreItem> items,
    {int minVariety = 3, double varietyBonus = 0.5, double? heavyKcal}) {
  if (items.isEmpty) return null;
  var kcal = 0.0, protein = 0.0, fat = 0.0, fibre = 0.0;
  var friedKcal = 0.0, sugaryKcal = 0.0;
  var grams = 0.0, gramKcal = 0.0;
  for (final i in items) {
    kcal += i.kcal;
    protein += i.protein;
    fat += i.fat;
    fibre += i.fibre;
    friedKcal += i.kcal * friedWeight(i.name);
    sugaryKcal += i.kcal * sugaryWeight(i.name);
    if (i.grams != null && i.grams! > 0) {
      grams += i.grams!;
      gramKcal += i.kcal;
    }
  }
  if (kcal <= 0) return const ScoreResult(6, 'Almost no calories');

  var score = 5.0;
  final reasons = <_Reason>[];
  void add(double delta, String text) {
    score += delta;
    if (delta != 0) reasons.add(_Reason(delta.abs(), text));
  }

  final substantial = kcal >= 150;

  // Fibre per 100 kcal.
  final fibreDensity = fibre / kcal * 100;
  if (fibreDensity >= 1.5) {
    add(2, 'High in fibre');
  } else if (fibreDensity >= 0.8) {
    add(1, 'Some fibre');
  } else if (substantial && fibreDensity < 0.3) {
    add(-1, 'Low in fibre');
  }

  // Protein share of calories.
  final proteinShare = protein * 4 / kcal;
  if (proteinShare >= 0.2) {
    add(2, 'Good protein');
  } else if (proteinShare >= 0.12) {
    add(1, 'Fair protein');
  } else if (substantial && proteinShare < 0.08) {
    add(-1, 'Low in protein');
  }

  // Fried foods.
  final friedShare = friedKcal / kcal;
  if (friedShare > 0.5) {
    add(-2, 'Mostly fried');
  } else if (friedShare > 0.25) {
    add(-1, 'Some fried food');
  }

  // Sugary foods.
  final sugaryShare = sugaryKcal / kcal;
  final sugarPenalty = kcal < 100 ? 1.0 : 2.0;
  if (sugaryShare > 0.4) {
    add(-sugarPenalty, 'Sugary');
  } else if (sugaryShare > 0.2) {
    add(-1, 'Some added sugar');
  }

  // Fat share.
  if (substantial && fat * 9 / kcal > 0.45) add(-1, 'High in fat');

  // Calorie density (kcal per 100 g), only when most calories have a weight.
  if (grams > 0 && gramKcal / kcal >= 0.6) {
    final density = gramKcal / grams * 100;
    if (density < 150) {
      // Watery sugary drinks are not "light and filling".
      if (sugaryShare <= 0.2) add(1, 'Light and filling');
    } else if (density > 350) {
      add(-1, 'Calorie dense');
    }
  }

  // A very large single serving (food rating only).
  if (heavyKcal != null && kcal >= heavyKcal) add(-1, 'Large portion');

  // Variety.
  if (items.length >= minVariety) add(varietyBonus, 'Good variety');

  score = score.clamp(0, 10).toDouble();
  reasons.sort((a, b) => b.weight.compareTo(a.weight));
  final why = reasons.take(2).map((r) => r.text).join(', ');
  return ScoreResult(
      (score * 10).round() / 10, why.isEmpty ? 'A balanced choice' : why);
}

/// Score of one meal. Null when the meal is empty.
ScoreResult? scoreMeal(List<ScoreItem> items) => _assess(items);

/// Score of a whole day. [kcalGoal] (optional) rewards staying near the goal and
/// penalises going far over it.
ScoreResult? scoreDay(List<ScoreItem> items, {double? kcalGoal}) {
  final base = _assess(items, minVariety: 6, varietyBonus: 0.5);
  if (base == null) return null;
  var score = base.score;
  var why = base.why;
  if (kcalGoal != null && kcalGoal > 0) {
    final kcal = items.fold<double>(0, (s, i) => s + i.kcal);
    final ratio = kcal / kcalGoal;
    if (ratio > 1.3) {
      score -= 1;
      why = '$why, well over your calorie goal';
    } else if (ratio >= 0.85 && ratio <= 1.1) {
      score += 0.5;
      why = '$why, on your calorie goal';
    }
  }
  return ScoreResult((score.clamp(0, 10) * 10).round() / 10, why);
}

/// Healthy / okay / limit rating of one serving of a food.
FoodRatingResult rateFood(FoodItem f) {
  final r = _assess([ScoreItem.fromFood(f)], minVariety: 99, heavyKcal: 330)!;
  final rating = r.score >= 6.5
      ? FoodRating.healthy
      : r.score >= 4
          ? FoodRating.okay
          : FoodRating.limit;
  return FoodRatingResult(rating, r.why);
}
