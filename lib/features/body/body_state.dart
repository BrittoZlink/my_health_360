import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/storage.dart';
import '../onboarding_profile/profile_state.dart';

class WeightEntry {
  const WeightEntry({
    required this.id,
    required this.date,
    required this.kg,
    this.waist,
    this.chest,
    this.hip,
  });
  final String id;
  final String date; // yyyy-MM-dd
  final double kg;
  final double? waist;
  final double? chest;
  final double? hip;

  Map<String, dynamic> toJson() =>
      {'id': id, 'date': date, 'kg': kg, 'waist': waist, 'chest': chest, 'hip': hip};

  factory WeightEntry.fromJson(Map<String, dynamic> j) => WeightEntry(
        id: j['id'] as String,
        date: j['date'] as String,
        kg: (j['kg'] as num).toDouble(),
        waist: (j['waist'] as num?)?.toDouble(),
        chest: (j['chest'] as num?)?.toDouble(),
        hip: (j['hip'] as num?)?.toDouble(),
      );
}

class WeightNotifier extends Notifier<List<WeightEntry>> {
  late final JsonListStore _store;

  @override
  List<WeightEntry> build() {
    _store = JsonListStore(ref.read(sharedPrefsProvider), 'weight_v1');
    final list = _store.read().map(WeightEntry.fromJson).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  Future<void> _persist() => _store.write(state.map((e) => e.toJson()).toList());

  /// One entry per day: logging again on the same day replaces the earlier one.
  Future<void> add(DateTime day, double kg, {double? waist, double? chest, double? hip}) async {
    final k = dayKey(day);
    final next = state.where((e) => e.date != k).toList()
      ..add(WeightEntry(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        date: k,
        kg: kg,
        waist: waist,
        chest: chest,
        hip: hip,
      ))
      ..sort((a, b) => a.date.compareTo(b.date));
    state = next;
    await _persist();
    // Keep calorie/water targets in step with the latest weight.
    if (next.last.date == k) {
      await ref.read(profileProvider.notifier).updateWeight(kg);
    }
  }

  Future<void> remove(String id) async {
    state = state.where((e) => e.id != id).toList();
    await _persist();
  }
}

final weightProvider =
    NotifierProvider<WeightNotifier, List<WeightEntry>>(WeightNotifier.new);
