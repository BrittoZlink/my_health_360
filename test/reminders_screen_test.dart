import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_health_360/core/storage/storage.dart';
import 'package:my_health_360/features/reminders/reminders_state.dart';
import 'package:my_health_360/features/reminders/ui/reminders_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('master switch pauses and resumes all reminders', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(900, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
        overrides: [sharedPrefsProvider.overrideWithValue(prefs)]);
    addTearDown(container.dispose);

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: RemindersScreen()),
    ));
    await tester.pumpAndSettle();

    expect(container.read(remindersProvider).allPaused, isFalse);
    expect(find.textContaining('Switch on the reminders you want'), findsOneWidget);

    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(container.read(remindersProvider).allPaused, isTrue);
    expect(find.textContaining('Paused. Nothing will ring'), findsOneWidget);

    // While paused, the individual switches cannot be changed.
    await tester.tap(find.text('Breakfast'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(container.read(remindersProvider).breakfast.enabled, isFalse);

    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(container.read(remindersProvider).allPaused, isFalse);
  });
}
