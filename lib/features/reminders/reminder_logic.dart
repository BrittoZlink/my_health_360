// Reminder settings and the schedule they produce. Pure Dart (no Flutter, no
// plugins) so the maths can be unit tested. Times are minutes after midnight;
// weekdays follow DateTime: 1 = Monday ... 7 = Sunday.

const kAllDays = {1, 2, 3, 4, 5, 6, 7};
const kWeekdayShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String formatMinutes(int m) {
  final h = m ~/ 60, mm = m % 60;
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '$h12:${mm.toString().padLeft(2, '0')} ${h < 12 ? 'AM' : 'PM'}';
}

/// One notification to schedule. [weekday] null = every day.
class ReminderSpec {
  const ReminderSpec({
    required this.id,
    required this.title,
    required this.body,
    required this.minuteOfDay,
    this.weekday,
  });
  final int id;
  final String title;
  final String body;
  final int minuteOfDay;
  final int? weekday;
}

class MealReminder {
  const MealReminder({required this.enabled, required this.minute});
  final bool enabled;
  final int minute;
  MealReminder copyWith({bool? enabled, int? minute}) =>
      MealReminder(enabled: enabled ?? this.enabled, minute: minute ?? this.minute);
  Map<String, dynamic> toJson() => {'enabled': enabled, 'minute': minute};
  factory MealReminder.fromJson(Map<String, dynamic>? j, int fallback) => MealReminder(
        enabled: j?['enabled'] as bool? ?? false,
        minute: (j?['minute'] as num?)?.toInt() ?? fallback,
      );
}

class CustomReminder {
  const CustomReminder({
    required this.slot,
    required this.title,
    required this.minute,
    this.days = const {},
    this.enabled = true,
  });

  /// Stable number used to build notification ids (0..99).
  final int slot;
  final String title;
  final int minute;

  /// Empty = every day.
  final Set<int> days;
  final bool enabled;

  CustomReminder copyWith({String? title, int? minute, Set<int>? days, bool? enabled}) =>
      CustomReminder(
        slot: slot,
        title: title ?? this.title,
        minute: minute ?? this.minute,
        days: days ?? this.days,
        enabled: enabled ?? this.enabled,
      );

  Map<String, dynamic> toJson() => {
        'slot': slot,
        'title': title,
        'minute': minute,
        'days': days.toList()..sort(),
        'enabled': enabled,
      };

  factory CustomReminder.fromJson(Map<String, dynamic> j) => CustomReminder(
        slot: (j['slot'] as num).toInt(),
        title: j['title'] as String? ?? 'Reminder',
        minute: (j['minute'] as num).toInt(),
        days: ((j['days'] as List?) ?? const []).map((e) => (e as num).toInt()).toSet(),
        enabled: j['enabled'] as bool? ?? true,
      );
}

class ReminderConfig {
  const ReminderConfig({
    this.breakfast = const MealReminder(enabled: false, minute: 8 * 60),
    this.lunch = const MealReminder(enabled: false, minute: 13 * 60),
    this.snack = const MealReminder(enabled: false, minute: 17 * 60),
    this.dinner = const MealReminder(enabled: false, minute: 20 * 60),
    this.waterEnabled = false,
    this.waterEveryHours = 2,
    this.waterStart = 8 * 60,
    this.waterEnd = 21 * 60,
    this.workoutEnabled = false,
    this.workoutDays = const {1, 3, 5},
    this.workoutMinute = 18 * 60,
    this.sleepEnabled = false,
    this.sleepMinute = 22 * 60,
    this.weighInEnabled = false,
    this.weighInDay = 1,
    this.weighInMinute = 7 * 60,
    this.custom = const [],
    this.allPaused = false,
  });

  final MealReminder breakfast, lunch, snack, dinner;
  final bool waterEnabled;
  final int waterEveryHours;
  final int waterStart;
  final int waterEnd;
  final bool workoutEnabled;
  final Set<int> workoutDays;
  final int workoutMinute;
  final bool sleepEnabled;
  final int sleepMinute;
  final bool weighInEnabled;
  final int weighInDay;
  final int weighInMinute;
  final List<CustomReminder> custom;

  /// Master switch: when true no reminder fires, but every setting is kept.
  final bool allPaused;

