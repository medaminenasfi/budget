import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Fires OS-level budget alert notifications when a category crosses
/// the 80% / 100% threshold (spec §7 — Budget alerts).
class NotificationService {
  NotificationService();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  static const AndroidNotificationDetails _androidDetails =
      AndroidNotificationDetails(
    'budget_alerts',
    'Budget alerts',
    channelDescription:
        'Notifications when a budget reaches 80% or 100% of its limit.',
    importance: Importance.high,
    priority: Priority.high,
    colorized: true,
  );

  static const NotificationDetails _details = NotificationDetails(
    android: _androidDetails,
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    ),
  );

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      await _plugin.initialize(
        settings:
            const InitializationSettings(android: androidInit, iOS: iosInit),
      );
      _initialized = true;
    } catch (e) {
      debugPrint('Notification init failed: $e');
    }
  }

  /// Returns true when the OS notification permission is granted.
  Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    await initialize();
    try {
      // Android 13+
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        return await android.requestNotificationsPermission() ?? false;
      }
      // iOS
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        return await ios.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      }
      // Windows/Linux — no runtime permission.
      return true;
    } catch (e) {
      debugPrint('Notification permission request failed: $e');
      return false;
    }
  }

  /// Shows one OS notification per alert line ("Category: NN% used").
  /// Callers only pass newly crossed thresholds, so each fires once.
  Future<void> showBudgetAlerts({
    required String title,
    required List<String> lines,
  }) async {
    if (lines.isEmpty) return;
    await initialize();
    try {
      for (var i = 0; i < lines.length; i++) {
        await _plugin.show(
          id: 1000 + i,
          title: title,
          body: lines[i],
          notificationDetails: _details,
        );
      }
    } catch (e) {
      debugPrint('Notification show failed: $e');
    }
  }
}
