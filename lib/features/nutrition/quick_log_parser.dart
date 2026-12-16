// Turns free text such as "2 roti and dal, 1 katori rice, chai" into foods and
// quantities. Rule based (no AI), pure Dart.

import 'data/indian_foods.dart';
import 'serving.dart';

/// One parsed phrase. [food] is null when nothing matched.
class QuickLogItem {
  const QuickLogItem({required this.text, this.food, this.qty = 1});

  /// The words the user said for this item, for display.
  final String text;
  final FoodItem? food;

  /// Number of servings of [food].
  final double qty;

  QuickLogItem copyWith({FoodItem? food, double? qty, bool clearFood = false}) => QuickLogItem(
        text: text,
        food: clearFood ? null : (food ?? this.food),
        qty: qty ?? this.qty,
      );
}

// Alternative spellings of one word -> the word used in the food names.
const _spelling = <String, String>{
  'chapati': 'roti',
  'chapathi': 'roti',
  'chappati': 'roti',
  'fulka': 'phulka',
  'poori': 'puri',
  'parantha': 'paratha',
  'dahi': 'curd',
  'yogurt': 'curd',
  'yoghurt': 'curd',
  'chawal': 'rice',
  'bhat': 'rice',
  'daal': 'dal',
  'tea': 'chai',
  'chaya': 'chai',
  'chaas': 'buttermilk',
  'chaach': 'buttermilk',
  'mor': 'buttermilk',
  'moru': 'buttermilk',
  'anda': 'egg',
  'omlet': 'omelette',
  'omelet': 'omelette',
  'dosai': 'dosa',
  'idly': 'idli',
  'vadai': 'vada',
  'bhajji': 'bajji',
  'bhajiya': 'pakora',
  'pakoda': 'pakora',
  'kela': 'banana',
  'aam': 'mango',
  'seb': 'apple',
  'santra': 'orange',
  'sambhar': 'sambar',
  'khichri': 'khichdi',
  'doodh': 'milk',
  'achar': 'pickle',
  'papadum': 'papad',
  'popadom': 'papad',
};

// A short phrase that on its own means one common food. Used only when the
// whole phrase is that word, so "chicken fry" or "dal makhani" are untouched.
const _defaults = <String, String>{
  'dal': 'dal tadka',
  'toor dal': 'dal tadka',
  'moong dal': 'dal tadka',
  'arhar dal': 'dal tadka',
  'sabzi': 'mixed veg sabzi',
  'sabji': 'mixed veg sabzi',
  'subzi': 'mixed veg sabzi',
  'vegetable': 'mixed veg sabzi',
  'coffee': 'coffee with milk sugar',
  'lassi': 'sweet lassi',
  'egg': 'boiled egg',
  'paneer': 'paneer raw',
  'chicken': 'chicken curry',
  'fish': 'fish curry',
  'mutton': 'mutton curry',
  'biryani': 'chicken biryani',
  'vada': 'medu vada',
  'bajji': 'mirchi bajji',
  'parotta': 'kerala parotta',
  'chutney': 'coconut chutney',
  'noodle': 'instant noodles',
  'maggi': 'instant noodles',
  'cola': 'soft drink',
  'juice': 'fruit juice',
  'whey': 'whey protein shake',
  'protein shake': 'whey protein shake',
};

const _stop = {
  'of', 'a', 'an', 'the', 'some', 'my', 'i', 'had', 'have', 'ate', 'eat', 'for', 'in',
  'breakfast', 'lunch', 'dinner', 'snack', 'snacks', 'today', 'about', 'around', 'almost',
  'plain', 'little', 'small', 'big', 'large', 'medium', 'x',
};

const _numberWords = <String, double>{
  'zero': 0,
  'one': 1,
  'two': 2,
  'three': 3,
  'four': 4,
  'five': 5,
  'six': 6,
  'seven': 7,
  'eight': 8,
  'nine': 9,
  'ten': 10,
  'eleven': 11,
  'twelve': 12,
  'half': 0.5,
  'quarter': 0.25,
  'couple': 2,
};

const _unitWords = {
  'katori', 'katoris', 'bowl', 'bowls', 'glass', 'glasses', 'cup', 'cups', 'piece', 'pieces',
  'pc', 'pcs', 'plate', 'plates', 'slice', 'slices', 'spoon', 'spoons', 'tsp', 'teaspoon',
  'teaspoons', 'tbsp', 'tablespoon', 'tablespoons', 'g', 'gm', 'gms', 'gram', 'grams', 'kg',
  'ml', 'handful', 'serving', 'servings', 'can', 'cans', 'pack', 'packs', 'scoop', 'scoops',
};

