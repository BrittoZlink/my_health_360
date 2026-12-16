import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_health_360/core/i18n/i18n.dart';
import 'package:my_health_360/core/units/units.dart';
import 'package:my_health_360/features/dashboard_reports/report_data.dart';
import 'package:my_health_360/features/settings/data_export.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('units', () {
    test('kg and lb', () {
      expect(kgToLb(70), closeTo(154.32, 0.01));
      expect(lbToKg(kgToLb(63.5)), closeTo(63.5, 1e-9));
      const lb = Units(weight: WeightUnit.lb);
      expect(lb.formatWeight(70), '154.3 lb');
      expect(lb.weightToKg(154.3), closeTo(69.99, 0.01));
      expect(const Units().formatWeight(70.25), '70.3 kg');
    });

    test('height in feet and inches', () {
      expect(cmToFeetInches(170), (5, 7));
      expect(cmToFeetInches(182.9), (6, 0));
      expect(feetInchesToCm(5, 7), closeTo(170.18, 0.01));
      expect(const Units(height: HeightUnit.ftIn).formatHeight(170), "5' 7\"");
      expect(const Units().formatHeight(170.4), '170 cm');
    });

    test('body measurements switch between cm and inches', () {
      const u = Units(height: HeightUnit.ftIn);
      expect(u.formatLength(91.44), '36.0 in');
      expect(u.lengthToCm(36), closeTo(91.44, 1e-9));
    });
  });

  group('language', () {
    test('Hindi where a translation exists, English otherwise', () {
      expect(translate('hi', 'Home'), 'होम');
      expect(translate('hi', 'Some text we never translated'), 'Some text we never translated');
      expect(translate('en', 'Home'), 'Home');
    });
  });

  group('backup', () {
    test('round trip restores every type and removes other keys', () async {
      SharedPreferences.setMockInitialValues({
        's': 'text',
        'i': 7,
        'd': 1.5,
        'b': true,
        'l': ['a', 'b'],
      });
      final prefs = await SharedPreferences.getInstance();
      final json = buildBackupJson(prefs, now: DateTime(2026, 12, 16));

      await prefs.clear();
      await prefs.setString('stale', 'x');
      final n = await restoreBackupJson(prefs, json);

      expect(n, 5);
      expect(prefs.getString('s'), 'text');
      expect(prefs.getInt('i'), 7);
      expect(prefs.getDouble('d'), 1.5);
      expect(prefs.getBool('b'), true);
      expect(prefs.getStringList('l'), ['a', 'b']);
      expect(prefs.containsKey('stale'), isFalse);
    });

    test('rejects other files without touching the data', () async {
      SharedPreferences.setMockInitialValues({'keep': 'me'});
      final prefs = await SharedPreferences.getInstance();
      for (final bad in ['not json', '{"app":"other","data":{}}', jsonEncode({'app': kBackupApp, 'version': 99, 'data': {}})]) {
        await expectLater(restoreBackupJson(prefs, bad), throwsA(isA<BackupException>()));
      }
      expect(prefs.getString('keep'), 'me');
    });
  });

  group('csv', () {
    test('escapes commas, quotes and new lines', () {
      expect(toCsv([
        ['a', 'b,c', 'say "hi"', 'x\ny', null]
      ]), 'a,"b,c","say ""hi""","x\ny",');
    });

    test('daily summary has a header and one row per day', () {
      final stats = [
        DayStat(date: DateTime(2026, 12, 15), kcal: 1800.4, steps: 5000, waterMl: 2000),
        DayStat(date: DateTime(2026, 12, 16), weightKg: 70.5, trackedKm: 5.123),
      ];
      final lines = dailySummaryCsv(stats).split('\n');
      expect(lines.length, 3);
      expect(lines.first.startsWith('date,calories_kcal'), isTrue);
      expect(lines[1].startsWith('2026-12-15,1800,'), isTrue);
      expect(lines[2], contains('70.5'));
      expect(lines[2], contains('5.12'));
    });
  });

  test('PDF report is generated', () async {
    final stats = [for (var i = 0; i < 7; i++) DayStat(date: DateTime(2026, 12, 10 + i), kcal: 1900.0, steps: 6000)];
    const goals = DailyGoals(kcal: 2000, protein: 60, fibre: 30, waterMl: 2500, steps: 8000, sleepMin: 480);
    final bytes = await buildReportPdf(name: 'Test', stats: stats, goals: goals, now: DateTime(2026, 12, 16));
    expect(bytes.length, greaterThan(1000));
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });
}
