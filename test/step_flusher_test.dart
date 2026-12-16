import 'package:flutter_test/flutter_test.dart';
import 'package:my_health_360/features/activity/steps/step_flusher.dart';
import 'package:my_health_360/features/activity/steps/step_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late DateTime now;
  late List<int> saved;
  StepFlusher make(int sec) => StepFlusher(
      interval: Duration(seconds: sec), clock: () => now, save: (n, _) async => saved.add(n));

  setUp(() {
    now = DateTime(2026, 12, 17, 9);
    saved = [];
  });

  testWidgets('saves at most once per interval, always with the newest count', (t) async {
    final f = make(10);
    f.onReading(100); // the first reading is saved at once
    await t.pump();
    expect(saved, [100]);
    for (var i = 1; i <= 8; i++) {
      now = now.add(const Duration(seconds: 1));
      await t.pump(const Duration(seconds: 1));
      f.onReading(100 + i);
    }
    expect(saved, [100]);
    now = now.add(const Duration(seconds: 2));
    await t.pump(const Duration(seconds: 11));
    expect(saved, [100, 108]);
    expect(f.hasPending, isFalse);
  });

  testWidgets('1 second interval and changing it while running', (t) async {
    final f = make(3600);
    f.onReading(1);
    f.onReading(5);
    await t.pump();
    expect(saved, [1]);
    f.setInterval(const Duration(seconds: 1)); // saves the waiting reading
    await t.pump();
    expect(saved, [1, 5]);
    now = now.add(const Duration(seconds: 1));
    f.onReading(6);
    await t.pump();
    expect(saved, [1, 5, 6]);
  });

  testWidgets('a failed save does not block the next one', (t) async {
    var fail = true;
    final f = StepFlusher(
        interval: const Duration(seconds: 1),
        clock: () => now,
        save: (n, _) async {
          if (fail) throw StateError('disk');
          saved.add(n);
        });
    f.onReading(1);
    await t.pump();
    fail = false;
    now = now.add(const Duration(seconds: 2));
    f.onReading(2);
    await t.pump();
    expect(saved, [2]);
  });

  test('steps before midnight stay on their own day with a long interval', () async {
    SharedPreferences.setMockInitialValues({});
    final store = StepStore(await SharedPreferences.getInstance());
    now = DateTime(2026, 12, 17, 23, 50);
    final f = StepFlusher(
        interval: const Duration(hours: 1), clock: () => now, save: (n, at) => store.onSensor(n, at));
    f.onReading(1000);
    now = DateTime(2026, 12, 17, 23, 59);
    f.onReading(1300);
    now = DateTime(2026, 12, 18, 0, 5);
    f.onReading(1350);
    await f.dispose();
    expect(store.stepsFor(DateTime(2026, 12, 17)), 300);
    expect(store.stepsFor(DateTime(2026, 12, 18)), 50);
  });

  test('interval setting: default 10 s, limits 1 s to 1 hour', () async {
    SharedPreferences.setMockInitialValues({});
    final store = StepStore(await SharedPreferences.getInstance());
    expect(store.intervalSec, 10);
    await store.setIntervalSec(0);
    expect(store.intervalSec, 1);
    await store.setIntervalSec(100000);
    expect(store.intervalSec, 3600);
  });
}
