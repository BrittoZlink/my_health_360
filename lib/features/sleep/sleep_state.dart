import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/storage.dart';

class SleepEntry {
  const SleepEntry({
    required this.id,
    required this.date,
    required this.bedtime,
    required this.wake,
    required this.quality,
  });
  final String id;
  final String date; // the day you woke up
  final DateTime bedtime;
  final DateTime wake;
  final int quality; // 1-5

  int get minutes => wake.difference(bedtime).inMinutes;

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'bedtime': bedtime.toIso8601String(),
        'wake': wake.toIso8601String(),
        'quality': quality,
      };

  factory SleepEntry.fromJson(Map<String, dynamic> j) => SleepEntry(
        id: j['id'] as String,
        date: j['date'] as String,
        bedtime: DateTime.parse(j['bedtime'] as String),
        wake: DateTime.parse(j['wake'] as String),
        quality: (j['quality'] as num).toInt(),
      );
}

class SleepNotifier extends Notifier<List<SleepEntry>> {
  late final JsonListStore _store;

  @override
  List<SleepEntry> build() {
    _store = JsonListStore(ref.read(sharedPrefsProvider), 'sleep_v1');
    return _store.read().map(SleepEntry.fromJson).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  /// Builds an entry from clock times: if the bedtime clock time is later than
  /// the wake time, the bedtime is on the previous day. One entry per wake day.
  Future<void> add({
    required DateTime wakeDay,
    required int bedHour,
    required int bedMinute,
    required int wakeHour,
    required int wakeMinute,
    required int quality,
  }) async {
    final wake = DateTime(wakeDay.year, wakeDay.month, wakeDay.day, wakeHour, wakeMinute);
    var bed = DateTime(wakeDay.year, wakeDay.month, wakeDay.day, bedHour, bedMinute);
    if (!bed.isBefore(wake)) bed = bed.subtract(const Duration(days: 1));
    final k = dayKey(wakeDay);
    state = [
      ...state.where((e) => e.date != k),
      SleepEntry(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        date: k,
        bedtime: bed,
        wake: wake,
        quality: quality,
      ),
    ]..sort((a, b) => a.date.compareTo(b.date));
    await _store.write(state.map((e) => e.toJson()).toList());
  }

  Future<void> remove(String id) async {
    state = state.where((e) => e.id != id).toList();
    await _store.write(state.map((e) => e.toJson()).toList());
  }
}

final sleepProvider = NotifierProvider<SleepNotifier, List<SleepEntry>>(SleepNotifier.new);

/// Most recent sleep entry, or null.
final lastSleepProvider = Provider<SleepEntry?>((ref) {
  final l = ref.watch(sleepProvider);
  return l.isEmpty ? null : l.last;
});
