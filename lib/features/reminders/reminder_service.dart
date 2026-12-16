import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'reminder_logic.dart';

/// Wraps flutter_local_notifications for the reminders feature.
///
/// All calls are safe no-ops on platforms without local notifications (web,
/// desktop) and never throw, so a notification problem cannot break the app.
class ReminderService {
  ReminderService._();

  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'reminders',
      'Reminders',
      channelDescription: 'Meal, water, workout, sleep and weigh-in reminders',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    ),
    iOS: DarwinNotificationDetails(),
  );

  /// Call once at app start, before [rescheduleAll].
  static Future<void> init() async {
    if (!supported || _ready) return;
    try {
      tzdata.initializeTimeZones();
      try {
        final info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (_) {
        // Falls back to UTC; reminders still fire, but at UTC times.
      }
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _ready = true;
    } catch (e) {
      debugPrint('ReminderService.init failed: $e');
    }
  }

  /// Asks for notification permission (Android 13+ and iOS). True if allowed.
  static Future<bool> requestPermission() async {
    if (!supported) return false;
    await init();
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final a = _plugin
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
        return await a?.requestNotificationsPermission() ?? false;
      }
      final i = _plugin
          .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      return await i?.requestPermissions(alert: true, badge: true, sound: true) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> notificationsAllowed() async {
    if (!supported) return false;
    await init();
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final a = _plugin
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
        return await a?.areNotificationsEnabled() ?? false;
      }
      return true; // iOS permission is asked when the user switches a reminder on
    } catch (_) {
      return false;
    }
  }

  /// Replaces every scheduled reminder with the ones in [config].
  static Future<void> rescheduleAll(ReminderConfig config) async {
    if (!supported) return;
    await init();
    if (!_ready) return;
    try {
      await _plugin.cancelAllPendingNotifications();
      final now = DateTime.now();
      for (final s in buildSchedule(config)) {
        final next = nextOccurrence(now, s.minuteOfDay, weekday: s.weekday);
        await _plugin.zonedSchedule(
          id: s.id,
          title: s.title,
          body: s.body,
          scheduledDate: tz.TZDateTime(
              tz.local, next.year, next.month, next.day, next.hour, next.minute),
          notificationDetails: _details,
          // Inexact: no exact-alarm permission needed; may be a few minutes late.
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents:
              s.weekday == null ? DateTimeComponents.time : DateTimeComponents.dayOfWeekAndTime,
        );
      }
    } catch (e) {
      debugPrint('ReminderService.rescheduleAll failed: $e');
    }
  }

  static Future<void> cancelAll() async {
    if (!supported || !_ready) return;
    try {
      await _plugin.cancelAllPendingNotifications();
    } catch (_) {}
  }

  /// Shows a notification right now.
  static Future<void> showTest() async {
    if (!supported) return;
    await init();
    if (!_ready) return;
    try {
      await _plugin.show(
        id: kIdTest,
        title: 'My Health 360',
        body: 'Reminders are working.',
        notificationDetails: _details,
      );
    } catch (e) {
      debugPrint('ReminderService.showTest failed: $e');
    }
  }
}
