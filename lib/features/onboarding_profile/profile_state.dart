import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/health/health_calc.dart';
import '../../core/storage/storage.dart';

class UserProfile {
  const UserProfile({
    required this.name,
    required this.age,
    required this.gender,
    required this.heightCm,
    required this.weightKg,
    required this.goalWeightKg,
    required this.activity,
    required this.goal,
    required this.diet,
  });

  final String name;
  final int age;
  final Gender gender;
  final double heightCm;
  final double weightKg;
  final double goalWeightKg;
  final ActivityLevel activity;
  final Goal goal;
  final DietType diet;

  HealthTargets get targets => HealthCalc.compute(
        weightKg: weightKg,
        heightCm: heightCm,
        age: age,
        gender: gender,
        activity: activity,
        goal: goal,
      );

  UserProfile copyWith({
    String? name,
    int? age,
    Gender? gender,
    double? heightCm,
    double? weightKg,
    double? goalWeightKg,
    ActivityLevel? activity,
    Goal? goal,
    DietType? diet,
  }) =>
      UserProfile(
        name: name ?? this.name,
        age: age ?? this.age,
        gender: gender ?? this.gender,
        heightCm: heightCm ?? this.heightCm,
        weightKg: weightKg ?? this.weightKg,
        goalWeightKg: goalWeightKg ?? this.goalWeightKg,
        activity: activity ?? this.activity,
        goal: goal ?? this.goal,
        diet: diet ?? this.diet,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'age': age,
        'gender': gender.name,
        'heightCm': heightCm,
        'weightKg': weightKg,
        'goalWeightKg': goalWeightKg,
        'activity': activity.name,
        'goal': goal.name,
        'diet': diet.name,
      };

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
        name: j['name'] as String? ?? '',
        age: (j['age'] as num?)?.toInt() ?? 30,
        gender: Gender.values.byName(j['gender'] as String? ?? 'male'),
        heightCm: (j['heightCm'] as num?)?.toDouble() ?? 170,
        weightKg: (j['weightKg'] as num?)?.toDouble() ?? 70,
        goalWeightKg: (j['goalWeightKg'] as num?)?.toDouble() ?? 70,
        activity: ActivityLevel.values.byName(j['activity'] as String? ?? 'light'),
        goal: Goal.values.byName(j['goal'] as String? ?? 'maintain'),
        diet: DietType.values.byName(j['diet'] as String? ?? 'veg'),
      );
}

class ProfileNotifier extends Notifier<UserProfile?> {
  static const _key = 'profile_v1';

  @override
  UserProfile? build() {
    final raw = ref.read(sharedPrefsProvider).getString(_key);
    if (raw == null) return null;
    try {
      return UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> save(UserProfile p) async {
    state = p;
    await ref.read(sharedPrefsProvider).setString(_key, jsonEncode(p.toJson()));
  }

  /// Called by the weight log so targets follow the latest weight.
  Future<void> updateWeight(double kg) async {
    final p = state;
    if (p != null) await save(p.copyWith(weightKg: kg));
  }

  Future<void> clear() async {
    state = null;
    await ref.read(sharedPrefsProvider).remove(_key);
  }
}

final profileProvider =
    NotifierProvider<ProfileNotifier, UserProfile?>(ProfileNotifier.new);

/// Targets of the current profile (null until onboarding is finished).
final targetsProvider = Provider<HealthTargets?>(
  (ref) => ref.watch(profileProvider)?.targets,
);

// ---- Simple app settings -------------------------------------------------

class ThemeModeNotifier extends Notifier<ThemeMode> {
  static const _key = 'theme_mode';
  @override
  ThemeMode build() {
    final v = ref.read(sharedPrefsProvider).getString(_key);
    return ThemeMode.values.firstWhere((m) => m.name == v, orElse: () => ThemeMode.system);
  }

  Future<void> set(ThemeMode m) async {
    state = m;
    await ref.read(sharedPrefsProvider).setString(_key, m.name);
  }
}

final themeModeProvider =
    NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

class IntSettingNotifier extends Notifier<int> {
  IntSettingNotifier(this.key, this.fallback);
  final String key;
  final int fallback;

  @override
  int build() => ref.read(sharedPrefsProvider).getInt(key) ?? fallback;

  Future<void> set(int v) async {
    state = v;
    await ref.read(sharedPrefsProvider).setInt(key, v);
  }
}

final stepGoalProvider =
    NotifierProvider<IntSettingNotifier, int>(() => IntSettingNotifier('step_goal', 8000));

/// Sleep goal in minutes (default 8 h).
final sleepGoalProvider =
    NotifierProvider<IntSettingNotifier, int>(() => IntSettingNotifier('sleep_goal_min', 480));
