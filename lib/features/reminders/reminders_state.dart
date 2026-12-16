import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/storage.dart';
import 'reminder_logic.dart';
import 'reminder_service.dart';

/// Reminder settings, saved in preferences. Every change also reschedules the
/// notifications.
class RemindersNotifier extends Notifier<ReminderConfig> {
  static const _key = 'reminders_v1';

  @override
  ReminderConfig build() {
    final raw = ref.read(sharedPrefsProvider).getString(_key);
    if (raw == null) return const ReminderConfig();
    try {
      return ReminderConfig.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const ReminderConfig();
    }
  }

  Future<void> _apply(ReminderConfig next) async {
    state = next;
    await ref.read(sharedPrefsProvider).setString(_key, jsonEncode(next.toJson()));
    // Asking here (not at app start) means the prompt appears when the user
    // switches something on and understands why.
    if (next.active) await ReminderService.requestPermission();
    await ReminderService.rescheduleAll(next);
  }

  Future<void> update(ReminderConfig Function(ReminderConfig c) change) =>
      _apply(change(state));

  /// Master switch. Pausing keeps every setting and only stops the alarms.
  Future<void> setAllPaused(bool paused) => _apply(state.copyWith(allPaused: paused));

  Future<void> addCustom({required String title, required int minute, Set<int> days = const {}}) async {
    final slot = nextCustomSlot(state.custom);
    if (slot == null) return;
    await _apply(state.copyWith(custom: [
      ...state.custom,
      CustomReminder(slot: slot, title: title, minute: minute, days: days),
    ]));
  }

  Future<void> updateCustom(CustomReminder r) => _apply(state.copyWith(
        custom: [for (final e in state.custom) e.slot == r.slot ? r : e],
      ));

  Future<void> removeCustom(int slot) =>
      _apply(state.copyWith(custom: state.custom.where((e) => e.slot != slot).toList()));

  /// Call at app start (after [ReminderService.init]) to restore the schedule,
  /// for example after a phone restart or an app update.
  Future<void> rescheduleAll() => ReminderService.rescheduleAll(state);
}

final remindersProvider =
    NotifierProvider<RemindersNotifier, ReminderConfig>(RemindersNotifier.new);
