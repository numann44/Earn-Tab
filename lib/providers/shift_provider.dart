import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/shift.dart';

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
      return shift.date.isAfter(startOfWeek.subtract(const Duration(days: 1))) &&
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
    return _shifts.fold(0, (sum, shift) => sum + shift.workingHours);
  }

  double get totalEarnings {
    return _shifts.fold(0, (sum, shift) => sum + shift.totalEarnings);
  }

  double get totalTips {
    return _shifts.fold(0, (sum, shift) => sum + shift.tips);
  }

  double get totalSalary {
    return _shifts.fold(0, (sum, shift) => sum + shift.salary);
  }

  // Get statistics for current month
  Map<String, double> get monthlyStats {
    final now = DateTime.now();
    final monthShifts = _shifts.where((shift) {
      return shift.date.year == now.year && shift.date.month == now.month;
    }).toList();

    return {
      'hours': monthShifts.fold(0, (sum, shift) => sum + shift.workingHours),
      'earnings': monthShifts.fold(0, (sum, shift) => sum + shift.totalEarnings),
      'tips': monthShifts.fold(0, (sum, shift) => sum + shift.tips),
      'salary': monthShifts.fold(0, (sum, shift) => sum + shift.salary),
    };
  }

  // Get statistics for last month
  Map<String, double> get lastMonthStats {
    final now = DateTime.now();
    final lastMonth = DateTime(now.year, now.month - 1);
    final monthShifts = _shifts.where((shift) {
      return shift.date.year == lastMonth.year && shift.date.month == lastMonth.month;
    }).toList();

    return {
      'hours': monthShifts.fold(0, (sum, shift) => sum + shift.workingHours),
      'earnings': monthShifts.fold(0, (sum, shift) => sum + shift.totalEarnings),
      'tips': monthShifts.fold(0, (sum, shift) => sum + shift.tips),
      'salary': monthShifts.fold(0, (sum, shift) => sum + shift.salary),
    };
  }

  // Add shift
  void addShift(Shift shift) {
    _shifts.add(shift);
    saveShifts();
    notifyListeners();
  }

  // Update shift
  void updateShift(String id, Shift updatedShift) {
    final index = _shifts.indexWhere((shift) => shift.id == id);
    if (index != -1) {
      _shifts[index] = updatedShift;
      saveShifts();
      notifyListeners();
    }
  }

  // Delete shift
  void deleteShift(String id) {
    _shifts.removeWhere((shift) => shift.id == id);
    saveShifts();
    notifyListeners();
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

  // Load shifts from local storage
  Future<void> loadShifts() async {
    final prefs = await SharedPreferences.getInstance();
    final shiftsString = prefs.getString('shifts');
    if (shiftsString != null) {
      final shiftsList = json.decode(shiftsString) as List;
      _shifts = shiftsList.map((shiftJson) => Shift.fromJson(shiftJson)).toList();
      notifyListeners();
    }
  }
}
