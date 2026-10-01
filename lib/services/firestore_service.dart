import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/shift.dart';
import '../models/expense.dart';
import '../models/expense_limit.dart';
import '../models/earning_goal.dart';
import '../data/repositories/repositories.dart';
import '../core/di/injection.dart';
import 'notification/notification_manager.dart';
import 'earnings_stats_sync_service.dart';

/// Firestore işlemlerini yöneten servis
///
/// Bu sınıf artık repository'lere delege ediyor.
/// Eski kodla uyumluluk için stream getter'lar korunuyor.
class FirestoreService {
  static final FirestoreService _instance = FirestoreService._internal();

  factory FirestoreService() => _instance;

  FirestoreService._internal();

  // Repository referansları (lazy initialization)
  ShiftRepository? _shiftRepo;
  ExpenseRepository? _expenseRepo;
  GoalRepository? _goalRepo;
  ExpenseLimitRepository? _expenseLimitRepo;
  UserRepository? _userRepo;

  ShiftRepository get _shiftRepository {
    _shiftRepo ??= getIt.isRegistered<ShiftRepository>()
        ? getIt<ShiftRepository>()
        : ShiftRepository();
    return _shiftRepo!;
  }

  ExpenseRepository get _expenseRepository {
    _expenseRepo ??= getIt.isRegistered<ExpenseRepository>()
        ? getIt<ExpenseRepository>()
        : ExpenseRepository();
    return _expenseRepo!;
  }

  GoalRepository get _goalRepository {
    _goalRepo ??= getIt.isRegistered<GoalRepository>()
        ? getIt<GoalRepository>()
        : GoalRepository();
    return _goalRepo!;
  }

  ExpenseLimitRepository get _expenseLimitRepository {
    _expenseLimitRepo ??= getIt.isRegistered<ExpenseLimitRepository>()
        ? getIt<ExpenseLimitRepository>()
        : ExpenseLimitRepository();
    return _expenseLimitRepo!;
  }

  UserRepository get _userRepository {
    _userRepo ??= getIt.isRegistered<UserRepository>()
        ? getIt<UserRepository>()
        : UserRepository();
    return _userRepo!;
  }

  // ========== SHIFTS ==========

  /// Stream getter for shifts (eski kodla uyumluluk)
  Stream<List<Shift>> get shiftsStream => _shiftRepository.getShiftsStream();

  Stream<List<Shift>> getShifts() => _shiftRepository.getShiftsStream();

  Future<String> addShift(Shift shift) async {
    final result = await _shiftRepository.addShift(shift);
    await _refreshGoalProgressSnapshot();
    await _syncEarningsStats(shift.date); // Sync earnings stats
    return result.fold(
      onSuccess: (id) => id,
      onFailure: (msg, _) => throw Exception(msg),
    );
  }

  Future<Shift> addPlannedShift(
    DateTime date,
    String startTime,
    String endTime, {
    String? jobId,
    String? jobTitle,
  }) async {
    final result = await _shiftRepository.addPlannedShift(
      date: date,
      startTime: startTime,
      endTime: endTime,
      jobId: jobId,
      jobTitle: jobTitle,
    );
    return result.fold(
      onSuccess: (shift) => shift,
      onFailure: (msg, _) => throw Exception(msg),
    );
  }

  Future<void> updateShift(Shift updatedShift) async {
    final result = await _shiftRepository.updateShift(updatedShift);
    await _refreshGoalProgressSnapshot();
    await _syncEarningsStats(updatedShift.date); // Sync earnings stats
    result.onFailure((msg, _) => throw Exception(msg));
  }

  Future<void> deleteShift(String id) async {
    // Get shift date before deleting for stats sync
    final shiftResult = await _shiftRepository.getShiftById(id);
    final shiftDate = shiftResult.dataOrNull?.date;

    final result = await _shiftRepository.deleteShift(id);
    await _refreshGoalProgressSnapshot();

    // Sync earnings stats after deletion
    if (shiftDate != null) {
      await _syncEarningsStats(shiftDate);
    }

    result.onFailure((msg, _) => throw Exception(msg));
  }

