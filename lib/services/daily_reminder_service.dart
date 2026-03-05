import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import '../models/shift.dart';

class DailyReminderService {
  static final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  static bool _isInitialized = false;

  static Future<void> initialize() async {
    if (_isInitialized) return;

    // Initialize timezone data
    tz.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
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
    debugPrint('Daily check scheduling is now handled by SmartNotificationService');
  }

  // DEPRECATED: This method is replaced by SmartNotificationService
  static Future<void> checkTodayAndNotify(List<Shift> allShifts) async {
    // This method is deprecated
    // Use SmartNotificationService.checkShiftsAndNotify() instead
    debugPrint('checkTodayAndNotify is deprecated. Use SmartNotificationService instead.');
  }

  // Send notification for forgotten shift entry
  static Future<void> _sendForgottenShiftNotification() async {
    final messages = [
      'Did you work today? Don\'t forget to log your shift! 💼',
      'Hey! Looks like you might have missed logging today\'s work 📝',
      'Quick reminder: Track your shift to keep your earnings up to date! ⏰',
      'Don\'t let today\'s hard work go untracked! Add your shift now 💪',
      'Forgot something? Your shift is waiting to be logged! 📊',
    ];

    final randomMessage = messages[DateTime.now().millisecond % messages.length];

    await _notifications.show(
      100, // Unique ID
      'EarnTab Reminder',
      randomMessage,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_reminder_channel',
          'Daily Reminders',
          channelDescription: 'Daily shift reminders and rest day messages',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          icon: '@mipmap/ic_launcher',
          color: const Color(0xFF2196F3),
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }

  // Send notification for rest/off day
  static Future<void> _sendRestDayNotification() async {
    final messages = [
      'Enjoy your well-deserved rest day! You\'ve earned it 😌',
      'Taking a break today? Rest well and recharge! 💤',
      'Off day vibes! Relax and enjoy your time off 🌟',
      'Rest day = best day! Take care of yourself 💆‍♀️',
      'No work today? Perfect time to unwind and relax! 🛋️',
      'Enjoy your day off! You work hard and deserve this break 🌈',
      'Rest well today - tomorrow\'s another opportunity to shine! ✨',
    ];

    final randomMessage = messages[DateTime.now().millisecond % messages.length];

    await _notifications.show(
      101, // Unique ID
      'EarnTab Rest Day',
      randomMessage,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_reminder_channel',
          'Daily Reminders',
          channelDescription: 'Daily shift reminders and rest day messages',
          importance: Importance.low,
          priority: Priority.low,
          icon: '@mipmap/ic_launcher',
          color: const Color(0xFF4CAF50),
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }

  // Send notification for incomplete planned shifts
  static Future<void> _sendIncompleteShiftNotification() async {
    final messages = [
      'Your planned shift needs some details! Add hours and earnings 📝',
      'Almost there! Complete your shift details to track your progress 🎯',
      'Your shift is waiting for the final touches - add wage info! 💰',
      'Don\'t forget to update your planned shift with actual hours worked! ⏱️',
    ];

    final randomMessage = messages[DateTime.now().millisecond % messages.length];

    await _notifications.show(
      102, // Unique ID
      'Complete Your Shift',
      randomMessage,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_reminder_channel',
          'Daily Reminders',
          channelDescription: 'Daily shift reminders and rest day messages',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          icon: '@mipmap/ic_launcher',
          color: const Color(0xFFFF9800),
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }

  // Helper method to get next instance of a specific time
  static tz.TZDateTime _nextInstanceOf(int hour, int minute) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduledDate = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    
    return scheduledDate;
  }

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
