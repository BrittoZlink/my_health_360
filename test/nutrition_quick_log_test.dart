import 'package:flutter_test/flutter_test.dart';
import 'package:my_health_360/features/nutrition/data/indian_foods.dart';
import 'package:my_health_360/features/nutrition/quick_log_parser.dart';
import 'package:my_health_360/features/nutrition/serving.dart';

List<QuickLogItem> parse(String s) => parseQuickLog(s, kIndianFoods);

void expectItem(QuickLogItem i, String id, double qty) {
  expect(i.food?.id, id, reason: i.text);
  expect(i.qty, closeTo(qty, 0.001), reason: i.text);
}

void main() {
  group('serving text', () {
    test('count, unit and grams', () {
      final a = parseServing('1 katori (150 g)');
      expect((a.count, a.unit, a.grams), (1.0, 'katori', 150.0));
      final b = parseServing('2 pieces (80 g)');
      expect((b.count, b.unit, b.grams), (2.0, 'piece', 80.0));
      final c = parseServing('50 g');
      expect((c.count, c.unit, c.grams), (50.0, 'g', 50.0));
      final d = parseServing('1 serving');
      expect((d.count, d.unit, d.grams), (1.0, 'serving', null));
    });
  });

  group('quick log parser', () {
    test('the example sentence', () {
      final r = parse('2 roti and dal, 1 katori rice, chai');
      expect(r.length, 4);
      expectItem(r[0], 'roti', 2);
      expectItem(r[1], 'dal_tadka', 1);
      expectItem(r[2], 'rice', 1);
      expectItem(r[3], 'chai', 1);
    });

    test('fractions, number words and half', () {
      final r = parse('half katori rice, one and a half roti, 1/2 glass milk, three idli');
      expectItem(r[0], 'rice', 0.5);
      expectItem(r[1], 'roti', 1.5);
      expectItem(r[2], 'milk', 0.5);
      expectItem(r[3], 'idli', 3);
    });

    test('plurals, aliases and spellings', () {
      final r = parse('2 chapatis; 1 bowl dahi with 1 cup chaas, 2 eggs');
      expectItem(r[0], 'roti', 2);
      expectItem(r[1], 'curd', 1);
      expectItem(r[2], 'buttermilk', 1);
      expectItem(r[3], 'egg_boiled', 2);
    });

    test('quantity after the food and x2 form', () {
      final r = parse('roti x2, idli 4, dosa 2');
      expectItem(r[0], 'roti', 2);
      expectItem(r[1], 'idli', 4);
      expectItem(r[2], 'dosa', 2);
    });

    test('weights and serving counts are converted to servings', () {
      final r = parse('100 g paneer, 4 pakora, 5 almonds, 2 tbsp coconut chutney, 200 ml milk');
      expectItem(r[0], 'paneer_raw', 2);
      expectItem(r[1], 'pakora', 1);
      expectItem(r[2], 'almonds', 0.5);
      expectItem(r[3], 'coconut_chutney', 1);
      expectItem(r[4], 'milk', 1);
    });

    test('longer names win over single words', () {
      final r = parse('dal makhani, chicken fry, brown rice, masala dosa, sambar');
      expectItem(r[0], 'dal_makhani', 1);
      expectItem(r[1], 'chicken_fry', 1);
      expectItem(r[2], 'brown_rice', 1);
      expectItem(r[3], 'masala_dosa', 1);
      expectItem(r[4], 'sambar', 1);
    });

    test('south indian foods and fuzzy spelling', () {
      final r = parse('2 vada, tomato chutney, sambhar, 1 appam, parantha');
      expectItem(r[0], 'medu_vada', 2);
      expectItem(r[1], 'tomato_chutney', 1);
      expectItem(r[2], 'sambar', 1);
      expectItem(r[3], 'appam', 1);
      expectItem(r[4], 'paratha', 1);
    });

    test('unknown phrases come back without a food', () {
      final r = parse('2 roti, zzzxqq pie');
      expect(r.length, 2);
      expectItem(r[0], 'roti', 2);
      expect(r[1].food, isNull);
    });

    test('empty text gives nothing', () {
      expect(parse('  ,  and '), isEmpty);
    });
  });
}
