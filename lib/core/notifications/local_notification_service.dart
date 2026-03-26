import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../shared/models/calendar_event.dart';

class LocalNotificationService {
  LocalNotificationService();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final StreamController<String> _tapPayloadController =
      StreamController<String>.broadcast();
  bool _initialized = false;

  Stream<String> get tapPayloadStream => _tapPayloadController.stream;

  Future<void> ensureInitialized() async {
    if (_initialized) return;
    tz.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const darwinSettings = DarwinInitializationSettings();
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: _onNotificationResponse,
      onDidReceiveBackgroundNotificationResponse: _onNotificationResponse,
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);
    await _plugin
        .resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);

    _initialized = true;
  }

  Future<void> syncCalendarReminders(List<CalendarEvent> events) async {
    await ensureInitialized();
    await _plugin.cancelAll();

    final now = DateTime.now();
    for (final event in events) {
      if (!event.reminderEnabled) continue;
      final reminderTime =
          event.reminderAt ??
          DateTime(
            event.eventDate.year,
            event.eventDate.month,
            event.eventDate.day,
            9,
          );
      if (!reminderTime.isAfter(now)) continue;

      final id = _notificationId(event.id);
      await _plugin.zonedSchedule(
        id,
        '日历提醒：${event.title}',
        '今天是你们的日历事件，记得看一眼哦。',
        tz.TZDateTime.from(reminderTime, tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'calendar_reminders',
            'Calendar Reminders',
            channelDescription: 'Sweet Relationship 日历提醒',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
          macOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: event.id,
      );
    }
  }

  int _notificationId(String eventId) {
    return eventId.hashCode.abs() % 2147480000;
  }

  Future<void> showIncomingCallNotification({
    required String callId,
    required String callerName,
  }) async {
    await ensureInitialized();
    await _plugin.show(
      _notificationId('voice_$callId'),
      '语音来电',
      '$callerName 正在呼叫你，点我快速接听～',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'voice_call_invites',
          'Voice Call Invites',
          channelDescription: 'Sweet Relationship 语音来电',
          importance: Importance.max,
          priority: Priority.max,
          category: AndroidNotificationCategory.call,
          fullScreenIntent: true,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
          interruptionLevel: InterruptionLevel.timeSensitive,
        ),
        macOS: DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
        ),
      ),
      payload: 'voice_call_accept:$callId',
    );
  }

  Future<void> cancelIncomingCallNotification(String callId) async {
    await ensureInitialized();
    await _plugin.cancel(_notificationId('voice_$callId'));
  }

  @pragma('vm:entry-point')
  static void _onNotificationResponse(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null || payload.trim().isEmpty) return;
    _instance?._tapPayloadController.add(payload);
  }

  static LocalNotificationService? _instance;

  static void bindInstance(LocalNotificationService service) {
    _instance = service;
  }
}
