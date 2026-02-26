import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz_data;

import '../l10n/app_strings.dart';

/// Local-only notifications (no backend). Used to notify when safety timer ends.
class NotificationService {
  static const int safetyTimerNotificationId = 0;
  static const int _safetyTimerRepeatCount = 4; // end + 30s, +60s, +90s
  static const int _safetyTimerRepeatIntervalSeconds = 30;
  static const String safetyTimerPayload = 'safety_timer';
  static const String androidChannelId = 'panic_safety_timer';
  static const String androidChannelName = 'Safety Timer';

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  FlutterLocalNotificationsPlugin get plugin => _plugin;

  /// Call once at app startup (e.g. from main()).
  static Future<NotificationService> create() async {
    tz_data.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation('UTC'));
    } catch (_) {}

    final service = NotificationService();
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwin = DarwinInitializationSettings();
    const initSettings = InitializationSettings(android: android, iOS: darwin);
    await service._plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (_) {},
    );

    if (Platform.isAndroid) {
      final android = service._plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await android?.requestNotificationsPermission();
      await android?.requestExactAlarmsPermission();
    }

    return service;
  }

  /// Schedule notifications when the safety timer ends: at end, then +30s, +60s, +90s (4 total).
  /// [soundEnabled] controls sound/vibration for the timer-end channel.
  Future<void> scheduleSafetyTimerEnd({
    required int endTimeMillis,
    required String locale,
    bool soundEnabled = true,
  }) async {
    if (Platform.isAndroid) {
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await android?.requestNotificationsPermission();
      await android?.requestExactAlarmsPermission();
    }
    final title = AppStrings.t(locale, AppStrings.keySafetyTimerEndedTitle);
    final body = AppStrings.t(locale, AppStrings.keySafetyTimerEndedBody);
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        androidChannelId,
        androidChannelName,
        channelDescription: 'Notifies when the safety timer ends',
        importance: Importance.max,
        priority: Priority.max,
        playSound: soundEnabled,
        enableVibration: soundEnabled,
        visibility: NotificationVisibility.public,
        autoCancel: false,
      ),
      iOS: DarwinNotificationDetails(presentAlert: true, presentSound: soundEnabled),
    );
    for (int i = 0; i < _safetyTimerRepeatCount; i++) {
      final delaySeconds = i * _safetyTimerRepeatIntervalSeconds;
      final scheduledDate = tz.TZDateTime.from(
        DateTime.fromMillisecondsSinceEpoch(endTimeMillis).add(Duration(seconds: delaySeconds)),
        tz.local,
      );
      await _plugin.zonedSchedule(
        safetyTimerNotificationId + i,
        title,
        body,
        scheduledDate,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: safetyTimerPayload,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }

  /// Cancel all safety timer notifications (e.g. when user cancels the timer).
  Future<void> cancelSafetyTimerNotification() async {
    for (int i = 0; i < _safetyTimerRepeatCount; i++) {
      await _plugin.cancel(safetyTimerNotificationId + i);
    }
  }

  /// Call at startup to know if the app was launched by tapping the safety timer notification.
  Future<NotificationAppLaunchDetails?> getLaunchDetails() async {
    return _plugin.getNotificationAppLaunchDetails();
  }
}
