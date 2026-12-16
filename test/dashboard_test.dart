import 'package:flutter_test/flutter_test.dart';
import 'package:my_health_360/core/storage/storage.dart';
import 'package:my_health_360/features/activity/activity_state.dart';
import 'package:my_health_360/features/body/body_state.dart';
import 'package:my_health_360/features/dashboard_reports/achievements.dart';
import 'package:my_health_360/features/dashboard_reports/insights.dart';
import 'package:my_health_360/features/dashboard_reports/report_data.dart';
import 'package:my_health_360/features/nutrition/nutrition_state.dart';
import 'package:my_health_360/features/sleep/sleep_state.dart';

const goals = DailyGoals(kcal: 2000, protein: 60, fibre: 30, waterMl: 2500, steps: 8000, sleepMin: 480);
final today = DateTime(2026, 12, 16);

FoodEntry food(DateTime d, double kcal, {double protein = 10, double fibre = 3}) => FoodEntry(
      id: '${d.microsecondsSinceEpoch}$kcal',
      date: dayKey(d),
      meal: MealType.lunch,
      foodId: 'x',
      name: 'x',
      serving: '1',
      qty: 1,
      kcal: kcal,
      protein: protein,
      carbs: 20,
      fat: 5,
      fibre: fibre,
    );

DateTime ago(int n) => today.subtract(Duration(days: n));

void main() {
  group('buildDayStats', () {
    test('one row per day, oldest first, totals per day', () {
      final stats = buildDayStats(
        ReportInputs(
          food: [food(today, 500), food(today, 300), food(ago(1), 700)],
          water: {dayKey(today): 1500},
          steps: {dayKey(ago(2)): 4000},
          sleep: [
            SleepEntry(
                id: '1',
                date: dayKey(today),
                bedtime: DateTime(2026, 12, 15, 23),
                wake: DateTime(2026, 12, 16, 6),
                quality: 4)
          ],
          workouts: [
            WorkoutEntry(id: 'w', date: dayKey(today), typeId: 'run', minutes: 30, kcal: 300)
          ],
          weights: [WeightEntry(id: 'k', date: dayKey(ago(3)), kg: 70.5)],
        ),
        days: 7,
        end: today,
      );
      expect(stats.length, 7);
      expect(stats.first.date, ago(6));
      expect(stats.last.date, today);
      expect(stats.last.kcal, 800);
      expect(stats.last.meals, 2);
      expect(stats[5].kcal, 700);
      expect(stats.last.waterMl, 1500);
      expect(stats[4].steps, 4000);
      expect(stats.last.sleepMin, 420);
      expect(stats.last.workoutKcal, 300);
      expect(stats[3].weightKg, 70.5);
    });

    test('summary averages only days that have data', () {
      final stats = buildDayStats(
        ReportInputs(food: [food(today, 1000), food(ago(1), 2000)]),
        days: 7,
        end: today,
      );
      final s = summarize(stats);
      expect(s.avgKcal, 1500);
      expect(s.loggedDays, 2);
      expect(s.avgSteps, 0);
    });

    test('weight change uses first and last weigh-in', () {
      final stats = buildDayStats(
        ReportInputs(weights: [
          WeightEntry(id: 'a', date: dayKey(ago(5)), kg: 72),
          WeightEntry(id: 'b', date: dayKey(today), kg: 71.2),
        ]),
        days: 7,
        end: today,
      );
      expect(summarize(stats).weightChangeKg, closeTo(-0.8, 1e-9));
    });
  });

  group('streaks and achievements', () {
    test('streak counts back from today and survives an unlogged today', () {
      final stats = buildDayStats(
        ReportInputs(food: [food(ago(1), 1), food(ago(2), 1), food(ago(3), 1)]),
        days: 14,
        end: today,
      );
      // Today is not logged yet, but yesterday back to ago(3) is.
      expect(computeStreaks(stats, goals).logging, 3);
      final withToday = buildDayStats(
        ReportInputs(food: [food(today, 1), food(ago(1), 1), food(ago(3), 1)]),
        days: 14,
        end: today,
      );
      expect(computeStreaks(withToday, goals).logging, 2); // gap at ago(2)
    });

    test('best streak and badge progress', () {
      final stats = buildDayStats(
        ReportInputs(food: [for (var i = 0; i < 8; i++) food(ago(i + 2), 1)]),
        days: 30,
        end: today,
      );
      final badges = {for (final a in computeAchievements(stats, goals)) a.id: a};
      expect(badges['first_log']!.earned, isTrue);
      expect(badges['log_7']!.earned, isTrue);
      expect(badges['log_30']!.earned, isFalse);
      expect(badges['log_30']!.fraction, closeTo(8 / 30, 1e-9));
    });

    test('goal weight badges', () {
      final badges = {
        for (final a in computeAchievements([], goals,
            startWeightKg: 80, currentWeightKg: 75, goalWeightKg: 70))
          a.id: a
      };
      expect(badges['goal_25']!.earned, isTrue);
      expect(badges['goal_50']!.earned, isTrue);
      expect(badges['goal_100']!.earned, isFalse);
    });
  });

  group('insights', () {
    test('asks the user to start logging when there is no food data', () {
      final stats = buildDayStats(const ReportInputs(), days: 7, end: today);
      final i = buildInsights(stats, goals);
      expect(i.single.title, 'Start with one meal');
    });

    test('flags low protein and water, warnings first', () {
      final stats = buildDayStats(
        ReportInputs(
          food: [for (var i = 0; i < 7; i++) food(ago(i), 2600, protein: 20)],
          water: {for (var i = 0; i < 7; i++) dayKey(ago(i)): 800},
        ),
        days: 7,
        end: today,
      );
      final i = buildInsights(stats, goals, max: 10);
      expect(i.first.kind, InsightKind.warn); // eating above goal
      expect(i.any((x) => x.title == 'Add more protein'), isTrue);
      expect(i.any((x) => x.title == 'Drink more water'), isTrue);
    });
  });
}
