import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../constants/app_constants.dart';
import '../utils/reminder_calculator.dart';

/// Offline-reliable local notifications + FCM server-driven push handler.
/// Strictly honors Discreet Mode so condition names & medicines never appear on
/// lock screens when discreetMode is enabled.
class NotificationService {
  NotificationService({
    FlutterLocalNotificationsPlugin? plugin,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  bool get _supportsLocalNotifications =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<void> initialize({
    void Function(String? payload)? onNotificationTap,
  }) async {
    if (_initialized) return;

    tz.initializeTimeZones();
    try {
      final tzName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(tzName));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Africa/Nairobi'));
    }

    if (!_supportsLocalNotifications) {
      _initialized = true;
      return;
    }

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
      requestCriticalPermission: false, // Enable via user prompt if needed
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) {
        onNotificationTap?.call(response.payload);
      },
    );

    await _createAndroidChannels();
    _initialized = true;
  }

  Future<void> _createAndroidChannels() async {
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin == null) return;

    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        AppConstants.medChannelId,
        AppConstants.medChannelName,
        description: 'Warm, timely medication reminders',
        importance: Importance.high,
      ),
    );
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        AppConstants.sugarChannelId,
        AppConstants.sugarChannelName,
        description: 'Scheduled blood sugar check-in reminders',
        importance: Importance.high,
      ),
    );
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        AppConstants.apptChannelId,
        AppConstants.apptChannelName,
        description: 'Clinic visit, lab, and refill pickup alerts',
        importance: Importance.high,
      ),
    );
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        AppConstants.affirmationChannelId,
        AppConstants.affirmationChannelName,
        description: 'Daily personalized encouragement',
        importance: Importance.defaultImportance,
      ),
    );
  }

  /// Requests Android 13+ notification permission, exact alarm permission,
  /// and checks battery optimization status.
  Future<({bool notificationsGranted, bool batteryOptimizationIgnored})>
      requestPermissionsAndBatteryGuidance() async {
    var notifGranted = true;
    var batteryIgnored = true;

    if (!kIsWeb && Platform.isAndroid) {
      final notifStatus = await Permission.notification.request();
      notifGranted = notifStatus.isGranted;

      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestExactAlarmsPermission();

      final batteryStatus = await Permission.ignoreBatteryOptimizations.status;
      batteryIgnored = batteryStatus.isGranted;
    }

    return (
      notificationsGranted: notifGranted,
      batteryOptimizationIgnored: batteryIgnored,
    );
  }

  Future<void> requestIgnoreBatteryOptimizations() async {
    if (!kIsWeb && Platform.isAndroid) {
      await Permission.ignoreBatteryOptimizations.request();
    }
  }

  /// Schedules a daily recurring medication reminder with Taken/Snooze actions.
  Future<void> scheduleDailyMedicationReminder({
    required int notificationId,
    required String medicationId,
    required String medicationName,
    required String dosage,
    required bool withFood,
    required int hour,
    required int minute,
    required bool discreetMode,
    required String language,
  }) async {
    final copy = ReminderCalculator.formatNotificationCopy(
      medicationName: medicationName,
      dosage: dosage,
      withFood: withFood,
      discreetMode: discreetMode,
      language: language,
    );

    final now = tz.TZDateTime.now(tz.local);
    var scheduled =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    final isSw = language == 'sw';
    final androidDetails = AndroidNotificationDetails(
      AppConstants.medChannelId,
      AppConstants.medChannelName,
      importance: Importance.high,
      priority: Priority.high,
      visibility: discreetMode
          ? NotificationVisibility.private
          : NotificationVisibility.public,
      actions: [
        AndroidNotificationAction(
          'TAKEN:$medicationId',
          isSw ? 'Nimetumia' : 'Taken',
          showsUserInterface: true,
        ),
        AndroidNotificationAction(
          'SNOOZE:$medicationId',
          isSw ? 'Ahirisha dk 10' : 'Snooze 10m',
          showsUserInterface: false,
        ),
      ],
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      interruptionLevel: InterruptionLevel.timeSensitive,
    );

    if (!_supportsLocalNotifications) return;

    await _plugin.zonedSchedule(
      notificationId,
      copy.title,
      copy.body,
      scheduled,
      NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      ),
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: 'dose:$medicationId',
    );
  }

  /// Schedules a one-off snooze or appointment reminder (3d, 1d, 2h).
  Future<void> scheduleOneOff({
    required int notificationId,
    required String channelId,
    required String channelName,
    required String title,
    required String body,
    required DateTime when,
    bool discreetMode = false,
    String? payload,
  }) async {
    final target = tz.TZDateTime.from(when, tz.local);
    if (target.isBefore(tz.TZDateTime.now(tz.local))) return;

    if (!_supportsLocalNotifications) return;

    await _plugin.zonedSchedule(
      notificationId,
      title,
      body,
      target,
      NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          importance: Importance.high,
          priority: Priority.high,
          visibility: discreetMode
              ? NotificationVisibility.private
              : NotificationVisibility.public,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
        ),
      ),
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: payload,
    );
  }

  Future<void> showImmediate({
    required int id,
    required String title,
    required String body,
    String channelId = AppConstants.affirmationChannelId,
    String channelName = AppConstants.affirmationChannelName,
    bool discreetMode = false,
    String? payload,
  }) async {
    if (!_supportsLocalNotifications) return;

    await _plugin.show(
      id,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          importance: Importance.high,
          priority: Priority.high,
          visibility: discreetMode
              ? NotificationVisibility.private
              : NotificationVisibility.public,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
        ),
      ),
      payload: payload,
    );
  }

  Future<void> cancelAll() async {
    if (!_supportsLocalNotifications) return;
    await _plugin.cancelAll();
  }

  /// Registers FCM token and foreground message display.
  Future<String?> setupFcm({required bool discreetMode}) async {
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        criticalAlert: false,
      );
      FirebaseMessaging.onMessage.listen((message) {
        final title = discreetMode
            ? AppConstants.discreetNotificationTitleEn
            : (message.notification?.title ?? AppConstants.medChannelName);
        final body = discreetMode
            ? AppConstants.discreetNotificationBodyEn
            : (message.notification?.body ?? '');
        if (body.isNotEmpty) {
          showImmediate(
            id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
            title: title,
            body: body,
            discreetMode: discreetMode,
            payload: message.data['route'] as String?,
          );
        }
      });
      return await messaging.getToken();
    } catch (_) {
      return null;
    }
  }
}
