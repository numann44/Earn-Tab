import 'package:flutter/foundation.dart';
import '../../models/shift.dart';
import '../../models/earning_goal.dart';
import '../../models/expense.dart';
import '../push_notification_service.dart';
import '../smart_notification_service.dart';
import '../goal_notification_service.dart';
import '../planned_shift_notification_service.dart';
import '../daily_reminder_service.dart';
import '../shift_timer_notification_service.dart';

/// Tüm bildirim servislerini yöneten facade sınıfı
///
/// Bu sınıf, dağınık bildirim servislerini tek bir noktadan yönetmeyi sağlar.
class NotificationManager {
  static final NotificationManager _instance = NotificationManager._internal();

  factory NotificationManager() => _instance;

  NotificationManager._internal();

  // Alt servisler
  final PushNotificationService _pushService = PushNotificationService();
  final SmartNotificationService _smartService = SmartNotificationService();
  final GoalNotificationService _goalService = GoalNotificationService();
  final PlannedShiftNotificationService _plannedShiftService =
      PlannedShiftNotificationService();
  final ShiftTimerNotificationService _shiftTimerService =
      ShiftTimerNotificationService();

  bool _isInitialized = false;

  /// Tüm bildirim servislerini başlat
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Push notification service
      await _pushService.initialize();

      // Smart notification service
      await _smartService.initialize();

      // Goal notification service
      await _goalService.initialize();

      // Planned shift notification service
      await _plannedShiftService.initialize();

      // Shift timer notification service
      await _shiftTimerService.initialize();

      // Daily reminder service (static)
      DailyReminderService.initialize();

      _isInitialized = true;
      debugPrint('NotificationManager: All services initialized');
    } catch (e) {
      debugPrint('NotificationManager: Initialization error - $e');
    }
  }

  /// Servisleri yeniden başlat
  Future<void> reinitialize() async {
    _isInitialized = false;
    await initialize();
  }

  // ===== Shift Notifications =====

  /// Vardiya değişikliklerini bildir ve bildirimleri güncelle
  Future<void> onShiftsUpdated(List<Shift> shifts) async {
    try {
      // Smart notification kontrolü
      await _smartService.checkShiftsAndNotify(shifts);

      // Planlı vardiya hatırlatıcıları
      final plannedShifts = shifts
          .where((s) => s.isPlannedShift && s.hourlyRate == 0)
          .toList();
      await _plannedShiftService.scheduleMultiplePlannedShiftReminders(
        plannedShifts,
      );

      // Tamamlanmış planlı vardiyaların hatırlatıcılarını iptal et
      final completedPlanned = shifts
          .where((s) => s.isPlannedShift && s.hourlyRate > 0)
          .toList();
      for (final shift in completedPlanned) {
        await _plannedShiftService.cancelPlannedShiftReminder(shift.id);
      }
    } catch (e) {
      debugPrint('NotificationManager: onShiftsUpdated error - $e');
    }
  }

  /// Tek vardiya için hatırlatıcı planla
  Future<void> scheduleShiftReminder(Shift shift) async {
    if (shift.isPlannedShift) {
      await _plannedShiftService.schedulePlannedShiftReminder(shift);
    }
  }

  /// Vardiya hatırlatıcısını iptal et
  Future<void> cancelShiftReminder(String shiftId) async {
    await _plannedShiftService.cancelPlannedShiftReminder(shiftId);
  }

  // ===== Goal Notifications =====

  /// Hedef ilerleme bildirimi kontrolü
  Future<void> checkGoalProgress({
    required List<EarningGoal> goals,
    required List<Shift> shifts,
    required List<Expense> expenses,
  }) async {
    try {
      await _goalService.checkGoalProgressReminder(
        goals: goals,
        shifts: shifts,
        expenses: expenses,
      );
    } catch (e) {
      debugPrint('NotificationManager: checkGoalProgress error - $e');
    }
  }

  // ===== Smart Notifications =====

  /// Smart bildirimleri yenile
  Future<void> refreshSmartNotifications() async {
    try {
      await _smartService.refreshNotifications();
    } catch (e) {
      debugPrint('NotificationManager: refreshSmartNotifications error - $e');
    }
  }

  /// Vardiya durumuna göre smart bildirim kontrolü
  Future<void> checkShiftsAndNotify(List<Shift> shifts) async {
    try {
      await _smartService.checkShiftsAndNotify(shifts);
    } catch (e) {
      debugPrint('NotificationManager: checkShiftsAndNotify error - $e');
    }
  }

  // ===== General Operations =====

  /// Tüm bildirimleri iptal et
  Future<void> cancelAllNotifications() async {
    try {
      // Planlı vardiya hatırlatıcıları iptal edilebilir
      // Not: cancelAllReminders metodu varsa çağrılır
      // await _plannedShiftService.cancelAllReminders();
    } catch (e) {
      debugPrint('NotificationManager: cancelAllNotifications error - $e');
    }
  }

  /// Uygulama ön plana geldiğinde çağrılır
  Future<void> onAppResumed() async {
    await refreshSmartNotifications();
  }

  /// Uygulama arka plana geçtiğinde çağrılır
  Future<void> onAppPaused() async {
    // Gerekirse state kaydetme işlemleri
  }

  // ===== Shift Timer Notifications =====

  /// Aktif vardiya bildirimini göster
  Future<void> showActiveShiftNotification(
    DateTime startTime, {
    double hourlyRate = 0.0,
  }) async {
    try {
      await _shiftTimerService.showActiveShiftNotification(
        startTime,
        hourlyRate: hourlyRate,
      );
    } catch (e) {
      debugPrint('NotificationManager: showActiveShiftNotification error - $e');
    }
  }

  /// Aktif vardiya bildirimini iptal et
  Future<void> cancelActiveShiftNotification() async {
    try {
      await _shiftTimerService.cancelActiveShiftNotification();
    } catch (e) {
      debugPrint(
        'NotificationManager: cancelActiveShiftNotification error - $e',
      );
    }
  }

  // ===== Getters for direct access (gerekirse) =====

  PushNotificationService get pushService => _pushService;
  SmartNotificationService get smartService => _smartService;
  GoalNotificationService get goalService => _goalService;
  PlannedShiftNotificationService get plannedShiftService =>
      _plannedShiftService;
  ShiftTimerNotificationService get shiftTimerService => _shiftTimerService;
}
