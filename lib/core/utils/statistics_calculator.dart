import '../../models/shift.dart';
import '../../models/expense.dart';

/// Utility class for calculating income, expenses, and net earnings
/// across different time periods (day, week, month, date range).
class StatisticsCalculator {
  final List<Shift> shifts;
  final List<Expense> expenses;

  StatisticsCalculator({required this.shifts, required this.expenses});

  // ============ HELPER FUNCTIONS ============

  /// Check if two dates are the same day
  bool isSameDay(DateTime day1, DateTime day2) {
    return day1.year == day2.year &&
        day1.month == day2.month &&
        day1.day == day2.day;
  }

  // ============ DAILY CALCULATIONS ============

  /// Get total income for a specific day
  double getTotalIncomeForDay(DateTime day) {
    return shifts
        .where((shift) => isSameDay(day, shift.date))
        .fold(0.0, (prev, shift) => prev + shift.estimatedEarnings);
  }

  /// Get total expenses for a specific day
  double getTotalExpenseForDay(DateTime day) {
    return expenses
        .where((expense) => isSameDay(day, expense.date))
        .fold(0.0, (prev, expense) => prev + expense.amount);
  }

  /// Get net earnings for a specific day
  double getNetEarningsForDay(DateTime day) {
    return getTotalIncomeForDay(day) - getTotalExpenseForDay(day);
  }

  /// Calculate today's net earnings
  double calculateTodayNetEarnings() {
    return getNetEarningsForDay(DateTime.now());
  }

  // ============ WEEKLY CALCULATIONS ============

  /// Get total income for a week starting from the given date
  double getTotalIncomeForWeek(DateTime startOfWeek) {
    DateTime endOfWeek = startOfWeek.add(const Duration(days: 6));
    return shifts
        .where(
          (shift) =>
              shift.date.isAfter(
                startOfWeek.subtract(const Duration(days: 1)),
              ) &&
              shift.date.isBefore(endOfWeek.add(const Duration(days: 1))),
        )
        .fold(0.0, (prev, shift) => prev + shift.estimatedEarnings);
  }

  /// Get total expenses for a week starting from the given date
  double getTotalExpenseForWeek(DateTime startOfWeek) {
    DateTime endOfWeek = startOfWeek.add(const Duration(days: 6));
    return expenses
        .where(
          (expense) =>
              expense.date.isAfter(
                startOfWeek.subtract(const Duration(days: 1)),
              ) &&
              expense.date.isBefore(endOfWeek.add(const Duration(days: 1))),
        )
        .fold(0.0, (prev, expense) => prev + expense.amount);
  }

  /// Get net earnings for a week
  double getNetEarningsForWeek(DateTime startOfWeek) {
    return getTotalIncomeForWeek(startOfWeek) -
        getTotalExpenseForWeek(startOfWeek);
  }

  /// Calculate this week's net earnings
  double calculateThisWeekNetEarnings() {
    DateTime now = DateTime.now();
    DateTime startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    return getNetEarningsForWeek(startOfWeek);
  }

  // ============ MONTHLY CALCULATIONS ============

  /// Get total income for a month
  double getTotalIncomeForMonth(DateTime month) {
    DateTime startOfMonth = DateTime(month.year, month.month, 1);
    DateTime endOfMonth = DateTime(month.year, month.month + 1, 0);
    return shifts
        .where(
          (shift) =>
              shift.date.isAfter(
                startOfMonth.subtract(const Duration(days: 1)),
              ) &&
              shift.date.isBefore(endOfMonth.add(const Duration(days: 1))),
        )
        .fold(0.0, (prev, shift) => prev + shift.estimatedEarnings);
  }

  /// Get total expenses for a month
  double getTotalExpenseForMonth(DateTime month) {
    DateTime startOfMonth = DateTime(month.year, month.month, 1);
    DateTime endOfMonth = DateTime(month.year, month.month + 1, 0);
    return expenses
        .where(
          (expense) =>
              expense.date.isAfter(
                startOfMonth.subtract(const Duration(days: 1)),
              ) &&
              expense.date.isBefore(endOfMonth.add(const Duration(days: 1))),
        )
        .fold(0.0, (prev, expense) => prev + expense.amount);
  }

  /// Get net earnings for a month
  double getNetEarningsForMonth(DateTime month) {
    return getTotalIncomeForMonth(month) - getTotalExpenseForMonth(month);
  }

  /// Calculate this month's net earnings
  double calculateThisMonthNetEarnings() {
    DateTime now = DateTime.now();
    DateTime startOfMonth = DateTime(now.year, now.month, 1);
    return getNetEarningsForMonth(startOfMonth);
  }

  // ============ DATE RANGE CALCULATIONS ============

  /// Get total income for a date range
  double getTotalIncomeForDateRange(DateTime startDate, DateTime endDate) {
    return shifts
        .where(
          (shift) =>
              !shift.date.isBefore(startDate) && !shift.date.isAfter(endDate),
        )
        .fold(0.0, (prev, shift) => prev + shift.estimatedEarnings);
  }

  /// Get total expenses for a date range
  double getTotalExpenseForDateRange(DateTime startDate, DateTime endDate) {
    return expenses
        .where(
          (expense) =>
              !expense.date.isBefore(startDate) &&
              !expense.date.isAfter(endDate),
        )
        .fold(0.0, (prev, expense) => prev + expense.amount);
  }

  /// Get net earnings for a date range
  double getNetEarningsForDateRange(DateTime startDate, DateTime endDate) {
    return getTotalIncomeForDateRange(startDate, endDate) -
        getTotalExpenseForDateRange(startDate, endDate);
  }

  // ============ CHART CALCULATIONS ============

  /// Calculate max Y value for charts
  double calculateMaxY() {
    if (shifts.isEmpty) return 100;

    double maxEarnings = shifts
        .map((s) => s.estimatedEarnings)
        .reduce((a, b) => a > b ? a : b);

    return (maxEarnings * 1.2).ceilToDouble();
  }

  /// Get expenses grouped by category
  Map<String, double> getExpensesByCategory() {
    Map<String, double> result = {};
    for (var expense in expenses) {
      result.update(
        expense.category,
        (value) => value + expense.amount,
        ifAbsent: () => expense.amount,
      );
    }
    return result;
  }
}