  ReminderConfig copyWith({
    MealReminder? breakfast,
    MealReminder? lunch,
    MealReminder? snack,
    MealReminder? dinner,
    bool? waterEnabled,
    int? waterEveryHours,
    int? waterStart,
    int? waterEnd,
    bool? workoutEnabled,
    Set<int>? workoutDays,
    int? workoutMinute,
    bool? sleepEnabled,
    int? sleepMinute,
    bool? weighInEnabled,
    int? weighInDay,
    int? weighInMinute,
    List<CustomReminder>? custom,
    bool? allPaused,
  }) =>
      ReminderConfig(
        breakfast: breakfast ?? this.breakfast,
        lunch: lunch ?? this.lunch,
        snack: snack ?? this.snack,
        dinner: dinner ?? this.dinner,
        waterEnabled: waterEnabled ?? this.waterEnabled,
        waterEveryHours: waterEveryHours ?? this.waterEveryHours,
        waterStart: waterStart ?? this.waterStart,
        waterEnd: waterEnd ?? this.waterEnd,
        workoutEnabled: workoutEnabled ?? this.workoutEnabled,
        workoutDays: workoutDays ?? this.workoutDays,
        workoutMinute: workoutMinute ?? this.workoutMinute,
        sleepEnabled: sleepEnabled ?? this.sleepEnabled,
        sleepMinute: sleepMinute ?? this.sleepMinute,
        weighInEnabled: weighInEnabled ?? this.weighInEnabled,
        weighInDay: weighInDay ?? this.weighInDay,
        weighInMinute: weighInMinute ?? this.weighInMinute,
        custom: custom ?? this.custom,
        allPaused: allPaused ?? this.allPaused,
      );

  Map<String, dynamic> toJson() => {
        'breakfast': breakfast.toJson(),
        'lunch': lunch.toJson(),
        'snack': snack.toJson(),
        'dinner': dinner.toJson(),
        'waterEnabled': waterEnabled,
        'waterEveryHours': waterEveryHours,
        'waterStart': waterStart,
        'waterEnd': waterEnd,
        'workoutEnabled': workoutEnabled,
        'workoutDays': workoutDays.toList()..sort(),
        'workoutMinute': workoutMinute,
        'sleepEnabled': sleepEnabled,
        'sleepMinute': sleepMinute,
        'weighInEnabled': weighInEnabled,
        'weighInDay': weighInDay,
        'weighInMinute': weighInMinute,
        'custom': custom.map((e) => e.toJson()).toList(),
        'allPaused': allPaused,
      };

  factory ReminderConfig.fromJson(Map<String, dynamic> j) {
    Set<int> days(Object? v, Set<int> d) =>
        v is List ? v.map((e) => (e as num).toInt()).toSet() : d;
    return ReminderConfig(
      breakfast: MealReminder.fromJson(j['breakfast'] as Map<String, dynamic>?, 8 * 60),
      lunch: MealReminder.fromJson(j['lunch'] as Map<String, dynamic>?, 13 * 60),
      snack: MealReminder.fromJson(j['snack'] as Map<String, dynamic>?, 17 * 60),
      dinner: MealReminder.fromJson(j['dinner'] as Map<String, dynamic>?, 20 * 60),
      waterEnabled: j['waterEnabled'] as bool? ?? false,
      waterEveryHours: (j['waterEveryHours'] as num?)?.toInt() ?? 2,
      waterStart: (j['waterStart'] as num?)?.toInt() ?? 8 * 60,
      waterEnd: (j['waterEnd'] as num?)?.toInt() ?? 21 * 60,
      workoutEnabled: j['workoutEnabled'] as bool? ?? false,
      workoutDays: days(j['workoutDays'], const {1, 3, 5}),
      workoutMinute: (j['workoutMinute'] as num?)?.toInt() ?? 18 * 60,
      sleepEnabled: j['sleepEnabled'] as bool? ?? false,
      sleepMinute: (j['sleepMinute'] as num?)?.toInt() ?? 22 * 60,
      weighInEnabled: j['weighInEnabled'] as bool? ?? false,
      weighInDay: (j['weighInDay'] as num?)?.toInt() ?? 1,
      weighInMinute: (j['weighInMinute'] as num?)?.toInt() ?? 7 * 60,
      custom: ((j['custom'] as List?) ?? const [])
          .map((e) => CustomReminder.fromJson(e as Map<String, dynamic>))
          .toList(),
      allPaused: j['allPaused'] as bool? ?? false,
    );
  }

  /// True when at least one reminder is switched on (even if all are paused).
  bool get anyEnabled =>
      breakfast.enabled ||
      lunch.enabled ||
      snack.enabled ||
      dinner.enabled ||
      waterEnabled ||
      workoutEnabled ||
      sleepEnabled ||
      weighInEnabled ||
      custom.any((c) => c.enabled);

  /// True when notifications will really be delivered.
  bool get active => !allPaused && anyEnabled;
}

