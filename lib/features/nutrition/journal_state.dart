import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/storage.dart';
import 'nutrition_state.dart';

/// A note and a mood for one meal of one day.
class JournalEntry {
  const JournalEntry({
    required this.date,
    required this.meal,
    this.note = '',
    this.mood = 0,
  });

  final String date; // yyyy-MM-dd
  final MealType meal;
  final String note;

  /// 1 (awful) to 5 (great); 0 = not set.
  final int mood;

  bool get isEmpty => note.trim().isEmpty && mood == 0;

  Map<String, dynamic> toJson() =>
      {'date': date, 'meal': meal.name, 'note': note, 'mood': mood};

  factory JournalEntry.fromJson(Map<String, dynamic> j) => JournalEntry(
        date: j['date'] as String,
        meal: MealType.values.byName(j['meal'] as String),
        note: j['note'] as String? ?? '',
        mood: (j['mood'] as num? ?? 0).toInt(),
      );
}

String journalKey(String date, MealType meal) => '$date|${meal.name}';

class MealJournalNotifier extends Notifier<List<JournalEntry>> {
  late final JsonListStore _store;

  @override
  List<JournalEntry> build() {
    _store = JsonListStore(ref.read(sharedPrefsProvider), 'meal_journal_v1');
    final out = <JournalEntry>[];
    for (final j in _store.read()) {
      try {
        out.add(JournalEntry.fromJson(j));
      } catch (_) {}
    }
    return out;
  }

  /// Saves the note / mood of a meal; an empty entry removes it.
  Future<void> save(DateTime day, MealType meal, {required String note, required int mood}) async {
    final key = dayKey(day);
    final rest = state.where((e) => !(e.date == key && e.meal == meal)).toList();
    final entry = JournalEntry(date: key, meal: meal, note: note.trim(), mood: mood);
    state = entry.isEmpty ? rest : [...rest, entry];
    await _store.write(state.map((e) => e.toJson()).toList());
  }
}

final mealJournalProvider =
    NotifierProvider<MealJournalNotifier, List<JournalEntry>>(MealJournalNotifier.new);

/// The journal entry of one meal, key from [journalKey].
final journalForMealProvider = Provider.family<JournalEntry?, String>((ref, key) {
  for (final e in ref.watch(mealJournalProvider)) {
    if (journalKey(e.date, e.meal) == key) return e;
  }
  return null;
});