final _fractionChars = <String, double>{'½': 0.5, '¼': 0.25, '¾': 0.75, '⅓': 1 / 3, '⅔': 2 / 3};

/// Number a token stands for, or null. Handles 2, 1.5, 1/2, ½, half, two, x2, 2x.
double? _numberOf(String t) {
  if (_fractionChars.containsKey(t)) return _fractionChars[t];
  if (_numberWords.containsKey(t)) return _numberWords[t];
  final x = RegExp(r'^x?(\d+(?:\.\d+)?)x?$').firstMatch(t);
  if (x != null) return double.parse(x.group(1)!);
  final f = RegExp(r'^(\d+)/(\d+)$').firstMatch(t);
  if (f != null) {
    final d = int.parse(f.group(2)!);
    if (d != 0) return int.parse(f.group(1)!) / d;
  }
  return null;
}

String _singular(String w) {
  if (w.length > 4 && w.endsWith('ies')) return '${w.substring(0, w.length - 3)}y';
  if (w.length > 3 && w.endsWith('s') && !w.endsWith('ss') && !w.endsWith('us')) {
    return w.substring(0, w.length - 1);
  }
  return w;
}

List<String> _words(String s) => s
    .toLowerCase()
    .replaceAll(RegExp(r"[^a-z0-9/.½¼¾⅓⅔ ]"), ' ')
    .split(RegExp(r'\s+'))
    .map((w) => w.replaceAll(RegExp(r'^\.+|\.+$'), ''))
    .where((w) => RegExp(r'[a-z0-9½¼¾⅓⅔]').hasMatch(w))
    .toList();

String _preprocess(String input) {
  var s = input.toLowerCase();
  // "one and a half roti" / "1 and a half" / "1 and half" -> 1.5
  s = s.replaceAllMapped(RegExp(r'\b(\d+(?:\.\d+)?|one|two|three|four|five)\s+and\s+(?:a\s+)?half\b'),
      (m) {
    final n = _numberOf(m.group(1)!) ?? 1;
    return '${n + 0.5}';
  });
  s = s.replaceAll('&', ' and ').replaceAll('+', ' and ');
  s = s.replaceAll(RegExp(r'[\n;]'), ',');
  return s;
}

List<String> _split(String s) => s
    .split(RegExp(r',|\band\b|\bwith\b|\bplus\b|\balong with\b'))
    .map((p) => p.trim())
    .where((p) => p.isNotEmpty)
    .toList();

class _Quantity {
  _Quantity(this.number, this.unit, this.rest, this.explicit);
  final double number;
  final String? unit;
  final List<String> rest;

  /// False when the text had no number at all ("chicken fry"): one serving.
  final bool explicit;
}

_Quantity _extractQuantity(List<String> tokens) {
  final t = [...tokens];
  double number = 1;
  String? unit;
  var explicit = false;

  // Leading number (and an optional fraction right after it: "1 1/2").
  if (t.isNotEmpty) {
    var n = _numberOf(t.first);
    if (n == null && (t.first == 'a' || t.first == 'an')) {
      n = 1;
    }
    if (n != null && !(t.first == 'half' && t.length == 1)) {
      number = n;
      explicit = true;
      t.removeAt(0);
      if (t.isNotEmpty) {
        final f = _numberOf(t.first);
        if (f != null && f < 1 && t.first != 'half') {
          number += f;
          t.removeAt(0);
        }
      }
      // "half of a plate", "half a katori"
      while (t.isNotEmpty && (t.first == 'of' || t.first == 'a' || t.first == 'an')) {
        t.removeAt(0);
      }
    } else if (t.length > 1 && t.first == 'half') {
      number = 0.5;
      explicit = true;
      t.removeAt(0);
    }
    // Optional unit right after the number.
    if (t.isNotEmpty && _unitWords.contains(t.first)) {
      unit = t.removeAt(0);
    }
  }

  // Trailing number: "roti 2", "roti x2", "idli x 3".
  if (number == 1 && unit == null && t.length > 1) {
    final last = _numberOf(t.last);
    if (last != null && !_numberWords.containsKey(t.last)) {
      number = last;
      explicit = true;
      t.removeLast();
      if (t.isNotEmpty && t.last == 'x') t.removeLast();
    }
  }

  // A unit word glued after the food: "rice 1 katori" is rare; skip.
  return _Quantity(number, unit, t, explicit);
}

