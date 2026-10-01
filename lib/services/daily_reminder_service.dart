import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import '../models/shift.dart';

class DailyReminderService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  static bool _isInitialized = false;

  static Future<void> initialize() async {
    if (_isInitialized) return;

    // Initialize timezone data
    tz.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(initSettings);
    _isInitialized = true;

    // Daily check is now handled by SmartNotificationService
    // No automatic scheduling here anymore
  }

  // DEPRECATED: This method is no longer used
  // The new SmartNotificationService handles scheduling
  static Future<void> _scheduleDailyCheck() async {
    // This method is deprecated and no longer schedules notifications
    // Use SmartNotificationService instead
    debugPrint(
      'Daily check scheduling is now handled by SmartNotificationService',
    );
  }

  // DEPRECATED: This method is replaced by SmartNotificationService
  static Future<void> checkTodayAndNotify(List<Shift> allShifts) async {
    // This method is deprecated
    // Use SmartNotificationService.checkShiftsAndNotify() instead
    debugPrint(
      'checkTodayAndNotify is deprecated. Use SmartNotificationService instead.',
    );
  }

  // Send notification for forgotten shift entry

  // Send notification for rest/off day

  // Send notification for incomplete planned shifts

  // Helper method to get next instance of a specific time

  // Manual trigger for testing
  static Future<void> checkAndNotifyNow(List<Shift> allShifts) async {
    await checkTodayAndNotify(allShifts);
  }

  // Cancel all daily reminder notifications
  static Future<void> cancelDailyReminders() async {
    await _notifications.cancel(999); // Cancel daily check
    await _notifications.cancel(100); // Cancel forgotten shift
    await _notifications.cancel(101); // Cancel rest day
    await _notifications.cancel(102); // Cancel incomplete shift
  }

  // Reschedule daily check (useful when app settings change)
  static Future<void> rescheduleDailyCheck() async {
    await cancelDailyReminders();
    await _scheduleDailyCheck();
  }
}
