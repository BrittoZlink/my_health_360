// Renders the main screens with sample data and saves PNG files.
// Run:  flutter test tool/screenshots_test.dart --dart-define=SHOT_DIR=<folder>
// Not part of the normal test run (it is outside test/).
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:my_health_360/core/theme/app_theme.dart';
import 'package:my_health_360/features/onboarding_profile/ui/splash_screen.dart';
import 'package:my_health_360/core/storage/storage.dart';
import 'package:my_health_360/core/health/health_calc.dart';
import 'package:my_health_360/features/activity/activity_state.dart';
import 'package:my_health_360/features/activity/ui/activity_screen.dart';
import 'package:my_health_360/features/activity/ui/tracker_screen.dart';
import 'package:my_health_360/features/activity/ui/workout_timer_screen.dart';
import 'package:my_health_360/features/body/body_state.dart';
import 'package:my_health_360/features/body/ui/weight_screen.dart';
import 'package:my_health_360/features/nutrition/data/indian_foods.dart';
import 'package:my_health_360/features/nutrition/nutrition_state.dart';
import 'package:my_health_360/features/nutrition/ui/add_food_screen.dart';
import 'package:my_health_360/features/nutrition/ui/quick_log_screen.dart';
import 'package:my_health_360/features/nutrition/ui/recipes_screen.dart';
import 'package:my_health_360/features/nutrition/ui/water_screen.dart';
import 'package:my_health_360/features/onboarding_profile/profile_state.dart';
import 'package:my_health_360/features/onboarding_profile/ui/onboarding_screen.dart';
import 'package:my_health_360/features/onboarding_profile/ui/profile_form_screen.dart';
import 'package:my_health_360/features/reminders/ui/reminders_screen.dart';
import 'package:my_health_360/features/settings/settings_screen.dart';
import 'package:my_health_360/features/sleep/sleep_state.dart';
import 'package:my_health_360/features/sleep/ui/sleep_screen.dart';
import 'package:my_health_360/features/vitals/ui/heart_rate_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _outDir = String.fromEnvironment('SHOT_DIR');
const _sdkFonts = String.fromEnvironment('FONT_DIR');

Future<void> _loadFont(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    final bytes = File('$_sdkFonts/$f').readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(Uint8List.fromList(bytes).buffer)));
  }
  await loader.load();
}

FoodItem _food(String part) =>
    kIndianFoods.firstWhere((f) => f.name.toLowerCase().contains(part.toLowerCase()));

