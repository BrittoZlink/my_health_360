import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Overridden in main() with the real instance.
final sharedPrefsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPrefsProvider must be overridden'),
);

/// Small helper that persists a list of JSON maps under one key.
class JsonListStore {
  JsonListStore(this.prefs, this.key);
  final SharedPreferences prefs;
  final String key;

  List<Map<String, dynamic>> read() {
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  Future<void> write(List<Map<String, dynamic>> items) =>
      prefs.setString(key, jsonEncode(items));
}

final _dayFmt = DateFormat('yyyy-MM-dd');

String dayKey(DateTime d) => _dayFmt.format(d);

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String friendlyDay(DateTime d) {
  final today = dateOnly(DateTime.now());
  final diff = dateOnly(d).difference(today).inDays;
  if (diff == 0) return 'Today';
  if (diff == -1) return 'Yesterday';
  if (diff == 1) return 'Tomorrow';
  return DateFormat('EEE, d MMM').format(d);
}
