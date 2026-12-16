import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/storage.dart';

/// All data is stored in kg and cm. These helpers only convert for display and input.
enum WeightUnit { kg, lb }

enum HeightUnit { cm, ftIn }

const _lbPerKg = 2.2046226218;
const _cmPerInch = 2.54;

double kgToLb(double kg) => kg * _lbPerKg;
double lbToKg(double lb) => lb / _lbPerKg;
double cmToInch(double cm) => cm / _cmPerInch;
double inchToCm(double inch) => inch * _cmPerInch;

/// (feet, inches) for a height in cm. Inches are rounded and carried into feet.
(int, int) cmToFeetInches(double cm) {
  final total = cmToInch(cm).round();
  return (total ~/ 12, total % 12);
}

double feetInchesToCm(num feet, num inches) => inchToCm(feet * 12 + inches.toDouble());

class Units {
  const Units({this.weight = WeightUnit.kg, this.height = HeightUnit.cm});
  final WeightUnit weight;
  final HeightUnit height;

  String get weightLabel => weight == WeightUnit.kg ? 'kg' : 'lb';

  /// Weight in the user's unit (a number, for input fields and charts).
  double weightValue(double kg) => weight == WeightUnit.kg ? kg : kgToLb(kg);

  /// Parses a typed weight in the user's unit back to kg.
  double weightToKg(double typed) => weight == WeightUnit.kg ? typed : lbToKg(typed);

  String formatWeight(double kg, {int decimals = 1}) =>
      '${weightValue(kg).toStringAsFixed(decimals)} $weightLabel';

  String formatHeight(double cm) {
    if (height == HeightUnit.cm) return '${cm.round()} cm';
    final (f, i) = cmToFeetInches(cm);
    return "$f' $i\"";
  }

  /// Body measurements (waist, chest, hip): cm or inches.
  String get lengthLabel => height == HeightUnit.cm ? 'cm' : 'in';
  double lengthValue(double cm) => height == HeightUnit.cm ? cm : cmToInch(cm);
  double lengthToCm(double typed) => height == HeightUnit.cm ? typed : inchToCm(typed);
  String formatLength(double cm) => '${lengthValue(cm).toStringAsFixed(height == HeightUnit.cm ? 0 : 1)} $lengthLabel';

  Units copyWith({WeightUnit? weight, HeightUnit? height}) =>
      Units(weight: weight ?? this.weight, height: height ?? this.height);
}

class UnitsNotifier extends Notifier<Units> {
  static const _wKey = 'unit_weight_v1';
  static const _hKey = 'unit_height_v1';

  @override
  Units build() {
    final p = ref.read(sharedPrefsProvider);
    return Units(
      weight: p.getString(_wKey) == 'lb' ? WeightUnit.lb : WeightUnit.kg,
      height: p.getString(_hKey) == 'ftIn' ? HeightUnit.ftIn : HeightUnit.cm,
    );
  }

  Future<void> setWeight(WeightUnit u) async {
    state = state.copyWith(weight: u);
    await ref.read(sharedPrefsProvider).setString(_wKey, u.name);
  }

  Future<void> setHeight(HeightUnit u) async {
    state = state.copyWith(height: u);
    await ref.read(sharedPrefsProvider).setString(_hKey, u.name);
  }
}

final unitsProvider = NotifierProvider<UnitsNotifier, Units>(UnitsNotifier.new);
