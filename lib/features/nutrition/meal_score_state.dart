import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../onboarding_profile/profile_state.dart';
import 'health_score.dart';
import 'journal_state.dart';
import 'nutrition_state.dart';
import 'serving.dart';

/// Turns a diary entry into totals for the health score.
ScoreItem scoreItemOf(FoodEntry e) {
  final g = parseServing(e.serving).grams;
  return ScoreItem(
    name: e.name,
    kcal: e.totalKcal,
    protein: e.totalProtein,
    carbs: e.totalCarbs,
    fat: e.totalFat,
    fibre: e.totalFibre,
    grams: g == null ? null : g * e.qty,
  );
}

/// Score of one meal; key from [journalKey] (day|meal). Null when empty.
final mealScoreProvider = Provider.family<ScoreResult?, String>((ref, key) {
  final parts = key.split('|');
  final entries = ref.watch(entriesForDayProvider(parts[0]));
  return scoreMeal([
    for (final e in entries)
      if (e.meal.name == parts[1]) scoreItemOf(e),
  ]);
});

/// Score of a whole day (yyyy-MM-dd). Null when nothing is logged.
final dayScoreProvider = Provider.family<ScoreResult?, String>((ref, day) {
  final entries = ref.watch(entriesForDayProvider(day));
  final goal = ref.watch(targetsProvider)?.calories.toDouble();
  return scoreDay([for (final e in entries) scoreItemOf(e)], kcalGoal: goal);
});
