import 'package:flutter_test/flutter_test.dart';
import 'package:my_health_360/core/health/health_calc.dart';
import 'package:my_health_360/features/nutrition/data/indian_foods.dart';
import 'package:my_health_360/features/tools/compass_screen.dart';

void main() {
  group('HealthCalc', () {
    test('BMI and Asia-Pacific category', () {
      final b = HealthCalc.bmi(70, 170);
      expect(b, closeTo(24.22, 0.01));
      expect(HealthCalc.bmiCategory(b), 'Overweight');
      expect(HealthCalc.bmiCategory(22.9), 'Normal');
      expect(HealthCalc.bmiCategory(17), 'Underweight');
      expect(HealthCalc.bmiCategory(26), 'Obese (Class I)');
    });

    test('BMR uses Mifflin-St Jeor', () {
      final male = HealthCalc.bmr(weightKg: 70, heightCm: 170, age: 30, gender: Gender.male);
      expect(male, closeTo(1617.5, 0.1)); // 700 + 1062.5 - 150 + 5
      final female = HealthCalc.bmr(weightKg: 60, heightCm: 160, age: 25, gender: Gender.female);
      expect(female, closeTo(1314, 0.1)); // 600 + 1000 - 125 - 161
    });

    test('calorie target follows goal and never drops below the floor', () {
      final t = HealthCalc.compute(
        weightKg: 70,
        heightCm: 170,
        age: 30,
        gender: Gender.male,
        activity: ActivityLevel.light,
        goal: Goal.lose,
      );
      expect(t.calories, lessThan(t.tdee.round()));
      expect(t.calories, greaterThanOrEqualTo(1500));

      final tiny = HealthCalc.compute(
        weightKg: 40,
        heightCm: 150,
        age: 60,
        gender: Gender.female,
        activity: ActivityLevel.sedentary,
        goal: Goal.lose,
      );
      expect(tiny.calories, greaterThanOrEqualTo(1200));
    });

    test('macros add up to roughly the calorie target', () {
      final m = HealthCalc.macros(calories: 2000, weightKg: 70, goal: Goal.maintain);
      final total = m.proteinG * 4 + m.carbsG * 4 + m.fatG * 9;
      expect((total - 2000).abs(), lessThan(20));
      expect(m.proteinG, 84);
    });

    test('water target and workout calories', () {
      expect(HealthCalc.waterTargetMl(70), 2450);
      expect(HealthCalc.workoutCalories(met: 8, weightKg: 70, minutes: 30), 280);
      expect(HealthCalc.stepsToKm(10000, 170), closeTo(7.06, 0.05));
    });
  });

  group('Fibre', () {
    test('target is 14 g per 1000 kcal, kept between 25 and 40 g', () {
      expect(HealthCalc.fibreTargetG(1200), 25);
      expect(HealthCalc.fibreTargetG(2000), 28);
      expect(HealthCalc.fibreTargetG(3500), 40);
    });
    test('built-in lookup for back-filling old diary entries', () {
      expect(builtInFibre('rajma'), 7.5);
      expect(builtInFibre('custom_123'), isNull);
    });
  });

  group('Compass', () {
    test('8 directions with correct boundaries', () {
      expect(compassDirection(0), 'N');
      expect(compassDirection(22), 'N');
      expect(compassDirection(23), 'NE');
      expect(compassDirection(90), 'E');
      expect(compassDirection(135), 'SE');
      expect(compassDirection(180), 'S');
      expect(compassDirection(225), 'SW');
      expect(compassDirection(270), 'W');
      expect(compassDirection(315), 'NW');
      expect(compassDirection(359), 'N');
      expect(compassDirection(-45), 'NW');
    });

    test('smoothing takes the short way round 0/360 and ignores jitter', () {
      expect(smoothHeading(359, 1, alpha: 1), closeTo(1, 1e-9));
      expect(smoothHeading(1, 359, alpha: 1), closeTo(359, 1e-9));
      expect(smoothHeading(90, 90.2), 90); // below the dead band
      final step = smoothHeading(350, 10); // 20 deg away, alpha 0.2 -> +4
      expect(step, closeTo(354, 1e-9));
    });
  });

  group('Food database', () {
    test('ids are unique and values are sane', () {
      final ids = kIndianFoods.map((f) => f.id).toList();
      expect(ids.toSet().length, ids.length);
      for (final f in kIndianFoods) {
        expect(f.kcal, greaterThanOrEqualTo(0), reason: f.name);
        expect(kFoodCategories, contains(f.category), reason: f.name);
        expect(f.fibre, greaterThanOrEqualTo(0), reason: f.name);
        expect(f.fibre, lessThanOrEqualTo(f.carbs), reason: '${f.name} fibre is part of carbs');
        // Energy from macros should be in the same ballpark as the listed kcal.
        final macroKcal = f.protein * 4 + f.carbs * 4 + f.fat * 9;
        if (f.kcal >= 50) {
          expect((macroKcal - f.kcal).abs() / f.kcal, lessThan(0.35), reason: f.name);
        }
      }
    });
  });
}
