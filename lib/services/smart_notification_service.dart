import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import 'dart:async';
import 'dart:io' show Platform;
import 'package:permission_handler/permission_handler.dart';
import '../models/shift.dart';

class SmartNotificationService {
  static final SmartNotificationService _instance =
      SmartNotificationService._internal();
  factory SmartNotificationService() => _instance;
  SmartNotificationService._internal();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;
  Timer? _dailyCheckTimer;

  static const String _lastNotificationDateKey = 'last_notification_date';
  static const String _lastRestDayNotificationKey =
      'last_rest_day_notification';

  Future<void> initialize() async {
    if (_isInitialized) return;

    // Initialize timezone data
    tz_data.initializeTimeZones();

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        );

    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(initSettings);

    // Request notification permission on Android 13+
    if (!kIsWeb && Platform.isAndroid) {
      final status = await Permission.notification.status;
      if (!status.isGranted) {
        await Permission.notification.request();
      }
    }

    // Create notification channels for Android
    if (!kIsWeb) {
      const AndroidNotificationChannel morningChannel =
          AndroidNotificationChannel(
            'morning_reminders',
            'Morning Reminders',
            description: 'Morning shift reminders',
            importance: Importance.defaultImportance,
            playSound: true,
          );

      const AndroidNotificationChannel eveningChannel =
          AndroidNotificationChannel(
            'evening_reminders',
            'Evening Rest Day Messages',
            description: 'Evening rest day messages',
            importance: Importance.low,
            playSound: false,
          );

      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

      await androidPlugin?.createNotificationChannel(morningChannel);
      await androidPlugin?.createNotificationChannel(eveningChannel);
      try {
        await androidPlugin?.requestNotificationsPermission();
      } catch (_) {}
      try {
        await androidPlugin?.requestExactAlarmsPermission();
      } catch (_) {}
    }

    _isInitialized = true;

    // Start daily monitoring (in-app)
    _startDailyMonitoring();

    // Schedule OS-level notifications for next 30 days
    await scheduleTimeBasedNotifications();

