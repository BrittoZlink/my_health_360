import 'package:flutter/services.dart';

import 'step_service.dart';

/// The "steps today" notification. Android requires it while steps are counted
/// in the background and only lets the user hide it, so the app can read the
/// setting and open the right page but not change it.
class StepNotification {
  StepNotification._();

  static const channel = MethodChannel('my_health_360/notifications');
  static const _args = {'channelId': StepService.channelId};

  /// Whether the notification is shown; null when the phone cannot tell.
  static Future<bool?> isVisible() async {
    if (!StepService.supported) return null;
    try {
      return await channel.invokeMethod<bool>('isVisible', _args);
    } catch (_) {
      return null;
    }
  }

  static Future<bool> openSettings() async {
    if (!StepService.supported) return false;
    try {
      return await channel.invokeMethod<bool>('openSettings', _args) ?? false;
    } catch (_) {
      return false;
    }
  }
}
