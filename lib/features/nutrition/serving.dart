// Reads the human text of a serving ("1 katori (150 g)", "2 pieces (80 g)",
// "30 g") into numbers. Pure Dart, used by the quick-log parser and the health
// score.

class ServingInfo {
  const ServingInfo({required this.count, required this.unit, this.grams});

  /// How many [unit]s one serving holds ("2 pieces" -> 2).
  final double count;

  /// Normalised unit word: katori, piece, glass, cup, plate, slice, tbsp, tsp,
  /// g, ml ... or 'serving' when the text has none.
  final String unit;

  /// Weight or volume of one serving in g / ml, when known.
  final double? grams;
}

const _unitAliases = <String, String>{
  'katoris': 'katori',
  'bowl': 'katori',
  'bowls': 'katori',
  'glasses': 'glass',
  'cups': 'cup',
  'pieces': 'piece',
  'piece': 'piece',
  'pc': 'piece',
  'pcs': 'piece',
  'plates': 'plate',
  'slices': 'slice',
  'spoon': 'tsp',
  'spoons': 'tsp',
  'teaspoon': 'tsp',
  'teaspoons': 'tsp',
  'tsp': 'tsp',
  'tablespoon': 'tbsp',
  'tablespoons': 'tbsp',
  'tbsp': 'tbsp',
  'gm': 'g',
  'gms': 'g',
  'gram': 'g',
  'grams': 'g',
  'g': 'g',
  'kg': 'kg',
  'ml': 'ml',
  'servings': 'serving',
  'cans': 'can',
  'packs': 'pack',
  'scoops': 'scoop',
  'handfuls': 'handful',
  'eggs': 'egg',
  'balls': 'ball',
};

/// Lower-case unit word -> its normalised form.
String normalizeUnit(String u) {
  final l = u.toLowerCase();
  return _unitAliases[l] ?? l;
}

final _leading = RegExp(r'^\s*(\d+(?:\.\d+)?)\s*([a-zA-Z]+)?');
final _paren = RegExp(r'\((\d+(?:\.\d+)?)\s*(g|ml)\)');

ServingInfo parseServing(String serving) {
  final m = _leading.firstMatch(serving);
  var count = 1.0;
  var unit = 'serving';
  if (m != null) {
    count = double.parse(m.group(1)!);
    final u = m.group(2);
    if (u != null) unit = normalizeUnit(u);
  }
  double? grams;
  final p = _paren.firstMatch(serving);
  if (p != null) {
    grams = double.parse(p.group(1)!);
  } else if (unit == 'g' || unit == 'ml') {
    grams = count;
  }
  return ServingInfo(count: count, unit: unit, grams: grams);
}
