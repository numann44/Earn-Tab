import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/shift.dart';
import '../services/smart_notification_service.dart';
import '../services/planned_shift_notification_service.dart';

class ShiftProvider extends ChangeNotifier {
  List<Shift> _shifts = [];
  DateTime _selectedWeek = DateTime.now();

  List<Shift> get shifts => _shifts;
  DateTime get selectedWeek => _selectedWeek;

  ShiftProvider() {
    loadShifts();
  }

  // Get shifts for current week
  List<Shift> get currentWeekShifts {
    final startOfWeek = _getStartOfWeek(_selectedWeek);
    final endOfWeek = startOfWeek.add(const Duration(days: 6));

    return _shifts.where((shift) {
      return shift.date.isAfter(
            startOfWeek.subtract(const Duration(days: 1)),
          ) &&
          shift.date.isBefore(endOfWeek.add(const Duration(days: 1)));
    }).toList()..sort((a, b) => a.date.compareTo(b.date));
  }

  // Get shifts for a specific day
  List<Shift> getShiftsForDay(DateTime day) {
    return _shifts.where((shift) {
      return shift.date.year == day.year &&
          shift.date.month == day.month &&
          shift.date.day == day.day;
    }).toList();
  }

  // Get week days
  List<DateTime> get weekDays {
    final startOfWeek = _getStartOfWeek(_selectedWeek);
    return List.generate(7, (index) {
      final date = startOfWeek.add(Duration(days: index));
      // DateTime automatically handles month/year transitions correctly
      return DateTime(date.year, date.month, date.day);
    });
  }

  DateTime _getStartOfWeek(DateTime date) {
    // Monday as start of week
    final dayOfWeek = date.weekday;
    return date.subtract(Duration(days: dayOfWeek - 1));
  }

  // Statistics
  double get totalHours {
    return _shifts.fold(0, (total, shift) => total + shift.workingHours);
  }

  double get totalEarnings {
    return _shifts.fold(0, (total, shift) => total + shift.totalEarnings);
  }

  double get totalTips {
    return _shifts.fold(0, (total, shift) => total + shift.tips);
  }

  double get totalSalary {
    return _shifts.fold(0, (total, shift) => total + shift.salary);
  }

  // Get statistics for current month
  Map<String, double> get monthlyStats {
    final now = DateTime.now();
    final monthShifts = _shifts.where((shift) {
      return shift.date.year == now.year && shift.date.month == now.month;
    }).toList();

    return {
      'hours': monthShifts.fold(
        0,
        (total, shift) => total + shift.workingHours,
      ),
      'earnings': monthShifts.fold(
        0,
        (total, shift) => total + shift.totalEarnings,
      ),
      'tips': monthShifts.fold(0, (total, shift) => total + shift.tips),
      'salary': monthShifts.fold(0, (total, shift) => total + shift.salary),
    };
  }

  // Get statistics for last month
  Map<String, double> get lastMonthStats {
    final now = DateTime.now();
    final lastMonth = DateTime(now.year, now.month - 1);
    final monthShifts = _shifts.where((shift) {
      return shift.date.year == lastMonth.year &&
          shift.date.month == lastMonth.month;
    }).toList();

    return {
      'hours': monthShifts.fold(
        0,
        (total, shift) => total + shift.workingHours,
      ),
      'earnings': monthShifts.fold(
        0,
        (total, shift) => total + shift.totalEarnings,
      ),
      'tips': monthShifts.fold(0, (total, shift) => total + shift.tips),
      'salary': monthShifts.fold(0, (total, shift) => total + shift.salary),
    };
  }

  // Add shift
  void addShift(Shift shift) {
    _shifts.add(shift);
    saveShifts();
    notifyListeners();
    _refreshNotifications();
  }

  // Add planned shift
  void addPlannedShift(
    DateTime date,
    String plannedStartTime,
    String plannedEndTime,
  ) {
    final plannedShift = Shift(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      date: date,
      workingHours: 0, // Planned shift doesn't have exact hours yet
      hourlyRate: 0, // Will be filled when converting to actual shift
      isPlannedShift: true,
      plannedStartTime: plannedStartTime,
      plannedEndTime: plannedEndTime,
      notes: 'Planned shift - details to be filled later',
    );
    _shifts.add(plannedShift);
    saveShifts();
    notifyListeners();
    _refreshNotifications();
  }

  // Update shift
  void updateShift(String id, Shift updatedShift) {
    final index = _shifts.indexWhere((shift) => shift.id == id);
    if (index != -1) {
      _shifts[index] = updatedShift;
      saveShifts();
      notifyListeners();
      _refreshNotifications();
    }
  }

  // Delete shift
  void deleteShift(String id) {
    _shifts.removeWhere((shift) => shift.id == id);
    saveShifts();
    notifyListeners();
    _refreshNotifications();
  }

  // Change selected week
  void changeWeek(DateTime date) {
    _selectedWeek = date;
    notifyListeners();
  }

  // Move to next week
  void nextWeek() {
    _selectedWeek = _selectedWeek.add(const Duration(days: 7));
    notifyListeners();
  }

  // Move to previous week
  void previousWeek() {
    _selectedWeek = _selectedWeek.subtract(const Duration(days: 7));
    notifyListeners();
  }

  // Reset to current week
  void resetToCurrentWeek() {
    _selectedWeek = DateTime.now();
    notifyListeners();
  }

  // Save shifts to local storage
  Future<void> saveShifts() async {
    final prefs = await SharedPreferences.getInstance();
    final shiftsJson = _shifts.map((shift) => shift.toJson()).toList();
    await prefs.setString('shifts', json.encode(shiftsJson));
  }

  // Trigger notification services after any shift change
  Future<void> _refreshNotifications() async {
    try {
      // Initialize services (safe to call multiple times)
      await SmartNotificationService().initialize();
      await PlannedShiftNotificationService().initialize();

      // Daily checks (morning/off-day windows)
      await SmartNotificationService().checkShiftsAndNotify(_shifts);

      // Planned shift reminders: schedule for planned shifts needing details, cancel for others
      final plannedNeedingDetails = _shifts
          .where((s) => s.isPlannedShift && s.hourlyRate == 0)
          .toList();
      await PlannedShiftNotificationService()
          .scheduleMultiplePlannedShiftReminders(plannedNeedingDetails);

      final plannedCompleted = _shifts
          .where((s) => s.isPlannedShift && s.hourlyRate > 0)
          .toList();
      for (final s in plannedCompleted) {
        await PlannedShiftNotificationService().cancelPlannedShiftReminder(
          s.id,
        );
      }
    } catch (e) {
      debugPrint('Notification refresh error: $e');
    }
  }

  // Load shifts from local storage
  Future<void> loadShifts() async {
    final prefs = await SharedPreferences.getInstance();
    final shiftsString = prefs.getString('shifts');
    if (shiftsString != null) {
      final shiftsList = json.decode(shiftsString) as List;
      _shifts = shiftsList
          .map((shiftJson) => Shift.fromJson(shiftJson))
          .toList();
      notifyListeners();
    }
  }
}
