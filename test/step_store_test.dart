import 'package:flutter_test/flutter_test.dart';
import 'package:my_health_360/features/activity/steps/step_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<StepStore> _store() async {
  SharedPreferences.setMockInitialValues({});
  return StepStore(await SharedPreferences.getInstance());
}

void main() {
  final morning = DateTime(2026, 12, 16, 8);
  final evening = DateTime(2026, 12, 16, 20);
  final nextDay = DateTime(2026, 12, 17, 7);

  test('first reading only sets the baseline', () async {
    final s = await _store();
    expect(await s.onSensor(5000, morning), 0);
  });

  test('steps walked while the app was closed are counted on the next reading', () async {
    final s = await _store();
    await s.onSensor(5000, morning);
    // App was closed all day; the sensor kept counting in hardware.
    expect(await s.onSensor(11200, evening), 6200);
  });

  test('readings add up within a day and split across days', () async {
    final s = await _store();
    await s.onSensor(100, morning);
    await s.onSensor(400, morning);
    expect(await s.onSensor(900, evening), 800);
    expect(await s.onSensor(1500, nextDay), 600);
    expect(s.stepsFor(evening), 800);
  });

  test('a phone restart resets the sensor counter without losing steps', () async {
    final s = await _store();
    await s.onSensor(9000, morning);
    await s.onSensor(9500, morning);
    expect(await s.onSensor(300, evening), 800); // 500 + 300 after reboot
  });

  test('stopping counting ignores steps and starting again re-baselines', () async {
    final s = await _store();
    await s.onSensor(1000, morning);
    await s.onSensor(1200, morning);
    await s.setEnabled(false);
    expect(await s.onSensor(4000, evening), 200); // not counted while stopped
    await s.setEnabled(true);
    expect(await s.onSensor(4100, evening), 200); // new baseline, nothing added
    expect(await s.onSensor(4150, evening), 250);
  });
}
