import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart'; // Add this for Color class
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import 'dart:async';
import 'dart:io' show Platform;
import 'package:permission_handler/permission_handler.dart';
import '../models/earning_goal.dart';
import '../models/shift.dart';
import '../models/expense.dart';

class GoalNotificationService {
  static final GoalNotificationService _instance =
      GoalNotificationService._internal();
  factory GoalNotificationService() => _instance;
  GoalNotificationService._internal();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;
  Timer? _progressTimer;

  Future<void> initialize() async {
    if (_isInitialized) return;

    // Timezone init for zoned schedules
    tz_data.initializeTimeZones();

    // Android initialization
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // iOS initialization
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

    // Create notification channel for Android
    if (!kIsWeb) {
      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        'goal_progress_notifications',
        'Goal Progress Reminders',
        description: 'Regular progress updates on your earning goals',
        importance: Importance.high,
        playSound: true,
      );

      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.createNotificationChannel(channel);
      try {
        await androidPlugin?.requestNotificationsPermission();
      } catch (_) {}
      try {
        await androidPlugin?.requestExactAlarmsPermission();
      } catch (_) {}
    }

    _isInitialized = true;

    // Do not start in-app timers; rely on scheduled one-shots instead.
  }

  // Store current data and refresh scheduled notifications (bi-daily at 21:00 by default)
  Future<void> checkGoalProgressReminder({
    required List<EarningGoal> goals,
    required List<Shift> shifts,
    required List<Expense> expenses,
  }) async {
    if (!_isInitialized) await initialize();

    // Save current data to SharedPreferences for periodic use
    await _saveProgressData(goals, shifts, expenses);

    // Refresh upcoming schedules so content reflects latest snapshot
    await scheduleBiDailyReminders(hour: 21, minute: 0);
  }

  // Calculate current progress for a goal (net earnings)
  double _calculateGoalProgress(
    EarningGoal goal,
    List<Shift> shifts,
    List<Expense> expenses,
  ) {
    // Calculate total earnings from all shifts
    final totalEarnings = shifts.fold(
      0.0,
      (total, shift) => total + shift.estimatedEarnings,
    );

    // Calculate total expenses
    final totalExpenses = expenses.fold(
      0.0,
      (total, expense) => total + expense.amount,
    );

    // Return net earnings (earnings - expenses)
    return totalEarnings - totalExpenses;
  }

  // Start bi-daily reminders at a fixed hour (default 21:00). Uses one-shot schedules for the next N days.
  // Call this whenever goal/shift/expense data changes to refresh upcoming notifications.
  Future<void> scheduleBiDailyReminders({
    int hour = 21,
    int minute = 0,
    int daysToSchedule = 60,
  }) async {
    // Cancel old scheduled IDs in our range
    await cancelScheduledBiDailyReminders();

    // We don't rely on timers anymore; we schedule one-shot notifications for the next X days.
    final now = DateTime.now();
    var start = DateTime(now.year, now.month, now.day, hour, minute);

    // Align start to the next occurrence at or after now
    if (!start.isAfter(now)) {
      start = start.add(const Duration(days: 1));
    }

    // To make it "every 2 days", only schedule on alternating days from the aligned start
    // We'll schedule at indices 0,2,4,... up to daysToSchedule
    final prefs = await SharedPreferences.getInstance();
    final targetAmount = prefs.getDouble('goal_target_amount') ?? 0;
    final currentProgress = prefs.getDouble('goal_current_progress') ?? 0;
    final percentage = prefs.getDouble('goal_percentage') ?? 0;

    final isTr = (prefs.getString('selected_language') ?? 'en') == 'tr';

    // If there is no goal, send the "no goal yet" message
    final (titleBase, messageBase) = targetAmount <= 0
        ? _getNoGoalMessage(isTr)
        : _getMotivationalMessageLocalized(
            percentage,
            targetAmount,
            currentProgress,
            isTr,
          );

    // Skip notification if message is empty (for low percentages)
    if (titleBase.isEmpty || messageBase.isEmpty) {
      debugPrint(
        'Skipping goal notification for low progress (${percentage.toStringAsFixed(1)}%)',
      );
      return;
    }

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          'goal_progress_notifications',
          'Goal Progress Reminders',
          channelDescription: 'Regular progress updates on your earning goals',
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
          channelShowBadge: true,
          visibility: NotificationVisibility.public, // Show on lock screen
          icon: '@mipmap/ic_launcher',
          color: Color(0xFF9C27B0), // Purple for goals
        );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      interruptionLevel: InterruptionLevel.active, // Medium priority for iOS
    );

    const NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    for (int i = 0; i < daysToSchedule; i += 2) {
      final scheduled = start.add(Duration(days: i));
      final id = 9100 + i; // Unique ID range for bi-daily goal reminders
      await _localNotifications.zonedSchedule(
        id,
        titleBase,
        messageBase,
        _toLocalTZ(scheduled),
        notificationDetails,
        androidScheduleMode: AndroidScheduleMode
            .exactAllowWhileIdle, // Exact timing even in idle
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: null, // one-shot
        payload: 'goal_progress',
      );
      debugPrint('Scheduled goal reminder $id at $scheduled');
    }
  }

  // Cancel the scheduled bi-daily goal reminders we create in scheduleBiDailyReminders
  Future<void> cancelScheduledBiDailyReminders() async {
    for (int i = 0; i < 120; i += 2) {
      await _localNotifications.cancel(9100 + i);
    }
  }

  // Convert a DateTime to local tz.TZDateTime
  tz.TZDateTime _toLocalTZ(DateTime dt) {
    return tz.TZDateTime.from(dt, tz.local);
  }

  // Update stored progress snapshot.
  Future<void> _saveProgressData(
    List<EarningGoal> goals,
    List<Shift> shifts,
    List<Expense> expenses,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    if (goals.isNotEmpty) {
      final goal = goals.first; // Use first goal for now
      final progress = _calculateGoalProgress(goal, shifts, expenses);
      final percentage = goal.targetAmount > 0
          ? (progress / goal.targetAmount * 100)
          : 0.0;

      await prefs.setDouble('goal_target_amount', goal.targetAmount);
      await prefs.setDouble('goal_current_progress', progress);
      await prefs.setDouble('goal_percentage', percentage);
    } else {
      await prefs.setDouble('goal_target_amount', 0);
      await prefs.setDouble('goal_current_progress', 0);
      await prefs.setDouble('goal_percentage', 0);
    }
  }

  // Localized motivational message selector by percentage
  (String, String) _getMotivationalMessageLocalized(
    double percentage,
    double targetAmount,
    double currentProgress,
    bool isTr,
  ) {
    final remaining = targetAmount - currentProgress;
    final p = percentage.clamp(0, 100);

    // Don't send notifications for very low progress (0-10%)
    if (p < 10) {
      return ('', ''); // Empty means skip notification
    }

    if (p >= 100) {
      return (
        isTr ? '🎉 Hedef Tamamlandı!' : '🎉 Goal Completed!',
        isTr
            ? 'Harika! Hedefinize ulaştınız! 🏆 Yeni bir hedef belirleme zamanı.'
            : 'Amazing! You\'ve reached your goal! 🏆 Time to set a new target.',
      );
    } else if (p >= 90) {
      return (
        isTr
            ? '🔥 Son Aşama - %${p.toInt()}'
            : '🔥 Final Stage - ${p.toInt()}%',
        isTr
            ? '%${p.toInt()} tamamlandı! Sadece \$${remaining.toStringAsFixed(0)} kaldı! Son spurt zamanı! 💪'
            : '${p.toInt()}% completed! Only \$${remaining.toStringAsFixed(0)} left! Final push! 💪',
      );
    } else if (p >= 80) {
      return (
        isTr
            ? '💪 Harika Gidişat - %${p.toInt()}'
            : '💪 Great Progress - ${p.toInt()}%',
        isTr
            ? '%${p.toInt()} tamamlandı! \$${remaining.toStringAsFixed(0)} kaldı. Hedefine çok yaklaştın! 🚀'
            : '${p.toInt()}% completed! \$${remaining.toStringAsFixed(0)} remaining. You\'re so close! 🚀',
      );
    } else if (p >= 70) {
      return (
        isTr
            ? '🚀 İyi Momentum - %${p.toInt()}'
            : '🚀 Good Momentum - ${p.toInt()}%',
        isTr
            ? '%${p.toInt()} tamamlandı! \$${remaining.toStringAsFixed(0)} kaldı. Ritmin harika! 📈'
            : '${p.toInt()}% completed! \$${remaining.toStringAsFixed(0)} to go. Keep up the pace! 📈',
      );
    } else if (p >= 60) {
      return (
        isTr
            ? '📈 Sağlam İlerleme - %${p.toInt()}'
            : '📈 Solid Progress - ${p.toInt()}%',
        isTr
            ? '%${p.toInt()} tamamlandı! \$${remaining.toStringAsFixed(0)} kaldı. İstikrarlı gidiyorsun! 👏'
            : '${p.toInt()}% completed! \$${remaining.toStringAsFixed(0)} left. Steady progress! 👏',
      );
    } else if (p >= 50) {
      return (
        isTr
            ? '🔵 Yolun Yarısı - %${p.toInt()}'
            : '🔵 Halfway There - ${p.toInt()}%',
        isTr
            ? '%${p.toInt()} tamamlandı! \$${remaining.toStringAsFixed(0)} kaldı. Yarıyı geçtin! 💫'
            : '${p.toInt()}% completed! \$${remaining.toStringAsFixed(0)} remaining. Halfway done! 💫',
      );
    } else if (p >= 40) {
      return (
        isTr
            ? '🟢 Güzel İlerleme - %${p.toInt()}'
            : '🟢 Nice Progress - ${p.toInt()}%',
        isTr
            ? '%${p.toInt()} tamamlandı! \$${remaining.toStringAsFixed(0)} kaldı. Devam et! 🎯'
            : '${p.toInt()}% completed! \$${remaining.toStringAsFixed(0)} to go. Keep going! 🎯',
      );
    } else if (p >= 30) {
      return (
        isTr
            ? '🟡 Ritim Tutturuyor - %${p.toInt()}'
            : '🟡 Building Rhythm - ${p.toInt()}%',
        isTr
            ? '%${p.toInt()} tamamlandı! \$${remaining.toStringAsFixed(0)} kaldı. Tempo iyi! ⚡'
            : '${p.toInt()}% completed! \$${remaining.toStringAsFixed(0)} left. Good tempo! ⚡',
      );
    } else if (p >= 20) {
      return (
        isTr
            ? '🟠 İvme Kazanıyor - %${p.toInt()}'
            : '🟠 Gaining Momentum - ${p.toInt()}%',
        isTr
            ? '%${p.toInt()} tamamlandı! \$${remaining.toStringAsFixed(0)} kaldı. Güzel başlangıç! 🌟'
            : '${p.toInt()}% completed! \$${remaining.toStringAsFixed(0)} remaining. Good start! 🌟',
      );
    } else if (p >= 10) {
      return (
        isTr
            ? '🌱 İyi Başlangıç - %${p.toInt()}'
            : '🌱 Good Start - ${p.toInt()}%',
        isTr
            ? '%${p.toInt()} tamamlandı! \$${remaining.toStringAsFixed(0)} kaldı. İlk adım atıldı! 💪'
            : '${p.toInt()}% completed! \$${remaining.toStringAsFixed(0)} to go. First steps taken! 💪',
      );
    } else {
      // This case should not happen as we return early for p < 10
      return ('', '');
    }
  }

  // Localized message for no goal set
  (String, String) _getNoGoalMessage(bool isTr) {
    return isTr
        ? (
            '🎯 Hedef Belirleme Zamanı',
            'Henüz bir hedef eklememişsin. Hedefin olursa motivasyonun da artar! 🚀',
          )
        : (
            '🎯 Time to Set a Goal',
            'You haven\'t set a goal yet. Having a target keeps you motivated! 🚀',
          );
  }

  // Stop timers when disposing
  void dispose() {
    _progressTimer?.cancel();
  }
}