// ---- Notification ids ------------------------------------------------------
// Stable ids so each reminder keeps the same notification across reschedules.
const kIdBreakfast = 101;
const kIdLunch = 102;
const kIdSnack = 103;
const kIdDinner = 104;
const kIdWaterBase = 200; // + index of the time (max 24)
const kIdWorkoutBase = 300; // + weekday 1..7
const kIdSleep = 400;
const kIdWeighIn = 500;
const kIdCustomBase = 1000; // + slot * 10 + weekday (0 = every day)
const kIdTest = 9999;

/// Reminder times for water: from [startMin] every [everyHours] hours, last one
/// not after [endMin]. At most 24 entries.
List<int> waterTimes(int startMin, int endMin, int everyHours) {
  final step = (everyHours < 1 ? 1 : everyHours) * 60;
  if (endMin < startMin) return const [];
  final out = <int>[];
  for (var m = startMin; m <= endMin && out.length < 24; m += step) {
    out.add(m);
  }
  return out;
}

/// The next moment at [minuteOfDay] (on [weekday] if given) strictly after [now].
DateTime nextOccurrence(DateTime now, int minuteOfDay, {int? weekday}) {
  var d = DateTime(now.year, now.month, now.day, minuteOfDay ~/ 60, minuteOfDay % 60);
  for (var i = 0; i < 8; i++) {
    final ok = (weekday == null || d.weekday == weekday) && d.isAfter(now);
    if (ok) return d;
    d = DateTime(d.year, d.month, d.day + 1, minuteOfDay ~/ 60, minuteOfDay % 60);
  }
  return d;
}

/// All notifications for [c].
List<ReminderSpec> buildSchedule(ReminderConfig c) {
  final out = <ReminderSpec>[];
  if (c.allPaused) return out;
  void meal(int id, MealReminder m, String title, String body) {
    if (m.enabled) {
      out.add(ReminderSpec(id: id, title: title, body: body, minuteOfDay: m.minute));
    }
  }

  meal(kIdBreakfast, c.breakfast, 'Breakfast time', 'Log your breakfast in My Health 360.');
  meal(kIdLunch, c.lunch, 'Lunch time', 'Log your lunch in My Health 360.');
  meal(kIdSnack, c.snack, 'Snack time', 'Log your snack in My Health 360.');
  meal(kIdDinner, c.dinner, 'Dinner time', 'Log your dinner in My Health 360.');

  if (c.waterEnabled) {
    final times = waterTimes(c.waterStart, c.waterEnd, c.waterEveryHours);
    for (var i = 0; i < times.length; i++) {
      out.add(ReminderSpec(
        id: kIdWaterBase + i,
        title: 'Drink some water',
        body: 'Stay hydrated. Log a glass in My Health 360.',
        minuteOfDay: times[i],
      ));
    }
  }
  if (c.workoutEnabled) {
    for (final d in c.workoutDays.where((d) => d >= 1 && d <= 7)) {
      out.add(ReminderSpec(
        id: kIdWorkoutBase + d,
        title: 'Workout time',
        body: 'Time to move. Even a short workout counts.',
        minuteOfDay: c.workoutMinute,
        weekday: d,
      ));
    }
  }
  if (c.sleepEnabled) {
    out.add(ReminderSpec(
      id: kIdSleep,
      title: 'Bedtime',
      body: 'Wind down now for a good night\'s sleep.',
      minuteOfDay: c.sleepMinute,
    ));
  }
  if (c.weighInEnabled) {
    out.add(ReminderSpec(
      id: kIdWeighIn,
      title: 'Weigh-in day',
      body: 'Log your weight to track your progress.',
      minuteOfDay: c.weighInMinute,
      weekday: c.weighInDay,
    ));
  }
  for (final r in c.custom.where((r) => r.enabled)) {
    final days = r.days.where((d) => d >= 1 && d <= 7).toSet();
    if (days.isEmpty || days.length == 7) {
      out.add(ReminderSpec(
        id: kIdCustomBase + r.slot * 10,
        title: r.title,
        body: 'Reminder from My Health 360',
        minuteOfDay: r.minute,
      ));
    } else {
      for (final d in days) {
        out.add(ReminderSpec(
          id: kIdCustomBase + r.slot * 10 + d,
          title: r.title,
          body: 'Reminder from My Health 360',
          minuteOfDay: r.minute,
          weekday: d,
        ));
      }
    }
  }
  return out;
}

/// Smallest unused custom slot (0..99), or null when all are taken.
int? nextCustomSlot(List<CustomReminder> list) {
  final used = list.map((e) => e.slot).toSet();
  for (var s = 0; s < 100; s++) {
    if (!used.contains(s)) return s;
  }
  return null;
}