/// Servings of [food] that match "[number] [unit]".
double computeQty(double number, String? unit, FoodItem food, {bool explicit = true}) {
  final sv = parseServing(food.serving);
  double qty;
  final u = unit == null ? null : normalizeUnit(unit);
  if (u == null) {
    // "5 almonds" with a serving of "10 pieces" -> half a serving.
    if (explicit && sv.count > 1 && sv.unit == 'piece') {
      qty = number / sv.count;
    } else {
      qty = number;
    }
  } else if (u == 'g' || u == 'ml' || u == 'kg') {
    final amount = u == 'kg' ? number * 1000 : number;
    final per = sv.grams;
    qty = per != null && per > 0 ? amount / per : number;
  } else if (u == sv.unit) {
    qty = number / sv.count;
  } else if (u == 'piece' && sv.count > 1 && sv.unit == 'piece') {
    qty = number / sv.count;
  } else {
    qty = number;
  }
  qty = (qty * 4).round() / 4;
  if (qty < 0.25) qty = 0.25;
  if (qty > 50) qty = 50;
  return qty;
}

// ---- matching ------------------------------------------------------------------

final _nameTokenCache = <String, List<String>>{};

List<String> _nameTokens(FoodItem f) => _nameTokenCache.putIfAbsent(f.id + f.name, () {
      return [for (final w in _words(f.name)) _singular(w)]
          .where((w) => !_stop.contains(w) && w != 'no' && w != 'with' && w != 'and')
          .toList();
    });

int _distance(String a, String b) {
  if (a == b) return 0;
  if ((a.length - b.length).abs() > 1) return 2;
  var prev = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final cur = List<int>.filled(b.length + 1, 0);
    cur[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      cur[j] = [prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost].reduce((x, y) => x < y ? x : y);
    }
    prev = cur;
  }
  return prev[b.length];
}

/// 1 for an exact token match, 0.8 for a close spelling, 0 otherwise.
double _tokenMatch(String q, String n) {
  if (q == n) return 1;
  if (q.length >= 5 && n.length >= 5 && _distance(q, n) <= 1) return 0.8;
  if (q.length >= 4 && n.length >= 4 && (n.startsWith(q) || q.startsWith(n))) return 0.8;
  return 0;
}

List<String> _queryTokens(String phrase) {
  final words = [
    for (final w in _words(phrase)) _singular(_spelling[w] ?? w),
  ].where((w) => !_stop.contains(w)).toList();
  final key = words.join(' ');
  final expanded = _defaults[key];
  if (expanded == null) return words;
  return [for (final w in _words(expanded)) _singular(w)];
}

/// Best matching food for [phrase], or null.
FoodItem? matchFood(String phrase, List<FoodItem> foods) {
  final q = _queryTokens(phrase.toLowerCase());
  if (q.isEmpty) return null;
  final joined = q.join(' ');

  FoodItem? best;
  var bestScore = 0.0;
  for (final f in foods) {
    final n = _nameTokens(f);
    if (n.isEmpty) continue;
    var matched = 0.0;
    for (final qt in q) {
      var m = 0.0;
      for (final nt in n) {
        final v = _tokenMatch(qt, nt);
        if (v > m) m = v;
      }
      matched += m;
    }
    final qcov = matched / q.length;
    if (qcov < 0.6) continue;
    final ncov = matched / n.length;
    var score = qcov * 10 + ncov * 4;
    final nameJoined = n.join(' ');
    if (nameJoined == joined) score += 6;
    if (f.id.replaceAll('_', ' ') == joined) score += 8;
    // Prefer built-in plain foods over recipes / custom copies on ties.
    if (f.category == 'Recipe') score -= 0.5;
    if (score > bestScore) {
      bestScore = score;
      best = f;
    }
  }
  return best;
}

/// Parses [input] into items. Unmatched phrases come back with a null food.
List<QuickLogItem> parseQuickLog(String input, List<FoodItem> foods) {
  final out = <QuickLogItem>[];
  for (final part in _split(_preprocess(input))) {
    final q = _extractQuantity(_words(part));
    final phrase = q.rest.where((w) => !_stop.contains(w)).join(' ');
    if (phrase.isEmpty) continue;
    final food = matchFood(phrase, foods);
    out.add(QuickLogItem(
      text: part,
      food: food,
      qty: food == null
          ? (q.number <= 0 ? 1 : q.number)
          : computeQty(q.number <= 0 ? 1 : q.number, q.unit, food, explicit: q.explicit),
    ));
  }
  return out;
}
