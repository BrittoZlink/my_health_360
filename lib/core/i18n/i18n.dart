import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/storage.dart';
import 'hindi.dart';

enum AppLang {
  en('English', Locale('en')),
  hi('हिन्दी', Locale('hi'));

  const AppLang(this.label, this.locale);
  final String label;
  final Locale locale;
}

class LanguageNotifier extends Notifier<AppLang> {
  static const _key = 'language_v1';

  @override
  AppLang build() {
    final v = ref.read(sharedPrefsProvider).getString(_key);
    return AppLang.values.firstWhere((l) => l.name == v, orElse: () => AppLang.en);
  }

  Future<void> set(AppLang lang) async {
    state = lang;
    await ref.read(sharedPrefsProvider).setString(_key, lang.name);
  }
}

final languageProvider = NotifierProvider<LanguageNotifier, AppLang>(LanguageNotifier.new);

/// Translates a text written in English. Looking the locale up through the
/// context makes the widget rebuild when the language changes.
extension TrContext on BuildContext {
  String tr(String en) => translate(Localizations.localeOf(this).languageCode, en);
}

/// The lookup itself (also used by tests).
String translate(String languageCode, String en) =>
    languageCode == 'hi' ? (kHindi[en] ?? en) : en;
