import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/storage.dart';

/// One saved camera heart-rate reading (a wellness estimate, not a medical value).
class HeartRateReading {
  const HeartRateReading({
    required this.id,
    required this.time,
    required this.bpm,
    required this.confidence,
    this.resting = true,
  });

  final String id;
  final DateTime time;
  final int bpm;

  /// 0..1 signal quality of the measurement.
  final double confidence;

  /// The user said they had been resting for a few minutes.
  final bool resting;

  Map<String, dynamic> toJson() => {
        'id': id,
        'time': time.toIso8601String(),
        'bpm': bpm,
        'confidence': confidence,
        'resting': resting,
      };

  factory HeartRateReading.fromJson(Map<String, dynamic> j) => HeartRateReading(
        id: j['id'] as String,
        time: DateTime.parse(j['time'] as String),
        bpm: (j['bpm'] as num).toInt(),
        confidence: (j['confidence'] as num? ?? 0).toDouble(),
        resting: j['resting'] as bool? ?? true,
      );
}

class HeartRateNotifier extends Notifier<List<HeartRateReading>> {
  late final JsonListStore _store;
  static const _disclaimerKey = 'heart_rate_disclaimer_ok_v1';

  @override
  List<HeartRateReading> build() {
    _store = JsonListStore(ref.read(sharedPrefsProvider), 'heart_rate_v1');
    final list = _store.read().map(HeartRateReading.fromJson).toList()
      ..sort((a, b) => a.time.compareTo(b.time));
    return list;
  }

  Future<void> _persist() => _store.write(state.map((e) => e.toJson()).toList());

  Future<void> add({required int bpm, required double confidence, bool resting = true}) async {
    final r = HeartRateReading(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      time: DateTime.now(),
      bpm: bpm,
      confidence: confidence,
      resting: resting,
    );
    state = [...state, r];
    await _persist();
  }

  Future<void> remove(String id) async {
    state = state.where((e) => e.id != id).toList();
    await _persist();
  }

  bool get disclaimerAccepted =>
      ref.read(sharedPrefsProvider).getBool(_disclaimerKey) ?? false;

  Future<void> acceptDisclaimer() =>
      ref.read(sharedPrefsProvider).setBool(_disclaimerKey, true);
}

/// Saved readings, oldest first. Used by the heart-rate screens and the dashboard.
final heartRateReadingsProvider =
    NotifierProvider<HeartRateNotifier, List<HeartRateReading>>(HeartRateNotifier.new);

/// Average of the resting readings of the last [days] days, or null if none.
final restingHeartRateProvider = Provider.family<double?, int>((ref, days) {
  final since = DateTime.now().subtract(Duration(days: days));
  final r = ref
      .watch(heartRateReadingsProvider)
      .where((e) => e.resting && e.time.isAfter(since) && e.confidence >= 0.5)
      .toList();
  if (r.isEmpty) return null;
  return r.fold<int>(0, (s, e) => s + e.bpm) / r.length;
});