  // ========== EXPENSES ==========

  /// Stream getter for expenses (eski kodla uyumluluk)
  Stream<List<Expense>> get expensesStream =>
      _expenseRepository.getExpensesStream();

  Stream<List<Expense>> getExpenses() => _expenseRepository.getExpensesStream();

  Future<String> addExpense(Expense expense) async {
    final result = await _expenseRepository.addExpense(expense);
    await _refreshGoalProgressSnapshot();
    return result.fold(
      onSuccess: (id) => id,
      onFailure: (msg, _) => throw Exception(msg),
    );
  }

  Future<void> updateExpense(Expense updatedExpense) async {
    final result = await _expenseRepository.updateExpense(updatedExpense);
    await _refreshGoalProgressSnapshot();
    result.onFailure((msg, _) => throw Exception(msg));
  }

  Future<void> deleteExpense(String id) async {
    final result = await _expenseRepository.deleteExpense(id);
    await _refreshGoalProgressSnapshot();
    result.onFailure((msg, _) => throw Exception(msg));
  }

  // ========== EXPENSE LIMITS ==========

  /// Stream getter for expense limits
  Stream<List<ExpenseLimit>> get expenseLimitsStream =>
      _expenseLimitRepository.getLimitsStream();

  Stream<List<ExpenseLimit>> getExpenseLimits() =>
      _expenseLimitRepository.getLimitsStream();

  Future<String> addExpenseLimit(ExpenseLimit expenseLimit) async {
    final result = await _expenseLimitRepository.addOrUpdateLimit(expenseLimit);
    return result.fold(
      onSuccess: (id) => id,
      onFailure: (msg, _) => throw Exception(msg),
    );
  }

  Future<void> updateExpenseLimit(ExpenseLimit updatedExpenseLimit) async {
    final result = await _expenseLimitRepository.updateLimit(
      updatedExpenseLimit,
    );
    result.onFailure((msg, _) => throw Exception(msg));
  }

  Future<void> deleteExpenseLimit(String id) async {
    final result = await _expenseLimitRepository.deleteLimit(id);
    result.onFailure((msg, _) => throw Exception(msg));
  }

  Future<bool> wouldExceedLimit(String category, double amount) async {
    final expensesResult = await _expenseRepository.getExpenses();
    if (expensesResult.isFailure) return false;

    final result = await _expenseLimitRepository.wouldExceedLimit(
      category: category,
      newAmount: amount,
      currentExpenses: expensesResult.dataOrNull ?? [],
    );
    return result.dataOr(false);
  }

  // ========== EARNING GOALS ==========

  /// Stream getter for earning goals
  Stream<List<EarningGoal>> get earningGoalsStream =>
      _goalRepository.getGoalsStream();

  Stream<List<EarningGoal>> getEarningGoals() =>
      _goalRepository.getGoalsStream();

  Future<String> addEarningGoal(EarningGoal earningGoal) async {
    final result = await _goalRepository.addGoal(earningGoal);
    await _refreshGoalProgressSnapshot();
    return result.fold(
      onSuccess: (id) => id,
      onFailure: (msg, _) => throw Exception(msg),
    );
  }

  Future<void> updateEarningGoal(EarningGoal updatedEarningGoal) async {
    final result = await _goalRepository.updateGoal(updatedEarningGoal);
    await _refreshGoalProgressSnapshot();
    result.onFailure((msg, _) => throw Exception(msg));
  }

  Future<void> deleteEarningGoal(String id) async {
    final result = await _goalRepository.deleteGoal(id);
    await _refreshGoalProgressSnapshot();
    result.onFailure((msg, _) => throw Exception(msg));
  }

  Future<double> getTotalEarnings() async {
    final result = await _shiftRepository.getTotalEarnings();
    return result.dataOr(0.0);
  }

  // ========== USER PROFILE ==========

