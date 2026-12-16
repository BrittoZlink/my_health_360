import 'package:flutter_test/flutter_test.dart';
import 'package:my_health_360/features/reminders/reminder_logic.dart';

void main() {
  group('waterTimes', () {
    test('every 2 hours from 8:00 to 21:00', () {
      expect(waterTimes(8 * 60, 21 * 60, 2), [480, 600, 720, 840, 960, 1080, 1200]);
    });
    test('last reminder is never after the end time', () {
      final t = waterTimes(8 * 60, 20 * 60, 3);
      expect(t, [480, 660, 840, 1020, 1200]);
      expect(t.last <= 20 * 60, isTrue);
    });
    test('end before start gives nothing; interval below 1 is treated as 1', () {
      expect(waterTimes(20 * 60, 8 * 60, 2), isEmpty);
      expect(waterTimes(8 * 60, 10 * 60, 0), [480, 540, 600]);
    });
    test('never more than 24 reminders', () {
      expect(waterTimes(0, 24 * 60, 1).length, lessThanOrEqualTo(24));
    });
  });

  group('nextOccurrence', () {
    // Wed 16 Dec 2026, 10:00
    final now = DateTime(2026, 12, 16, 10);
    test('later today when the time has not passed', () {
      expect(nextOccurrence(now, 13 * 60), DateTime(2026, 12, 16, 13));
    });
    test('tomorrow when the time has passed', () {
      expect(nextOccurrence(now, 8 * 60), DateTime(2026, 12, 17, 8));
    });
    test('exactly now counts as passed', () {
      expect(nextOccurrence(now, 10 * 60), DateTime(2026, 12, 17, 10));
    });
    test('next given weekday (Friday = 5), and the same weekday a week later', () {
      expect(nextOccurrence(now, 18 * 60, weekday: DateTime.friday), DateTime(2026, 12, 18, 18));
      expect(nextOccurrence(now, 8 * 60, weekday: DateTime.wednesday), DateTime(2026, 12, 23, 8));
    });
    test('crosses month and year ends', () {
      final ny = DateTime(2026, 12, 31, 23, 30);
      expect(nextOccurrence(ny, 7 * 60), DateTime(2027, 1, 1, 7));
    });
  });

  group('buildSchedule', () {
    test('nothing enabled means nothing scheduled', () {
      expect(buildSchedule(const ReminderConfig()), isEmpty);
      expect(const ReminderConfig().anyEnabled, isFalse);
    });

    test('meals, water, workout days, sleep, weigh-in and custom all appear with unique ids', () {
      const c = ReminderConfig(
        breakfast: MealReminder(enabled: true, minute: 8 * 60),
        dinner: MealReminder(enabled: true, minute: 20 * 60),
        waterEnabled: true,
        workoutEnabled: true,
        workoutDays: {1, 3, 5},
        sleepEnabled: true,
        weighInEnabled: true,
        weighInDay: 7,
        custom: [
          CustomReminder(slot: 0, title: 'Vitamins', minute: 9 * 60),
          CustomReminder(slot: 1, title: 'Stretch', minute: 11 * 60, days: {2, 4}),
          CustomReminder(slot: 2, title: 'Off', minute: 12 * 60, enabled: false),
        ],
      );
      final s = buildSchedule(c);
      expect(s.map((e) => e.id).toSet().length, s.length, reason: 'ids must be unique');
      // 2 meals + 7 water + 3 workout + 1 sleep + 1 weigh-in + 1 daily custom + 2 weekly custom
      expect(s.length, 17);
      expect(s.where((e) => e.id == kIdWeighIn).single.weekday, 7);
      expect(s.where((e) => e.title == 'Stretch').map((e) => e.weekday).toSet(), {2, 4});
      expect(s.any((e) => e.title == 'Off'), isFalse);
      expect(c.anyEnabled, isTrue);
    });

    test('a custom reminder with all 7 days is one daily notification', () {
      final s = buildSchedule(ReminderConfig(custom: [
        CustomReminder(slot: 3, title: 'X', minute: 60, days: kAllDays),
      ]));
      expect(s.length, 1);
      expect(s.single.weekday, isNull);
    });
  });

  group('config storage', () {
    test('survives a JSON round trip', () {
      const c = ReminderConfig(
        lunch: MealReminder(enabled: true, minute: 12 * 60 + 30),
        waterEnabled: true,
        waterEveryHours: 3,
        workoutDays: {2, 6},
        custom: [CustomReminder(slot: 5, title: 'Walk', minute: 400, days: {1, 2})],
      );
      final back = ReminderConfig.fromJson(c.toJson());
      expect(back.lunch.minute, 12 * 60 + 30);
      expect(back.lunch.enabled, isTrue);
      expect(back.waterEveryHours, 3);
      expect(back.workoutDays, {2, 6});
      expect(back.custom.single.title, 'Walk');
      expect(back.custom.single.days, {1, 2});
    });

    test('master switch pauses everything but keeps the settings', () {
      final c = const ReminderConfig()
          .copyWith(waterEnabled: true, lunch: const MealReminder(enabled: true, minute: 780));
      expect(c.active, isTrue);
      expect(buildSchedule(c), isNotEmpty);

      final paused = c.copyWith(allPaused: true);
      expect(paused.active, isFalse);
      expect(paused.anyEnabled, isTrue); // settings are kept
      expect(buildSchedule(paused), isEmpty);

      final back = ReminderConfig.fromJson(paused.toJson());
      expect(back.allPaused, isTrue);
      expect(back.waterEnabled, isTrue);
      expect(buildSchedule(back.copyWith(allPaused: false)), isNotEmpty);
    });

    test('an empty or old map gives the defaults', () {
      final c = ReminderConfig.fromJson(const {});
      expect(c.anyEnabled, isFalse);
      expect(c.breakfast.minute, 8 * 60);
    });
  });

  test('formatMinutes', () {
    expect(formatMinutes(0), '12:00 AM');
    expect(formatMinutes(13 * 60 + 5), '1:05 PM');
    expect(formatMinutes(12 * 60), '12:00 PM');
  });

  test('nextCustomSlot reuses freed slots', () {
    expect(nextCustomSlot(const []), 0);
    expect(
        nextCustomSlot(const [
          CustomReminder(slot: 0, title: 'a', minute: 1),
          CustomReminder(slot: 2, title: 'b', minute: 1),
        ]),
        1);
  });
}
