import 'package:material_ui/material_ui.dart';

class AppColors {
  AppColors._();
  static const emerald = Color(0xFF10DC96);
  static const cyan = Color(0xFF00BEFF);
  static const blue = Color(0xFF4A8BFF);
  static const navy = Color(0xFF0A0D1C);
  static const navySoft = Color(0xFF1E2642);
  static const protein = Color(0xFF4A8BFF);
  static const carbs = Color(0xFFFFB020);
  static const fat = Color(0xFFFF6B8A);
  static const fibre = Color(0xFF10DC96);
  static const water = Color(0xFF00BEFF);
  static const sleep = Color(0xFF7A5AFF);
  static const steps = Color(0xFF10DC96);
}

class AppTheme {
  AppTheme._();

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final dark = b == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.cyan,
      brightness: b,
      primary: dark ? AppColors.emerald : const Color(0xFF0A9E6E),
      secondary: AppColors.cyan,
      surface: dark ? const Color(0xFF111629) : Colors.white,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: dark ? AppColors.navy : const Color(0xFFF4F7FB),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: dark ? Colors.white : const Color(0xFF10203F),
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: dark ? Colors.white : const Color(0xFF10203F),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: dark ? const Color(0xFF151B33) : Colors.white,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: dark ? const Color(0xFF232B4A) : const Color(0xFFE6ECF4)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? const Color(0xFF151B33) : Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: dark ? const Color(0xFF232B4A) : const Color(0xFFD9E2EE)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: dark ? const Color(0xFF232B4A) : const Color(0xFFD9E2EE)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: dark ? const Color(0xFF0F1428) : Colors.white,
        indicatorColor: scheme.primary.withValues(alpha: 0.18),
      ),
    );
  }
}
