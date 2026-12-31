import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'firebase_bootstrap.dart';

/// Notification bootstrap for Firebase Messaging + local notifications.
/// Supports Android and Web (local notifications are limited on web).
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _local = FlutterLocalNotificationsPlugin();
  bool _localInitialized = false;

  Future<void> init() async {
    await _initLocal();
    await _initFirebaseMessaging();
  }

  Future<void> _initLocal() async {
    if (_localInitialized || kIsWeb) return; // flutter_local_notifications web support is limited.
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);
    try {
      await _local.initialize(settings);
      _localInitialized = true;
    } catch (e) {
      debugPrint('Local notifications init skipped: $e');
    }
  }

  Future<void> _initFirebaseMessaging() async {
    if (!FirebaseBootstrap.initialized) return;
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);

      if (!kIsWeb) {
        const channel = AndroidNotificationChannel(
          'calm_campus_reminders',
          'CalmCampus Reminders',
          description: 'Wellness reminders and supportive nudges.',
          importance: Importance.defaultImportance,
        );
        final androidPlugin = _local.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
        await androidPlugin?.createNotificationChannel(channel);
      }

      FirebaseMessaging.onMessage.listen((message) {
        final notification = message.notification;
        if (notification == null) return;
        showLocalReminder(title: notification.title ?? 'CalmCampus', body: notification.body ?? '');
      });
    } catch (e) {
      debugPrint('Firebase Messaging init skipped: $e');
    }
  }

  Future<void> showLocalReminder({required String title, required String body}) async {
    if (!_localInitialized) return;
    const androidDetails = AndroidNotificationDetails(
      'calm_campus_reminders',
      'CalmCampus Reminders',
      channelDescription: 'Wellness reminders and supportive nudges.',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );
    const details = NotificationDetails(android: androidDetails);
    await _local.show(DateTime.now().millisecondsSinceEpoch ~/ 1000, title, body, details);
  }
}
