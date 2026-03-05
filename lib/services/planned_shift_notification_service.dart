import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart'; // Add this for Color class
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import '../models/shift.dart';

class PlannedShiftNotificationService {
  static final PlannedShiftNotificationService _instance = PlannedShiftNotificationService._internal();
  factory PlannedShiftNotificationService() => _instance;
  PlannedShiftNotificationService._internal();

  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;
  final Map<String, Timer> _scheduledNotifications = {}; // Legacy timers (kept for backward compat, but we use zonedSchedule now)

  Future<void> initialize() async {
    if (_isInitialized) return;

    // Android initialization
    const AndroidInitializationSettings androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    
    // iOS initialization
    const DarwinInitializationSettings iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(initSettings);

    // Initialize timezone data for zonedSchedule
    tz_data.initializeTimeZones();

    // Create notification channel for Android
    if (!kIsWeb) {
      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        'planned_shift_notifications',
        'Planned Shift Reminders',
        description: 'Reminds you to add details to your planned shifts',
        importance: Importance.high,
        playSound: true,
      );

      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(channel);

      // Don't request permissions here - let the UI handle it
      // Permissions should be requested from a proper UI context
    }

    _isInitialized = true;
    
    
    // Restore previously scheduled notifications on app restart
    await _restoreScheduledNotifications();
  }

  /// Schedule a notification for a planned shift
  /// The notification will be sent at the planned start time
  /// if the shift still doesn't have wage information (hourlyRate = 0)
  Future<void> schedulePlannedShiftReminder(Shift shift) async {
    if (!_isInitialized) await initialize();
    
    // Only schedule for planned shifts
    if (!shift.isPlannedShift || shift.plannedStartTime == null) return;
    
    // Cancel any existing notification for this shift
    await cancelPlannedShiftReminder(shift.id);

    try {
      // Parse the planned start time
      final startTimeParts = shift.plannedStartTime!.split(':');
      final startHour = int.parse(startTimeParts[0]);
      final startMinute = int.parse(startTimeParts[1]);
      
      // Create the shift start datetime
      final shiftStartTime = DateTime(
        shift.date.year,
        shift.date.month,
        shift.date.day,
        startHour,
        startMinute,
      );
      
      final notificationTime = shiftStartTime; // at start time
      final now = DateTime.now();
      
      // Only schedule if the notification time is in the future
      if (notificationTime.isAfter(now)) {
        // Localize title/body now so OS shows proper content without app running
        final prefs = await SharedPreferences.getInstance();
        final isTr = (prefs.getString('selected_language') ?? 'en') == 'tr';
        final title = isTr ? '⏰ Planlı Vardiya Başladı' : '⏰ Planned Shift Started';
        final message = isTr
            ? 'Planlı vardiyan (${shift.plannedStartTime}) başladı. Çalışma saatini ve kazancını girmeyi unutma!'
            : 'Your planned shift (${shift.plannedStartTime}) just started. Don\'t forget to add your hours and earnings!';

        // OS-level scheduled notification (works when app is closed)
        await _localNotifications.zonedSchedule(
          shift.id.hashCode,
          title,
          message,
          _toLocalTZ(notificationTime),
          await _buildNotificationDetails(shift),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle, // Exact timing even in idle
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: null,
          payload: 'planned_shift:${shift.id}',
        );
        
        // Save to SharedPreferences for restoration on app restart
        await _saveScheduledNotification(shift, notificationTime);
        
        
        debugPrint('Planned shift reminder scheduled for: $notificationTime (Shift: ${shift.id})');
      }
    } catch (e) {
      debugPrint('Error scheduling planned shift reminder: $e');
    }
  }

  /// Check if the shift still needs wage info and send notification if needed
  Future<void> _checkAndSendPlannedShiftReminder(Shift shift) async {
    // Here we would typically fetch the latest shift data from Firestore
    // For now, we'll assume the shift still needs wage info if hourlyRate is 0
    if (shift.hourlyRate == 0 && shift.isPlannedShift) {
      await _sendPlannedShiftNotification(shift);
    }
    
    // Remove from scheduled notifications and SharedPreferences
    _scheduledNotifications.remove(shift.id);
    await _removeScheduledNotification(shift.id);
  }

  /// Send the actual planned shift reminder notification
  Future<void> _sendPlannedShiftNotification(Shift shift) async {
    final notificationDetails = await _buildNotificationDetails(shift);

    // Localize by selected_language in SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    final isTr = (prefs.getString('selected_language') ?? 'en') == 'tr';
    final title = isTr ? '⏰ Planlı Vardiya Başladı' : '⏰ Planned Shift Started';
    final message = isTr
        ? 'Planlı vardiyan (${shift.plannedStartTime}) başladı. Çalışma saatini ve kazancını girmeyi unutma!'
        : 'Your planned shift (${shift.plannedStartTime}) just started. Don\'t forget to add your hours and earnings!';

    await _localNotifications.show(
      shift.id.hashCode, // Use shift ID hash as notification ID
      title,
      message,
      notificationDetails,
      payload: 'planned_shift:${shift.id}',
    );
    
    debugPrint('Planned shift reminder sent for shift: ${shift.id}');
  }

  /// Cancel a scheduled notification for a specific shift
  Future<void> cancelPlannedShiftReminder(String shiftId) async {
    // Cancel the timer if it exists
    final timer = _scheduledNotifications[shiftId];
    if (timer != null) {
      timer.cancel();
      _scheduledNotifications.remove(shiftId);
    }
    
    // Cancel the notification if it was already scheduled
    await _localNotifications.cancel(shiftId.hashCode);
    
    
    // Remove from SharedPreferences
    await _removeScheduledNotification(shiftId);
    
    debugPrint('Planned shift reminder cancelled for shift: $shiftId');
  }

  /// Update or reschedule a notification when a planned shift is modified
  Future<void> updatePlannedShiftReminder(Shift shift) async {
    // If the shift now has wage information, cancel the reminder
    if (shift.hourlyRate > 0 || !shift.isPlannedShift) {
      await cancelPlannedShiftReminder(shift.id);
      return;
    }
    
    // Otherwise, reschedule the reminder with updated information
    await schedulePlannedShiftReminder(shift);
  }

  /// Schedule notifications for multiple planned shifts
  Future<void> scheduleMultiplePlannedShiftReminders(List<Shift> plannedShifts) async {
    for (final shift in plannedShifts) {
      if (shift.isPlannedShift && shift.hourlyRate == 0) {
        await schedulePlannedShiftReminder(shift);
      }
    }
  }

  /// Test the planned shift notification system
  Future<void> testPlannedShiftNotification() async {
    if (!_isInitialized) await initialize();
    
    debugPrint('=== TESTING PLANNED SHIFT NOTIFICATION ===');
    
    // Create a test shift for 2 minutes from now
    final now = DateTime.now();
    final testTime = now.add(const Duration(minutes: 2));
    
    final testShift = Shift(
      id: 'test_${now.millisecondsSinceEpoch}',
      date: testTime,
      workingHours: 0,
      hourlyRate: 0, // This makes it a planned shift needing reminder
      tips: 0,
      isPlannedShift: true,
      plannedStartTime: '${testTime.hour.toString().padLeft(2, '0')}:${testTime.minute.toString().padLeft(2, '0')}',
      plannedEndTime: '${(testTime.hour + 1).toString().padLeft(2, '0')}:${testTime.minute.toString().padLeft(2, '0')}',
    );
    
    debugPrint('Test shift created for: ${testShift.plannedStartTime}');
    debugPrint('Current time: ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}');
    
    await schedulePlannedShiftReminder(testShift);
    
    debugPrint('=== TEST COMPLETE ===');
  }

  /// Get currently scheduled notifications count
  Future<int> getScheduledNotificationsCount() async {
    final pendingNotifications = await _localNotifications.pendingNotificationRequests();
    final plannedShiftNotifications = pendingNotifications.where(
      (notification) => notification.payload?.startsWith('planned_shift:') == true
    ).length;
    
    debugPrint('Planned shift notifications count: $plannedShiftNotifications');
    return plannedShiftNotifications;
  }
  Future<void> cancelAllPlannedShiftReminders() async {
    // Cancel all timers
    for (final timer in _scheduledNotifications.values) {
      timer.cancel();
    }
    _scheduledNotifications.clear();
    
    // Clear SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('scheduled_planned_shift_notifications');
    
    
    debugPrint('All planned shift reminders cancelled');
  }

  /// Save scheduled notification info to SharedPreferences for app restart recovery
  Future<void> _saveScheduledNotification(Shift shift, DateTime notificationTime) async {
    final prefs = await SharedPreferences.getInstance();
    
    // Get existing scheduled notifications
    final existingJson = prefs.getString('scheduled_planned_shift_notifications') ?? '{}';
    final existing = Map<String, dynamic>.from(json.decode(existingJson));
    
    // Add this notification
    existing[shift.id] = {
      'shiftId': shift.id,
      'notificationTime': notificationTime.millisecondsSinceEpoch,
      'shiftDate': shift.date.millisecondsSinceEpoch,
      'plannedStartTime': shift.plannedStartTime,
      'plannedEndTime': shift.plannedEndTime,
    };
    
    // Save back to SharedPreferences
    await prefs.setString('scheduled_planned_shift_notifications', json.encode(existing));
  }

  /// Remove a scheduled notification from SharedPreferences
  Future<void> _removeScheduledNotification(String shiftId) async {
    final prefs = await SharedPreferences.getInstance();
    
    final existingJson = prefs.getString('scheduled_planned_shift_notifications') ?? '{}';
    final existing = Map<String, dynamic>.from(json.decode(existingJson));
    
    existing.remove(shiftId);
    
    await prefs.setString('scheduled_planned_shift_notifications', json.encode(existing));
  }

  /// Restore scheduled notifications after app restart
  Future<void> _restoreScheduledNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    final scheduledJson = prefs.getString('scheduled_planned_shift_notifications') ?? '{}';
    final scheduled = Map<String, dynamic>.from(json.decode(scheduledJson));
    
    final now = DateTime.now();
    final toRemove = <String>[];
    
    for (final entry in scheduled.entries) {
      final shiftId = entry.key;
      final data = entry.value as Map<String, dynamic>;
      
      final notificationTime = DateTime.fromMillisecondsSinceEpoch(data['notificationTime']);
      
      // If notification time has passed, skip
      if (notificationTime.isBefore(now)) {
        toRemove.add(shiftId);
        continue;
      }
      
      // Recreate the shift object for scheduling
      final shift = Shift(
        id: shiftId,
        date: DateTime.fromMillisecondsSinceEpoch(data['shiftDate']),
        plannedStartTime: data['plannedStartTime'],
        plannedEndTime: data['plannedEndTime'],
        isPlannedShift: true,
        workingHours: 0,
        hourlyRate: 0, // Assume it still needs wage info
      );
      
      // Build localized title/body for restored schedule
      final prefs = await SharedPreferences.getInstance();
      final isTr = (prefs.getString('selected_language') ?? 'en') == 'tr';
      final title = isTr ? '⏰ Planlı Vardiya Başladı' : '⏰ Planned Shift Started';
      final message = isTr
          ? 'Planlı vardiyan (${shift.plannedStartTime}) başladı. Çalışma saatini ve kazancını girmeyi unutma!'
          : 'Your planned shift (${shift.plannedStartTime}) just started. Don\'t forget to add your hours and earnings!';

      // Reschedule the notification via OS
      await _localNotifications.zonedSchedule(
        shiftId.hashCode,
        title,
        message,
        _toLocalTZ(notificationTime),
        await _buildNotificationDetails(shift),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle, // Exact timing even in idle
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: null,
        payload: 'planned_shift:$shiftId',
      );
      
      debugPrint('Restored planned shift reminder (OS) for: $notificationTime (Shift: $shiftId)');
    }
    
    // Clean up expired entries
    for (final shiftId in toRemove) {
      scheduled.remove(shiftId);
    }
    
    if (toRemove.isNotEmpty) {
      await prefs.setString('scheduled_planned_shift_notifications', json.encode(scheduled));
    }
  }

  /// Get information about currently scheduled notifications
  Map<String, DateTime> getScheduledNotifications() {
    // This is for debugging purposes
    final result = <String, DateTime>{};
    // Note: We can't get the exact time from Timer, so this would need to be 
    // implemented differently if exact times are needed for debugging
    return result;
  }

  /// Dispose all resources
  void dispose() {
    for (final timer in _scheduledNotifications.values) {
      timer.cancel();
    }
    _scheduledNotifications.clear();
  }

  // Build platform-specific NotificationDetails (shared by immediate and scheduled)
  Future<NotificationDetails> _buildNotificationDetails(Shift shift) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'planned_shift_notifications',
      'Planned Shift Reminders',
      channelDescription: 'Reminds you to add details to your planned shifts',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      channelShowBadge: true,
      visibility: NotificationVisibility.public, // Show on lock screen
      icon: '@mipmap/ic_launcher',
      color: Color(0xFFFF9800), // Orange for planned shifts
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      interruptionLevel: InterruptionLevel.timeSensitive, // High priority for shift reminders
    );

    return const NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );
  }

  // Convert DateTime to local tz
  tz.TZDateTime _toLocalTZ(DateTime dt) {
    // Convert a DateTime (assumed local) to tz local reliably
    return tz.TZDateTime.from(dt, tz.local);
  }
}
