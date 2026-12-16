import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_health_360/core/storage/storage.dart';
import 'package:my_health_360/core/widgets/interval_tile.dart';
import 'package:my_health_360/features/activity/gps/gps_core.dart';
import 'package:my_health_360/features/activity/gps/tracking_models.dart';
import 'package:my_health_360/features/activity/steps/step_notification.dart';
import 'package:my_health_360/features/activity/ui/tracker_screen.dart';
import 'package:my_health_360/features/activity/ui/tracking_settings_tiles.dart';
import 'package:my_health_360/features/dashboard_reports/report_data.dart';
import 'package:my_health_360/features/dashboard_reports/ui/progress_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _show(WidgetTester t, Widget child, {double textScale = 1}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(
    overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
    child: MaterialApp(
      builder: (context, c) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: c!),
      home: child,
    ),
  ));
  await t.pumpAndSettle();
}

TrackedSession _session(TrackMode m, double metres) => TrackedSession(
    id: m.id, mode: m, start: DateTime(2026, 12, 17, 9), durationSec: 600, elapsedSec: 600,
    distanceM: metres, kcal: 0, maxSpeedKmh: 0, elevationGainM: 0, splits: const []);

void main() {
  for (final scale in [1.0, 1.5]) {
    testWidgets('Progress tabs stay on one line on a small phone (text x$scale)', (t) async {
      t.view.physicalSize = const Size(320, 900);
      await _show(t, const ProgressScreen(), textScale: scale);
      final oneLine = t.getSize(find.text('Day')).height;
      for (final label in ['Week', 'Month', '3 months']) {
        expect(t.getSize(find.text(label)).height, oneLine, reason: label);
      }
      expect(find.byIcon(Icons.check), findsNothing);
    });
  }

  testWidgets('all six modes are listed', (t) async {
    t.view.physicalSize = const Size(400, 1600);
    await _show(t, const ActivityTrackerScreen());
    for (final m in TrackMode.values) {
      expect(find.text(m.label), findsOneWidget);
    }
  });

  testWidgets('interval dialog takes any number from 1 and rejects others', (t) async {
    t.view.physicalSize = const Size(400, 900);
    var value = 10;
    await _show(
        t,
        Scaffold(
            body: StatefulBuilder(
                builder: (_, set) => IntervalTile(
                    icon: Icons.timer,
                    title: 'Read GPS every',
                    value: value,
                    presets: const [1, 5],
                    warnAbove: 30,
                    warning: 'Too slow',
                    onChanged: (v) => set(() => value = v)))));
    Future<void> type(String s) async {
      await t.enterText(find.byType(TextField), s);
      await t.pump();
    }

    bool canSave() => t.widget<TextButton>(find.widgetWithText(TextButton, 'Save')).onPressed != null;

    await t.tap(find.text('10 seconds'));
    await t.pumpAndSettle();
    await type('0');
    expect(canSave(), isFalse);
    await type('');
    expect(canSave(), isFalse);
    await type('45');
    expect(find.text('Too slow'), findsOneWidget);
    expect(canSave(), isTrue);
    await type('7');
    expect(find.text('Too slow'), findsNothing);
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(value, 7);

    await t.tap(find.text('7 seconds'));
    await t.pumpAndSettle();
    await t.tap(find.text('1 s'));
    await t.pump();
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.text('1 second'), findsOneWidget);
  });

  testWidgets('steps notification switch follows the Android setting', (t) async {
    t.view.physicalSize = const Size(400, 900);
    var visible = true;
    final calls = <String>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(StepNotification.channel,
        (call) async {
      calls.add(call.method);
      expect((call.arguments as Map)['channelId'], 'step_counter');
      return call.method == 'isVisible' ? visible : true;
    });
    addTearDown(() =>
        t.binding.defaultBinaryMessenger.setMockMethodCallHandler(StepNotification.channel, null));

    await _show(t, const Scaffold(body: StepNotificationTile()));
    expect(t.widget<Switch>(find.byType(Switch)).value, isTrue);

    await t.tap(find.byType(Switch));
    await t.pumpAndSettle();
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(calls, isNot(contains('openSettings')));

    await t.tap(find.byType(Switch));
    await t.pumpAndSettle();
    await t.tap(find.text('Open settings'));
    await t.pumpAndSettle();
    expect(calls, contains('openSettings'));

    visible = false; // turned off in Android, then back to the app
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    await t.pumpAndSettle(const Duration(seconds: 1));
    expect(t.widget<Switch>(find.byType(Switch)).value, isFalse);
    expect(find.text('Hidden. Steps are still being counted.'), findsOneWidget);
  });

  test('ride km are kept apart from run and cycle km', () {
    final s = buildDayStats(
        ReportInputs(sessions: [
          _session(TrackMode.running, 3000),
          _session(TrackMode.cycling, 7000),
          _session(TrackMode.train, 120000),
          _session(TrackMode.twoWheeler, 5000),
        ]),
        days: 1,
        end: DateTime(2026, 12, 17));
    expect(s.single.trackedKm, 10);
    expect(s.single.rideKm, 125);
  });
}
