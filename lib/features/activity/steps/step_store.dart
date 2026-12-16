import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/storage.dart' show dayKey;
import '../../../core/units/interval.dart';

/// Turns the phone's cumulative step counter into per-day steps and saves them.
///
/// The Android sensor returns the steps walked since the last reboot and keeps
/// counting in hardware while no app runs. Every reading is compared with the
/// previous reading, and the difference is added to the day of the reading. So
/// steps walked while the app was closed are picked up on the next reading
/// instead of being lost.
///
/// The same store is used by the UI isolate and the background service isolate,
/// so every operation reloads the preferences first.
class StepStore {
  StepStore(this.prefs);
  final SharedPreferences prefs;

  static const lastKey = 'steps_last_counter_v2';
  static const histKey = 'steps_history_v1'; // {"yyyy-MM-dd": steps}
  static const enabledKey = 'steps_enabled_v1';
  static const bootKey = 'steps_boot_v1';
  static const intervalKey = 'steps_interval_v1';
  static const notifAskedKey = 'steps_notif_asked_v1';
  static const defaultIntervalSec = 10;

  bool get enabled => prefs.getBool(enabledKey) ?? true;
  bool get startOnBoot => prefs.getBool(bootKey) ?? true;

  /// Seconds between two saves of the step count.
  int get intervalSec =>
      (prefs.getInt(intervalKey) ?? defaultIntervalSec).clamp(kMinIntervalSec, kMaxIntervalSec);

  Future<void> setIntervalSec(int sec) =>
      prefs.setInt(intervalKey, sec.clamp(kMinIntervalSec, kMaxIntervalSec));

  /// The notification permission was asked for once; do not ask at every start.
  bool get notificationAsked => prefs.getBool(notifAskedKey) ?? false;
  Future<void> setNotificationAsked() => prefs.setBool(notifAskedKey, true);

  Future<void> reload() => prefs.reload();

  Map<String, int> history() {
    final raw = prefs.getString(histKey);
    if (raw == null) return {};
    try {
      return (jsonDecode(raw) as Map<String, dynamic>)
          .map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return {};
    }
  }

  int stepsFor(DateTime day) => history()[dayKey(day)] ?? 0;

  /// Start or stop counting. Starting again forgets the last reading, so the
  /// steps walked while counting was off are not added.
  Future<void> setEnabled(bool value) async {
    await prefs.setBool(enabledKey, value);
    await prefs.remove(lastKey);
  }

  Future<void> setStartOnBoot(bool value) => prefs.setBool(bootKey, value);

  /// Handles one sensor reading ([counter] = steps since boot) and returns the
  /// step total of [now]'s day.
  Future<int> onSensor(int counter, DateTime now) async {
    await prefs.reload();
    final hist = history();
    final today = dayKey(now);
    if (!enabled) return hist[today] ?? 0;

    final last = prefs.getInt(lastKey);
    int delta;
    if (last == null) {
      delta = 0; // first reading: nothing to compare with yet
    } else if (counter >= last) {
      delta = counter - last;
    } else {
      delta = counter; // the phone rebooted, the counter restarted from 0
    }
    await prefs.setInt(lastKey, counter);
    if (delta > 0) {
      hist[today] = (hist[today] ?? 0) + delta;
      await prefs.setString(histKey, jsonEncode(_trim(hist)));
    }
    return hist[today] ?? 0;
  }

  /// Keeps about a year of history.
  Map<String, int> _trim(Map<String, int> h) {
    if (h.length <= 400) return h;
    final keys = h.keys.toList()..sort();
    for (final k in keys.take(h.length - 400)) {
      h.remove(k);
    }
    return h;
  }
}
