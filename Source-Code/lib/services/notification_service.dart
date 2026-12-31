import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/notification_preferences.dart';
import 'firebase_bootstrap.dart';

class DiscreetNotificationMessage {
  const DiscreetNotificationMessage({
    required this.title,
    required this.body,
  });

  final String title;
  final String body;
}

/// Notification bootstrap for Firebase Messaging + local notifications.
/// Supports Android and Web (local notifications are limited on web),
/// with discreet appointment confirmations, cancellations, and reminders.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const _prefsKey = 'calm_campus_notification_preferences';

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
          description: 'Discreet reminders and schedule updates.',
          importance: Importance.defaultImportance,
        );
        final androidPlugin = _local.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
        await androidPlugin?.createNotificationChannel(channel);
      }

      FirebaseMessaging.onMessage.listen((message) async {
        final prefs = await loadPreferences();
        final notification = message.notification;
        if (notification == null) return;
        if (prefs.discreetMode) {
          await showLocalReminder(
            title: 'CalmCampus',
            body: 'You have a new schedule update.',
          );
          return;
        }
        await showLocalReminder(
          title: notification.title ?? 'CalmCampus',
          body: notification.body ?? '',
        );
      });
    } catch (e) {
      debugPrint('Firebase Messaging init skipped: $e');
    }
  }

  Future<NotificationPreferences> loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return const NotificationPreferences();
    try {
      return NotificationPreferences.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return const NotificationPreferences();
    }
  }

  Future<void> savePreferences(NotificationPreferences preferences) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, jsonEncode(preferences.toJson()));
  }

  /// Builds privacy-safe copy for appointment confirmations, cancellations,
  /// and reminders based on the user's discreet-mode preference.
  static DiscreetNotificationMessage formatAppointmentMessage({
    required String event, // confirmed | cancelled | reminder
    required NotificationPreferences preferences,
    String? dateLabel,
    String? slotLabel,
  }) {
    final when = [
      if (dateLabel != null && dateLabel.isNotEmpty) dateLabel,
      if (slotLabel != null && slotLabel.isNotEmpty) slotLabel,
    ].join(' at ');

    if (preferences.discreetMode) {
      switch (event) {
        case 'confirmed':
          return const DiscreetNotificationMessage(
            title: 'CalmCampus',
            body: 'Your booking request is confirmed. Open the app for details.',
          );
        case 'cancelled':
          return const DiscreetNotificationMessage(
            title: 'CalmCampus',
            body: 'A scheduled item was cancelled. Open the app to view updates.',
          );
        default:
          return const DiscreetNotificationMessage(
            title: 'CalmCampus',
            body: 'Friendly reminder: you have an upcoming check-in.',
          );
      }
    }

    switch (event) {
      case 'confirmed':
        return DiscreetNotificationMessage(
          title: 'Appointment confirmed',
          body: when.isEmpty
              ? 'Your campus session is booked.'
              : 'Your campus session is booked for $when.',
        );
      case 'cancelled':
        return DiscreetNotificationMessage(
          title: 'Appointment cancelled',
          body: when.isEmpty
              ? 'Your scheduled campus session was cancelled.'
              : 'Your session for $when was cancelled.',
        );
      default:
        return DiscreetNotificationMessage(
          title: 'Upcoming appointment reminder',
          body: when.isEmpty
              ? 'You have an upcoming campus session soon.'
              : 'Reminder: your session is scheduled for $when.',
        );
    }
  }

  Future<DiscreetNotificationMessage?> notifyAppointmentConfirmed({
    String? dateLabel,
    String? slotLabel,
  }) async {
    final prefs = await loadPreferences();
    if (!prefs.confirmationsEnabled) return null;
    final msg = formatAppointmentMessage(
      event: 'confirmed',
      preferences: prefs,
      dateLabel: dateLabel,
      slotLabel: slotLabel,
    );
    await showLocalReminder(title: msg.title, body: msg.body);
    return msg;
  }

  Future<DiscreetNotificationMessage?> notifyAppointmentCancelled({
    String? dateLabel,
    String? slotLabel,
  }) async {
    final prefs = await loadPreferences();
    if (!prefs.cancellationsEnabled) return null;
    final msg = formatAppointmentMessage(
      event: 'cancelled',
      preferences: prefs,
      dateLabel: dateLabel,
      slotLabel: slotLabel,
    );
    await showLocalReminder(title: msg.title, body: msg.body);
    return msg;
  }

  Future<DiscreetNotificationMessage?> notifyAppointmentReminder({
    String? dateLabel,
    String? slotLabel,
  }) async {
    final prefs = await loadPreferences();
    if (!prefs.remindersEnabled) return null;
    final msg = formatAppointmentMessage(
      event: 'reminder',
      preferences: prefs,
      dateLabel: dateLabel,
      slotLabel: slotLabel,
    );
    await showLocalReminder(title: msg.title, body: msg.body);
    return msg;
  }

  Future<void> showLocalReminder({required String title, required String body}) async {
    if (!_localInitialized) return;
    const androidDetails = AndroidNotificationDetails(
      'calm_campus_reminders',
      'CalmCampus Reminders',
      channelDescription: 'Discreet reminders and schedule updates.',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );
    const details = NotificationDetails(android: androidDetails);
    await _local.show(DateTime.now().millisecondsSinceEpoch ~/ 1000, title, body, details);
  }
}
