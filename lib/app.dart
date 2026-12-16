import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/i18n/i18n.dart';
import 'core/storage/storage.dart';
import 'core/theme/app_theme.dart';
import 'features/onboarding_profile/profile_state.dart';
import 'features/onboarding_profile/ui/splash_screen.dart';

/// Owns the ProviderScope so the whole app can be restarted (used by "Reset all data").
class AppRoot extends StatefulWidget {
  const AppRoot({super.key, required this.prefs});
  final SharedPreferences prefs;

  static void restart(BuildContext context) =>
      context.findAncestorStateOfType<_AppRootState>()?._restart();

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  Key _key = UniqueKey();

  void _restart() => setState(() => _key = UniqueKey());

  @override
  Widget build(BuildContext context) => ProviderScope(
        key: _key,
        overrides: [sharedPrefsProvider.overrideWithValue(widget.prefs)],
        child: const MyHealthApp(),
      );
}

class MyHealthApp extends ConsumerWidget {
  const MyHealthApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp(
        title: 'My Health 360',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ref.watch(themeModeProvider),
        locale: ref.watch(languageProvider).locale,
        supportedLocales: [for (final l in AppLang.values) l.locale],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const SplashScreen(),
      );
}
