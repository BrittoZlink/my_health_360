import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_health_360/app.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('first launch shows splash then onboarding', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(AppRoot(prefs: prefs));

    expect(find.text('MY HEALTH 360'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('Track every meal'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
  });

  testWidgets('profile form validates and saves, then home shell shows', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(AppRoot(prefs: prefs));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Set up your profile'), findsOneWidget);

    // Submitting empty form shows validation errors.
    await tester.tap(find.text('Calculate my plan'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your name'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Asha');
    await tester.enterText(fields.at(1), '30');
    await tester.enterText(fields.at(2), '165');
    await tester.enterText(fields.at(3), '68');
    await tester.tap(find.text('Calculate my plan'));
    await tester.pumpAndSettle();

    expect(find.textContaining('your plan is ready'), findsOneWidget);
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Asha'), findsWidgets);
    expect(find.text('Diary'), findsOneWidget);

    // Diary tab opens.
    await tester.tap(find.text('Diary'));
    await tester.pumpAndSettle();
    expect(find.text('Food diary'), findsOneWidget);
    expect(find.text('Breakfast  -  0 kcal'), findsOneWidget);
  });

  testWidgets('Hindi language shows translated text', (tester) async {
    SharedPreferences.setMockInitialValues({'language_v1': 'hi'});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(AppRoot(prefs: prefs));
    expect(find.text('माय हेल्थ 360'), findsOneWidget);
    expect(find.text('MY HEALTH 360'), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('छोड़ें'), findsOneWidget); // Skip
  });
}
