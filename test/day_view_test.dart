import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_health_360/core/storage/storage.dart';
import 'package:my_health_360/features/dashboard_reports/ui/progress_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Day tab opens on today and moves between days', (tester) async {
    final today = dateOnly(DateTime.now());
    final yesterday = today.subtract(const Duration(days: 1));
    SharedPreferences.setMockInitialValues({
      // 1500 ml of water yesterday only
      'water_v1': '{"${dayKey(yesterday)}": 1500}',
    });
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final container =
        ProviderContainer(overrides: [sharedPrefsProvider.overrideWithValue(prefs)]);
    addTearDown(container.dispose);

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: ProgressScreen()),
    ));
    await tester.pumpAndSettle();

    // The range tabs are still there, plus the new Day tab.
    for (final t in ['Week', 'Month', '3 months', 'Day']) {
      expect(find.text(t), findsOneWidget);
    }

    await tester.tap(find.text('Day'));
    await tester.pumpAndSettle();
    expect(find.text('Today'), findsOneWidget);
    expect(find.text(DateFormat('EEEE, d MMMM yyyy').format(today)), findsOneWidget);
    expect(find.text('Nothing was logged on this day.'), findsOneWidget);
    // Cannot go past today.
    expect(
        tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.chevron_right)).onPressed,
        isNull);

    await tester.tap(find.widgetWithIcon(IconButton, Icons.chevron_left));
    await tester.pumpAndSettle();
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.text('Nothing was logged on this day.'), findsNothing);
    expect(find.textContaining('1500 /'), findsOneWidget);

    await tester.tap(find.text('Back to today'));
    await tester.pumpAndSettle();
    expect(find.text('Today'), findsOneWidget);

    // The date picker opens from the date.
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
  });
}
