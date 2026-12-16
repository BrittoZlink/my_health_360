import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/storage.dart';
import '../../../core/units/interval.dart';
import 'gps_core.dart';

/// A finished run, cycle ride or vehicle trip.
class TrackedSession {
  const TrackedSession({
    required this.id,
    required this.mode,
    required this.start,
    required this.durationSec,
    required this.elapsedSec,
    required this.distanceM,
    required this.kcal,
    required this.maxSpeedKmh,
    required this.elevationGainM,
    required this.splits,
    this.hasRoute = false,
  });

  final String id;
  final TrackMode mode;
  final DateTime start;

  /// Moving time in seconds (paused time not included).
  final int durationSec;

  /// Wall-clock time from start to stop.
  final int elapsedSec;
  final double distanceM;
  final int kcal; // 0 for vehicles
  final double maxSpeedKmh;
  final double elevationGainM;
  final List<KmSplit> splits;
  final bool hasRoute;

  double get avgSpeedKmh => speedKmh(distanceM, durationSec);
  double? get avgPaceSecPerKm => paceSecPerKm(distanceM, durationSec);
  String get date => dayKey(start);

  Map<String, dynamic> toJson() => {
        'id': id,
        'mode': mode.id,
        'start': start.toIso8601String(),
        'dur': durationSec,
        'elapsed': elapsedSec,
        'dist': distanceM.round(),
        'kcal': kcal,
        'max': double.parse(maxSpeedKmh.toStringAsFixed(1)),
        'gain': elevationGainM.round(),
        'splits': splits.map((s) => s.toJson()).toList(),
        'route': hasRoute,
      };

  factory TrackedSession.fromJson(Map<String, dynamic> j) => TrackedSession(
        id: j['id'] as String,
        mode: TrackMode.fromId(j['mode'] as String),
        start: DateTime.parse(j['start'] as String),
        durationSec: (j['dur'] as num).toInt(),
        elapsedSec: (j['elapsed'] as num? ?? j['dur'] as num).toInt(),
        distanceM: (j['dist'] as num).toDouble(),
        kcal: (j['kcal'] as num? ?? 0).toInt(),
        maxSpeedKmh: (j['max'] as num? ?? 0).toDouble(),
        elevationGainM: (j['gain'] as num? ?? 0).toDouble(),
        splits: ((j['splits'] as List<dynamic>?) ?? const [])
            .map((e) => KmSplit.fromJson(e as Map<String, dynamic>))
            .toList(),
        hasRoute: j['route'] as bool? ?? false,
      );
}

/// Saved sessions. The summary list is small; each route is kept under its own
/// key (`track_route_<id>`) and only read when a session is opened.
class TrackedSessionsNotifier extends Notifier<List<TrackedSession>> {
  static const _listKey = 'tracked_sessions_v1';
  static String _routeKey(String id) => 'track_route_$id';

  late final JsonListStore _store;

  @override
  List<TrackedSession> build() {
    _store = JsonListStore(ref.read(sharedPrefsProvider), _listKey);
    final list = _store.read().map(TrackedSession.fromJson).toList()
      ..sort((a, b) => b.start.compareTo(a.start));
    return list;
  }

  Future<void> add(TrackedSession s, List<RoutePoint> route) async {
    final prefs = ref.read(sharedPrefsProvider);
    if (route.length >= 2) await prefs.setString(_routeKey(s.id), encodeRoute(route));
    state = [s, ...state];
    await _store.write(state.map((e) => e.toJson()).toList());
  }

  Future<void> remove(String id) async {
    state = state.where((e) => e.id != id).toList();
    await ref.read(sharedPrefsProvider).remove(_routeKey(id));
    await _store.write(state.map((e) => e.toJson()).toList());
  }

  List<RoutePoint> routeFor(String id) =>
      decodeRoute(ref.read(sharedPrefsProvider).getString(_routeKey(id)));
}

final trackedSessionsStoreProvider =
    NotifierProvider<TrackedSessionsNotifier, List<TrackedSession>>(TrackedSessionsNotifier.new);

/// All saved sessions, newest first. The dashboard charts from this.
final trackedSessionsProvider = Provider<List<TrackedSession>>(
  (ref) => ref.watch(trackedSessionsStoreProvider),
);

// ---- Settings ---------------------------------------------------------------

/// Speed alert for the vehicle modes, km/h (0 = off).
class SpeedAlertNotifier extends Notifier<int> {
  static const _key = 'track_speed_alert_v1';
  @override
  int build() => ref.read(sharedPrefsProvider).getInt(_key) ?? 0;

  Future<void> set(int kmh) async {
    state = kmh < 0 ? 0 : kmh;
    await ref.read(sharedPrefsProvider).setInt(_key, state);
  }
}

/// Seconds between GPS readings, for every mode.
class GpsIntervalNotifier extends Notifier<int> {
  static const key = 'track_gps_interval_v1';
  static const defaultSec = 2;

  @override
  int build() =>
      (ref.read(sharedPrefsProvider).getInt(key) ?? defaultSec).clamp(kMinIntervalSec, kMaxIntervalSec);

  Future<void> set(int sec) async {
    state = sec.clamp(kMinIntervalSec, kMaxIntervalSec);
    await ref.read(sharedPrefsProvider).setInt(key, state);
  }
}

final gpsIntervalProvider = NotifierProvider<GpsIntervalNotifier, int>(GpsIntervalNotifier.new);

final speedAlertProvider = NotifierProvider<SpeedAlertNotifier, int>(SpeedAlertNotifier.new);

/// Auto-pause when standing still (running / cycling).
class AutoPauseNotifier extends Notifier<bool> {
  static const _key = 'track_auto_pause_v1';
  @override
  bool build() => ref.read(sharedPrefsProvider).getBool(_key) ?? false;

  Future<void> set(bool v) async {
    state = v;
    await ref.read(sharedPrefsProvider).setBool(_key, v);
  }
}

final autoPauseProvider = NotifierProvider<AutoPauseNotifier, bool>(AutoPauseNotifier.new);

String sessionsToJsonForExport(List<TrackedSession> list) =>
    jsonEncode(list.map((e) => e.toJson()).toList());