void main() {
  testWidgets('screenshots', (tester) async {
    expect(_outDir, isNotEmpty, reason: 'pass --dart-define=SHOT_DIR=...');
    Directory(_outDir).createSync(recursive: true);
    await _loadFont('Roboto', ['roboto-regular.ttf', 'roboto-medium.ttf', 'roboto-bold.ttf', 'roboto-light.ttf', 'roboto-black.ttf']);
    await _loadFont('MaterialIcons', ['materialicons-regular.otf']);

    tester.view.physicalSize = const Size(780, 1688); // 390 x 844 dp at 2x
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    // flutter test draws shadows as solid black; draw real ones.
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
    // Phones are in touch mode: no keyboard focus rings on buttons.
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTouch;

    // ---- sample data --------------------------------------------------
    final today = dateOnly(DateTime.now());
    final steps = <String, int>{
      for (var i = 0; i < 14; i++)
        dayKey(today.subtract(Duration(days: i))): 4200 + (i * 937) % 6500,
    };
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({
      'steps_history_v1': jsonEncode(steps),
      'steps_enabled_v1': false,
    });
    final prefs = await SharedPreferences.getInstance();
    final seed = ProviderContainer(overrides: [sharedPrefsProvider.overrideWithValue(prefs)]);
    await seed.read(profileProvider.notifier).save(const UserProfile(
          name: 'Asha',
          age: 29,
          gender: Gender.female,
          heightCm: 162,
          weightKg: 68,
          goalWeightKg: 60,
          activity: ActivityLevel.light,
          goal: Goal.lose,
          diet: DietType.veg,
        ));
    var n = 0;
    Future<void> eat(DateTime day, MealType meal, String part, [double qty = 1]) async {
      final f = _food(part);
      await seed.read(foodLogProvider.notifier).add(FoodEntry(
            id: 'e${n++}',
            date: dayKey(day),
            meal: meal,
            foodId: f.id,
            name: f.name,
            serving: f.serving,
            qty: qty,
            kcal: f.kcal,
            protein: f.protein,
            carbs: f.carbs,
            fat: f.fat,
            fibre: f.fibre,
          ));
    }

    for (var d = 0; d < 9; d++) {
      final day = today.subtract(Duration(days: d));
      await eat(day, MealType.breakfast, 'idli', 3);
      await eat(day, MealType.breakfast, 'sambar');
      await eat(day, MealType.lunch, 'dal');
      await eat(day, MealType.lunch, 'chapati', 2);
      await eat(day, MealType.snack, 'banana');
      await eat(day, MealType.dinner, 'dosa');
      await eat(day, MealType.dinner, 'chutney');
      await seed.read(waterProvider.notifier).add(day, 1200 + d * 150);
      await seed.read(sleepProvider.notifier).add(
          wakeDay: day, bedHour: 22, bedMinute: 45, wakeHour: 6, wakeMinute: 15 + d, quality: 4);
      await seed.read(weightProvider.notifier).add(day, 68.0 + d * 0.18);
      if (d % 2 == 0) {
        await seed
            .read(workoutsProvider.notifier)
            .add(day: day, typeId: 'walk_fast', minutes: 35, kcal: 180);
      }
    }
    seed.dispose();

    // ---- helpers ---------------------------------------------------------
    final boundary = GlobalKey();
    // Same as MyHealthApp, except that the few theme text styles that have no
    // font family get 'Roboto' (under flutter test they would be drawn as boxes).
    ThemeData withFont(ThemeData t) => t.copyWith(
          textTheme: t.textTheme.apply(fontFamily: 'Roboto'),
          appBarTheme: t.appBarTheme.copyWith(
              titleTextStyle: t.appBarTheme.titleTextStyle?.copyWith(fontFamily: 'Roboto')),
          filledButtonTheme: FilledButtonThemeData(
              style: t.filledButtonTheme.style?.copyWith(
                  textStyle: const WidgetStatePropertyAll(TextStyle(
                      fontFamily: 'Roboto', fontSize: 16, fontWeight: FontWeight.w600)))),
        );
    await tester.pumpWidget(RepaintBoundary(
      key: boundary,
      child: ProviderScope(
        overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: withFont(AppTheme.light()),
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const SplashScreen(),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.runAsync(() => precacheImage(
        const AssetImage('assets/logo/logo_icon.png'), tester.element(find.byType(Scaffold).first)));
    await tester.pump();

    var shotNo = 0;
    Future<void> shot(String name) async {
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.runAsync(() async {
        final ro = boundary.currentContext!.findRenderObject() as RenderRepaintBoundary;
        final image = await ro.toImage(pixelRatio: 2.0);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        shotNo++;
        final file = File('$_outDir/${shotNo.toString().padLeft(2, '0')}_$name.png');
        file.writeAsBytesSync(data!.buffer.asUint8List());
      });
    }

    NavigatorState nav() => tester.state<NavigatorState>(find.byType(Navigator).first);
    Future<void> open(String name, Widget screen) async {
      nav().push(MaterialPageRoute<void>(builder: (_) => screen));
      await tester.pump(const Duration(milliseconds: 500));
      await shot(name);
      nav().pop();
      await tester.pump(const Duration(milliseconds: 500));
    }

    // Splash
    await shot('splash');
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 600));

    // Tabs
    await shot('home');
    for (final tab in ['Diary', 'Track', 'Progress', 'Profile']) {
      await tester.tap(find.text(tab).last);
      await tester.pump(const Duration(milliseconds: 500));
      await shot(tab.toLowerCase());
      if (tab == 'Progress') {
        await tester.tap(find.text('Day'));
        await tester.pump(const Duration(milliseconds: 500));
        await shot('progress_day');
      }
    }
    await tester.tap(find.text('Home').last);
    await tester.pump(const Duration(milliseconds: 500));

    // Other screens
    await open('add_food', AddFoodScreen(meal: MealType.lunch, day: today));
    await open('quick_log', QuickLogScreen(meal: MealType.lunch, day: today));
    await open('recipes', const RecipesScreen());
    await open('water', const WaterScreen());
    await open('steps_activity', const ActivityScreen());
    await open('workout_timer', const WorkoutTimerScreen());
    await open('run_cycle_ride', const ActivityTrackerScreen());
    await open('weight', const WeightScreen());
    await open('sleep', const SleepScreen());
    await open('heart_rate', const HeartRateScreen());
    await open('reminders', const RemindersScreen());
    await open('settings', const SettingsScreen());
    await open('profile_form', const ProfileFormScreen());
    await open('onboarding', const OnboardingScreen());
  });
}
