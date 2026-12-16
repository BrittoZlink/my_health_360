import 'package:flutter_test/flutter_test.dart';
import 'package:my_health_360/features/nutrition/data/indian_foods.dart';
import 'package:my_health_360/features/nutrition/health_score.dart';

FoodItem food(String id) => kIndianFoods.firstWhere((f) => f.id == id);

ScoreItem item(String id, [double qty = 1]) => ScoreItem.fromFood(food(id), qty);

void main() {
  group('food rating', () {
    test('whole foods, dals and salads are healthy', () {
      for (final id in ['roti', 'dal_tadka', 'salad', 'sprouts', 'rajma', 'sambar', 'guava']) {
        expect(rateFood(food(id)).rating, FoodRating.healthy, reason: id);
      }
    });

    test('fried, sugary and refined foods are limited', () {
      for (final id in ['samosa', 'soft_drink', 'jalebi', 'gulab_jamun', 'french_fries', 'chicken_65']) {
        expect(rateFood(food(id)).rating, FoodRating.limit, reason: id);
      }
    });

    test('plain white rice and tea are okay', () {
      expect(rateFood(food('rice')).rating, FoodRating.okay);
      expect(rateFood(food('chai')).rating, FoodRating.okay);
    });

    test('a reason is always given', () {
      for (final f in kIndianFoods) {
        expect(rateFood(f).reason, isNotEmpty, reason: f.id);
      }
    });
  });

  group('name hints', () {
    test('fried and sugary weights', () {
      expect(friedWeight('Samosa'), 1);
      expect(friedWeight('Chicken fry (South Indian, dry)'), 1);
      expect(friedWeight('Plain paratha'), 0.5);
      expect(friedWeight('Steamed rice'), 0);
      expect(sugaryWeight('Gulab jamun'), 1);
      expect(sugaryWeight('Chai (no sugar)'), 0);
      expect(sugaryWeight('Chai (milk + sugar)'), 0.5);
      expect(sugaryWeight('Roti / Chapati'), 0);
    });
  });

  group('meal score', () {
    test('empty meal has no score', () {
      expect(scoreMeal(const []), isNull);
      expect(scoreDay(const []), isNull);
    });

    test('a balanced thali beats a fried, sugary snack', () {
      final thali = scoreMeal([item('roti', 2), item('dal_tadka'), item('mix_veg'), item('salad')])!;
      final snack = scoreMeal([item('samosa', 2), item('soft_drink')])!;
      expect(thali.score, greaterThanOrEqualTo(8));
      expect(thali.label, 'Excellent');
      expect(snack.score, lessThan(3));
      expect(snack.label, 'Poor');
      expect(thali.score, greaterThan(snack.score));
    });

    test('score is between 0 and 10 and the reason names the drivers', () {
      final r = scoreMeal([item('samosa', 3), item('jalebi', 2), item('soft_drink')])!;
      expect(r.score, inInclusiveRange(0, 10));
      expect(r.why, isNotEmpty);
      final good = scoreMeal([item('dal_tadka'), item('salad')])!;
      expect(good.why, contains('fibre'));
    });

    test('score is rounded to one decimal', () {
      final r = scoreMeal([item('idli', 3), item('sambar'), item('coconut_chutney')])!;
      expect((r.score * 10).roundToDouble(), closeTo(r.score * 10, 1e-9));
    });

    test('day score rewards staying near the calorie goal', () {
      final items = [item('roti', 2), item('dal_tadka'), item('mix_veg'), item('salad')];
      final kcal = items.fold<double>(0, (s, i) => s + i.kcal);
      final near = scoreDay(items, kcalGoal: kcal)!;
      final over = scoreDay(items, kcalGoal: kcal / 2)!;
      expect(near.score, greaterThan(over.score));
      expect(over.why, contains('over'));
    });
  });
}
