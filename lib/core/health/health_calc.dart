// Pure health maths used across modules. No Flutter imports so it is easy to test.

enum Gender { male, female, other }

enum Goal { lose, maintain, gain }

enum DietType { veg, nonVeg, egg, vegan }

enum ActivityLevel {
  sedentary(1.2, 'Sedentary', 'Desk job, little or no exercise'),
  light(1.375, 'Lightly active', 'Light exercise 1-3 days a week'),
  moderate(1.55, 'Moderately active', 'Exercise 3-5 days a week'),
  active(1.725, 'Very active', 'Hard exercise 6-7 days a week'),
  extra(1.9, 'Extremely active', 'Physical job or twice-a-day training');

  const ActivityLevel(this.factor, this.label, this.description);
  final double factor;
  final String label;
  final String description;
}

extension GoalLabel on Goal {
  String get label => switch (this) {
        Goal.lose => 'Lose weight',
        Goal.maintain => 'Maintain weight',
        Goal.gain => 'Gain weight',
      };
}

extension DietLabel on DietType {
  String get label => switch (this) {
        DietType.veg => 'Vegetarian',
        DietType.nonVeg => 'Non-vegetarian',
        DietType.egg => 'Eggetarian',
        DietType.vegan => 'Vegan',
      };
}

extension GenderLabel on Gender {
  String get label => switch (this) {
        Gender.male => 'Male',
        Gender.female => 'Female',
        Gender.other => 'Other',
      };
}

class Macros {
  const Macros({required this.proteinG, required this.carbsG, required this.fatG});
  final int proteinG;
  final int carbsG;
  final int fatG;
}

class HealthTargets {
  const HealthTargets({
    required this.bmi,
    required this.bmiCategory,
    required this.bmr,
    required this.tdee,
    required this.calories,
    required this.macros,
    required this.fibreG,
    required this.waterMl,
    required this.idealMinKg,
    required this.idealMaxKg,
  });
  final double bmi;
  final String bmiCategory;
  final double bmr;
  final double tdee;
  final int calories;
  final Macros macros;
  final int fibreG;
  final int waterMl;
  final double idealMinKg;
  final double idealMaxKg;
}

class HealthCalc {
  HealthCalc._();

  static double bmi(double weightKg, double heightCm) {
    final m = heightCm / 100;
    return weightKg / (m * m);
  }

  /// Asia-Pacific (WHO) cut-offs, which are the ones used for Indians.
  static String bmiCategory(double bmi) {
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 23) return 'Normal';
    if (bmi < 25) return 'Overweight';
    if (bmi < 30) return 'Obese (Class I)';
    return 'Obese (Class II)';
  }

  /// Mifflin-St Jeor equation.
  static double bmr({
    required double weightKg,
    required double heightCm,
    required int age,
    required Gender gender,
  }) {
    final base = 10 * weightKg + 6.25 * heightCm - 5 * age;
    return switch (gender) {
      Gender.male => base + 5,
      Gender.female => base - 161,
      Gender.other => base - 78,
    };
  }

  static int calorieTarget({
    required double tdee,
    required double bmr,
    required Goal goal,
    required Gender gender,
  }) {
    final floor = gender == Gender.male ? 1500.0 : 1200.0;
    final raw = switch (goal) {
      Goal.lose => tdee - 500,
      Goal.maintain => tdee,
      Goal.gain => tdee + 400,
    };
    final minimum = raw < floor ? floor : raw;
    return (minimum / 10).round() * 10;
  }

  static Macros macros({
    required int calories,
    required double weightKg,
    required Goal goal,
  }) {
    final perKg = switch (goal) {
      Goal.lose => 1.5,
      Goal.maintain => 1.2,
      Goal.gain => 1.6,
    };
    final protein = (weightKg * perKg).round();
    final fat = (calories * 0.25 / 9).round();
    final carbCals = calories - protein * 4 - fat * 9;
    final carbs = (carbCals / 4).round();
    return Macros(proteinG: protein, carbsG: carbs < 0 ? 0 : carbs, fatG: fat);
  }

  /// Daily fibre goal: 14 g per 1,000 kcal (IOM/WHO guidance), kept between 25 and 40 g.
  static int fibreTargetG(int calories) => (calories * 14 / 1000).round().clamp(25, 40);

  static int waterTargetMl(double weightKg) {
    final ml = weightKg * 35;
    return (ml / 50).round() * 50;
  }

  static HealthTargets compute({
    required double weightKg,
    required double heightCm,
    required int age,
    required Gender gender,
    required ActivityLevel activity,
    required Goal goal,
  }) {
    final b = bmi(weightKg, heightCm);
    final bmrValue = bmr(weightKg: weightKg, heightCm: heightCm, age: age, gender: gender);
    final tdeeValue = bmrValue * activity.factor;
    final cal = calorieTarget(tdee: tdeeValue, bmr: bmrValue, goal: goal, gender: gender);
    final m = heightCm / 100;
    return HealthTargets(
      bmi: b,
      bmiCategory: bmiCategory(b),
      bmr: bmrValue,
      tdee: tdeeValue,
      calories: cal,
      macros: macros(calories: cal, weightKg: weightKg, goal: goal),
      fibreG: fibreTargetG(cal),
      waterMl: waterTargetMl(weightKg),
      idealMinKg: 18.5 * m * m,
      idealMaxKg: 22.9 * m * m,
    );
  }

  /// Calories burned = MET x weight (kg) x hours.
  static int workoutCalories({
    required double met,
    required double weightKg,
    required int minutes,
  }) =>
      (met * weightKg * minutes / 60).round();

  /// Approximate stride from height; used for step distance.
  static double stepsToKm(int steps, double heightCm) =>
      steps * (heightCm * 0.415 / 100) / 1000;

  static int stepsToCalories(int steps, double heightCm, double weightKg) =>
      (stepsToKm(steps, heightCm) * weightKg * 0.53).round();
}