  Future<void> updateUserProfile(Map<String, dynamic> profileData) async {
    final firestore = FirebaseFirestore.instance;
    final auth = FirebaseAuth.instance;
    final userId = auth.currentUser?.uid;
    if (userId == null) throw Exception('User not authenticated');

    await firestore
        .collection('users')
        .doc(userId)
        .set(profileData, SetOptions(merge: true));
  }

  Stream<Map<String, dynamic>?> getUserProfile() {
    return _userRepository.getUserProfileStream().map((profile) {
      return profile?.toJson();
    });
  }

  Future<Map<String, dynamic>?> getUserProfileOnce() async {
    final result = await _userRepository.getUserProfile();
    return result.dataOrNull?.toJson();
  }

  // ========== STATISTICS ==========

  Future<Map<String, dynamic>> getStatistics() async {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final startOfLastMonth = DateTime(now.year, now.month - 1, 1);
    final endOfLastMonth = DateTime(now.year, now.month, 0);

    // Current month
    final currentMonthShiftsResult = await _shiftRepository
        .getShiftsByDateRange(startDate: startOfMonth, endDate: now);
    final currentMonthExpensesResult = await _expenseRepository
        .getExpensesByDateRange(startDate: startOfMonth, endDate: now);

    // Last month
    final lastMonthShiftsResult = await _shiftRepository.getShiftsByDateRange(
      startDate: startOfLastMonth,
      endDate: endOfLastMonth,
    );

    final currentMonthShifts = currentMonthShiftsResult.dataOr([]);
    final currentMonthExpenses = currentMonthExpensesResult.dataOr([]);
    final lastMonthShifts = lastMonthShiftsResult.dataOr([]);

    double currentMonthEarnings = currentMonthShifts.fold(
      0.0,
      (total, s) => total + s.totalEarnings,
    );
    double currentMonthHours = currentMonthShifts.fold(
      0.0,
      (total, s) => total + s.workingHours,
    );
    double lastMonthEarnings = lastMonthShifts.fold(
      0.0,
      (total, s) => total + s.totalEarnings,
    );
    double currentMonthExpensesTotal = currentMonthExpenses.fold(
      0.0,
      (total, e) => total + e.amount,
    );

    return {
      'currentMonthEarnings': currentMonthEarnings,
      'currentMonthHours': currentMonthHours,
      'lastMonthEarnings': lastMonthEarnings,
      'currentMonthExpenses': currentMonthExpensesTotal,
      'netIncome': currentMonthEarnings - currentMonthExpensesTotal,
    };
  }

  // ========== PRIVATE HELPERS ==========

  Future<void> _refreshGoalProgressSnapshot() async {
    try {
      final goalsResult = await _goalRepository.getGoals();
      final shiftsResult = await _shiftRepository.getShifts();
      final expensesResult = await _expenseRepository.getExpenses();

      if (goalsResult.isSuccess &&
          shiftsResult.isSuccess &&
          expensesResult.isSuccess) {
        final notificationManager = NotificationManager();
        await notificationManager.checkGoalProgress(
          goals: goalsResult.dataOr([]),
          shifts: shiftsResult.dataOr([]),
          expenses: expensesResult.dataOr([]),
        );
      }
    } catch (e) {
      // Non-fatal: just log
      debugPrint('Goal progress refresh failed: $e');
    }
  }

  /// Sync earnings stats for the month of the given date
  Future<void> _syncEarningsStats(DateTime forDate) async {
    try {
      // Get user profile for state/city info
      final profileResult = await _userRepository.getUserProfile();
      final userProfile = profileResult.dataOrNull;

      if (userProfile == null) {
        debugPrint('EarningsStats sync skipped: No user profile');
        return;
      }

      // Sync stats using the service
      await EarningsStatsSyncService.instance.syncStatsForShiftDate(
        userProfile: userProfile,
        shiftDate: forDate,
      );
    } catch (e) {
      // Non-fatal: just log
      debugPrint('Earnings stats sync failed: $e');
    }
  }
}