    // Setup periodic refresh of notifications (every app launch)
    await _setupPeriodicRefresh();
  }

  /// Setup periodic refresh of notifications
  Future<void> _setupPeriodicRefresh() async {
    final prefs = await SharedPreferences.getInstance();
    final lastRefreshKey = 'last_notification_refresh';
    final lastRefresh = prefs.getString(lastRefreshKey);
    final now = DateTime.now();
    final today = '${now.year}-${now.month}-${now.day}';

    // Refresh notifications once per day
    if (lastRefresh != today) {
      await scheduleTimeBasedNotifications();
      await prefs.setString(lastRefreshKey, today);
      debugPrint('Notifications refreshed for today: $today');
    }
  }

  /// Start monitoring shifts daily
  void _startDailyMonitoring() {
    _dailyCheckTimer?.cancel();

    // Only run timer-based check once per hour, and only for basic time checks
    // The main logic should rely on OS-level scheduled notifications
    _dailyCheckTimer = Timer.periodic(const Duration(hours: 2), (timer) {
      final now = DateTime.now();
      if (now.hour >= 9 && now.hour <= 23) {
        _performDailyCheck();
      }
    });
  }

  /// Perform the main daily check logic
  Future<void> _performDailyCheck() async {
    try {
      // This function will be called by MainScreen with actual shift data
      debugPrint('Performing daily notification check at ${DateTime.now()}');

      // For now, we'll trigger a basic time-based check
      final now = DateTime.now();

      // If it's 11 AM, send morning reminder immediately
      if (now.hour == 11 && now.minute <= 30) {
        await _sendMorningReminder();
      }

      // If it's 10 PM, send evening rest day message immediately
      if (now.hour == 22 && now.minute <= 30) {
        await _sendEveningRestDayMessage();
      }
    } catch (e) {
      debugPrint('Error in daily check: $e');
    }
  }

  /// Check shifts and send appropriate notifications
  Future<void> checkShiftsAndNotify(List<Shift> allShifts) async {
    if (!_isInitialized) await initialize();

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final prefs = await SharedPreferences.getInstance();

    // Prevent too frequent calls - only check once per hour
    final lastCheckKey = 'last_smart_notification_check';
    final lastCheck = prefs.getInt(lastCheckKey) ?? 0;
    final currentHour =
        now.millisecondsSinceEpoch ~/
        (1000 * 60 * 60); // Current hour as integer

    if (lastCheck == currentHour) {
      debugPrint('Smart notification already checked this hour, skipping...');
      return;
    }

    await prefs.setInt(lastCheckKey, currentHour);

    // Get today's shifts
    final todayShifts = allShifts.where((shift) {
      final shiftDate = DateTime(
        shift.date.year,
        shift.date.month,
        shift.date.day,
      );
      return shiftDate.isAtSameMomentAs(today);
    }).toList();

    debugPrint(
      'Checking shifts at ${DateTime.now()}: ${todayShifts.length} shifts today',
    );

    // Morning reminder logic - only at 11 AM hour
    if (now.hour == 11) {
      final lastNotificationDate = prefs.getString(_lastNotificationDateKey);
      final todayString = '${today.year}-${today.month}-${today.day}';

      // Only send once per day and only if no shifts logged
      if (lastNotificationDate != todayString && todayShifts.isEmpty) {
        await _sendMorningReminder();
        await prefs.setString(_lastNotificationDateKey, todayString);
        debugPrint('Morning reminder sent at ${DateTime.now()}');
      }
    }

    // End-of-day rest day message - only at 10 PM hour
    if (now.hour == 22) {
      final lastRestDayDate = prefs.getString(_lastRestDayNotificationKey);
      final todayString = '${today.year}-${today.month}-${today.day}';

      // Only send once per day and only if no shifts logged
      if (lastRestDayDate != todayString && todayShifts.isEmpty) {
        await _sendEveningRestDayMessage();
        await prefs.setString(_lastRestDayNotificationKey, todayString);
        debugPrint('Evening rest day message sent at ${DateTime.now()}');
      }
    }
  }

  /// Send morning reminder asking if user forgot to log shift or if it's a rest day
  Future<void> _sendMorningReminder() async {
    // Get language preference
    final prefs = await SharedPreferences.getInstance();
    final isTr = (prefs.getString('selected_language') ?? 'en') == 'tr';

    final messagesEn = [
      'Did you forget to log your shift, or is today your rest day? 🤔',
      'No shift logged yet - working today or taking a break? 💭',
      'Is today a work day or rest day? Don\'t forget to track if working! ⏰',
      'Quick check: Are you working today or is it a rest day? 📝',
      'Forgot to log a shift or enjoying a day off? 🌟',
    ];

    final messagesTr = [
      'Vardiyayı kaydetmeyi unuttun mu, yoksa bugün izin günü mü? 🤔',
      'Henüz vardiya kaydı yok - bugün çalışıyor musun yoksa mola mı? 💭',
      'Bugün iş günü mü yoksa izin günü mü? Çalışıyorsan kaydetmeyi unutma! ⏰',
      'Hızlı kontrol: Bugün çalışıyor musun yoksa izin günü mü? 📝',
      'Vardiya kaydetmeyi unuttun mu yoksa izin gününün tadını mı çıkarıyorsun? 🌟',
    ];

    final messageList = isTr ? messagesTr : messagesEn;
    final randomMessage =
        messageList[DateTime.now().millisecond % messageList.length];
    final title = isTr ? 'EarnTab Günlük Kontrol' : 'EarnTab Check-in';

    await _localNotifications.show(
      1001, // Morning reminder ID
      title,
      randomMessage,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'morning_reminders',
          'Morning Reminders',
          channelDescription: 'Morning shift check reminders',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          icon: '@mipmap/ic_launcher',
          color: Color(0xFF2196F3),
          playSound: true,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );

    debugPrint('Morning reminder sent at ${DateTime.now()}');
  }

  /// Send evening rest day confirmation message
  Future<void> _sendEveningRestDayMessage() async {
    // Localize by selected_language in SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    final isTr = (prefs.getString('selected_language') ?? 'en') == 'tr';

    final messagesEn = [
      "Today looked like an off day. Rest well! 😌",
      "No shifts today — enjoy your evening and recharge! 🌙",
      "Hope you had a relaxing day off. Have a good night! 🌟",
    ];
    final messagesTr = [
      "Bugün off day gibiydi. İyi dinlenmeler! 😌",
      "Bugün vardiya yok — akşamın tadını çıkar, enerjini topla! 🌙",
      "Umarım dinlendirici bir gün olmuştur. İyi geceler! 🌟",
    ];

    final list = isTr ? messagesTr : messagesEn;
    final randomMessage = list[DateTime.now().millisecond % list.length];
    final title = isTr ? 'EarnTab • İzin Günü' : 'EarnTab • Rest Day';

    await _localNotifications.show(
      1002, // Evening rest day ID
      title,
      randomMessage,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'evening_reminders',
          'Evening Rest Day Messages',
          channelDescription: 'Evening rest day confirmation messages',
          importance: Importance.low,
          priority: Priority.low,
          icon: '@mipmap/ic_launcher',
          color: Color(0xFF4CAF50),
          playSound: false, // Gentle, no sound
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: false,
          presentSound: false, // Gentle, no sound
        ),
      ),
    );

    debugPrint('Evening rest day message sent at ${DateTime.now()}');
  }

  /// Manually trigger check (for testing or when app becomes active)
  Future<void> triggerManualCheck(List<Shift> allShifts) async {
    await checkShiftsAndNotify(allShifts);
  }

  /// Cancel all smart notifications
  Future<void> cancelAllNotifications() async {
    // Cancel old notification IDs (backward compatibility)
    await _localNotifications.cancel(1001); // Morning reminder
    await _localNotifications.cancel(1002); // Evening rest day
    await _localNotifications.cancel(2001); // Old morning
    await _localNotifications.cancel(2002); // Old evening

    // Cancel all scheduled notifications for next 60 days
    for (int i = 0; i < 60; i++) {
      await _localNotifications.cancel(3000 + i); // Morning notifications
      await _localNotifications.cancel(4000 + i); // Evening notifications
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_lastNotificationDateKey);
    await prefs.remove(_lastRestDayNotificationKey);

    debugPrint('All smart notifications cancelled');
  }

  /// Schedule specific time-based notifications for next 30 days
  Future<void> scheduleTimeBasedNotifications() async {
    if (!_isInitialized) await initialize();

    // Cancel existing scheduled notifications (clear all future notifications)
    for (int i = 0; i < 60; i++) {
      await _localNotifications.cancel(3000 + i); // Morning notifications
      await _localNotifications.cancel(4000 + i); // Evening notifications
    }

    final prefs = await SharedPreferences.getInstance();
    final isTr = (prefs.getString('selected_language') ?? 'en') == 'tr';

    // Get current timezone
    final String timeZoneName = await _getCurrentTimeZone();
    tz.setLocalLocation(tz.getLocation(timeZoneName));

    // Schedule notifications for the next 30 days
    for (int dayOffset = 0; dayOffset < 30; dayOffset++) {
      final targetDate = DateTime.now().add(Duration(days: dayOffset));

      // Morning notification (11:00 AM)
      final morningTime = tz.TZDateTime(
        tz.local,
        targetDate.year,
        targetDate.month,
        targetDate.day,
        11,
        0,
      );

      // Evening notification (10:00 PM)
      final eveningTime = tz.TZDateTime(
        tz.local,
        targetDate.year,
        targetDate.month,
        targetDate.day,
        22,
        0,
      );

      // Only schedule future notifications
      final now = tz.TZDateTime.now(tz.local);

      if (morningTime.isAfter(now)) {
        // Morning reminder messages
        final morningMessagesEn = [
          'Did you forget to log your shift, or is today your rest day? 🤔',
          'No shift logged yet - working today or taking a break? 💭',
          'Is today a work day or rest day? Don\'t forget to track if working! ⏰',
          'Quick check: Are you working today or is it a rest day? 📝',
          'Forgot to log a shift or enjoying a day off? 🌟',
        ];
        final morningMessagesTr = [
          'Vardiyayı kaydetmeyi unuttun mu, yoksa bugün izin günü mü? 🤔',
          'Henüz vardiya kaydı yok - bugün çalışıyor musun yoksa mola mı? 💭',
          'Bugün iş günü mü yoksa izin günü mü? Çalışıyorsan kaydetmeyi unutma! ⏰',
          'Hızlı kontrol: Bugün çalışıyor musun yoksa izin günü mü? 📝',
          'Vardiya kaydetmeyi unuttun mu yoksa izin gününün tadını mı çıkarıyorsun? 🌟',
        ];

        final morningList = isTr ? morningMessagesTr : morningMessagesEn;
        final morningMessage = morningList[dayOffset % morningList.length];
        final morningTitle = isTr
            ? 'EarnTab Günlük Kontrol'
            : 'EarnTab Daily Check';

        await _localNotifications.zonedSchedule(
          3000 + dayOffset,
          morningTitle,
          morningMessage,
          morningTime,
          NotificationDetails(
            android: AndroidNotificationDetails(
              'morning_reminders',
              'Morning Reminders',
              channelDescription: 'Daily morning check reminders',
              importance:
                  Importance.high, // Changed to high for better delivery
              priority: Priority.high, // Changed to high priority
              icon: '@mipmap/ic_launcher',
              color: const Color(0xFF2196F3),
              playSound: true,
              enableVibration: true,
              channelShowBadge: true,
              // Set visibility to public so it shows on lock screen
              visibility: NotificationVisibility.public,
            ),
            iOS: const DarwinNotificationDetails(
              presentAlert: true,
              presentBadge: true,
              presentSound: true,
              interruptionLevel:
                  InterruptionLevel.timeSensitive, // High priority for iOS
            ),
          ),
          androidScheduleMode: AndroidScheduleMode
              .exactAllowWhileIdle, // Changed for exact timing
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: null, // Don't repeat, schedule exact time
        );
      }

      if (eveningTime.isAfter(now)) {
        // Evening rest day messages
        final eveningMessagesEn = [
          "Today looked like an off day. Rest well! 😌",
          "No shifts today — enjoy your evening and recharge! 🌙",
          "Hope you had a relaxing day off. Have a good night! 🌟",
          "Looks like you took a well-deserved break today! 💤",
          "Rest day vibes — sleep tight and recharge! ⭐",
        ];
        final eveningMessagesTr = [
          "Bugün off day gibiydi. İyi dinlenmeler! 😌",
          "Bugün vardiya yok — akşamın tadını çıkar, enerjini topla! 🌙",
          "Umarım dinlendirici bir gün olmuştur. İyi geceler! 🌟",
          "Görünüşe göre bugün hak ettiğin bir mola aldın! 💤",
          "İzin günü havası — iyi uykular ve enerji topla! ⭐",
        ];

        final eveningList = isTr ? eveningMessagesTr : eveningMessagesEn;
        final eveningMessage = eveningList[dayOffset % eveningList.length];
        final eveningTitle = isTr
            ? 'EarnTab • İzin Günü'
            : 'EarnTab • Rest Day';

        await _localNotifications.zonedSchedule(
          4000 + dayOffset,
          eveningTitle,
          eveningMessage,
          eveningTime,
          NotificationDetails(
            android: AndroidNotificationDetails(
              'evening_reminders',
              'Evening Rest Day Messages',
              channelDescription: 'Evening rest day confirmation messages',
              importance:
                  Importance.defaultImportance, // Medium importance for evening
              priority: Priority.defaultPriority,
              icon: '@mipmap/ic_launcher',
              color: const Color(0xFF4CAF50),
              playSound: true, // Enable sound for evening too
              enableVibration: false, // No vibration for evening
              channelShowBadge: true,
              visibility: NotificationVisibility.public,
            ),
            iOS: const DarwinNotificationDetails(
              presentAlert: true,
              presentBadge: false,
              presentSound: true, // Enable sound for evening
              interruptionLevel:
                  InterruptionLevel.passive, // Lower priority for iOS evening
            ),
          ),
          androidScheduleMode: AndroidScheduleMode
              .exactAllowWhileIdle, // Changed for exact timing
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: null, // Don't repeat, schedule exact time
        );
      }
    }

    debugPrint(
      'Time-based notifications scheduled for next 30 days with exact timing',
    );
  }

  /// Manually refresh notifications (call this periodically)
  Future<void> refreshNotifications() async {
    if (!_isInitialized) await initialize();

    debugPrint('Manually refreshing notifications...');
    await scheduleTimeBasedNotifications();
  }

  /// Get count of pending notifications (for debugging)
  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return await _localNotifications.pendingNotificationRequests();
  }

  /// Get current timezone
  Future<String> _getCurrentTimeZone() async {
    // For simplicity, use local timezone
    // You can enhance this to get actual device timezone
    try {
      // Try to get the system timezone
      final String timeZoneName = DateTime.now().timeZoneName;

      // Map common timezone abbreviations to IANA timezone names
      // This is a simplified mapping - you may need to expand based on your users' locations
      final Map<String, String> tzMap = {
        'EST': 'America/New_York',
        'EDT': 'America/New_York',
        'CST': 'America/Chicago',
        'CDT': 'America/Chicago',
        'MST': 'America/Denver',
        'MDT': 'America/Denver',
        'PST': 'America/Los_Angeles',
        'PDT': 'America/Los_Angeles',
        'GMT': 'Europe/London',
        'BST': 'Europe/London',
        'CET': 'Europe/Berlin',
        'CEST': 'Europe/Berlin',
        'EET': 'Europe/Istanbul',
        'EEST': 'Europe/Istanbul',
        'TRT': 'Europe/Istanbul', // Turkey Time
        '+03': 'Europe/Istanbul', // Turkey UTC+3
      };

      // Return mapped timezone or default
      return tzMap[timeZoneName] ??
          'Europe/Istanbul'; // Default to Istanbul for Turkish app
    } catch (e) {
      debugPrint('Error getting timezone: $e');
      return 'Europe/Istanbul'; // Default fallback
    }
  }

  /// Dispose resources
  void dispose() {
    _dailyCheckTimer?.cancel();
  }
}
