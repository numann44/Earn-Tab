import '../../models/shift.dart';
import '../../models/expense.dart';

/// Represents the result of a financial analysis
class FinancialAnalysisResult {
  final String title;
  final double value;
  final String description;
  final bool isPositive;
  final Map<String, dynamic>? details;

  FinancialAnalysisResult({
    required this.title,
    required this.value,
    required this.description,
    required this.isPositive,
    this.details,
  });
}

/// Represents trend direction
enum TrendDirection { increasing, decreasing, stable }

/// Represents trend analysis result
class TrendAnalysisResult {
  final TrendDirection incomeDirection;
  final TrendDirection expenseDirection;
  final double incomeChangePercent;
  final double expenseChangePercent;
  final String summary;
  final Map<String, dynamic>? details;

  TrendAnalysisResult({
    required this.incomeDirection,
    required this.expenseDirection,
    required this.incomeChangePercent,
    required this.expenseChangePercent,
    required this.summary,
    this.details,
  });
}

/// Financial Analyzer - Calculates predictions based on ACTUAL working days
/// Only counts days that have data entries for accurate averages
class FinancialAnalyzer {
  final List<Shift> shifts;
  final List<Expense> expenses;

  FinancialAnalyzer({required this.shifts, required this.expenses});

  // ============ HELPER FUNCTIONS ============

  /// Get confirmed (non-planned) shifts only
  List<Shift> get _confirmedShifts {
    return shifts.where((s) => !s.isPlannedShift).toList();
  }

  /// Get the start of the current month
  DateTime get _startOfMonth {
    final now = DateTime.now();
    return DateTime(now.year, now.month, 1);
  }

  /// Get the end of the current month
  DateTime get _endOfMonth {
    final now = DateTime.now();
    return DateTime(now.year, now.month + 1, 0);
  }

  /// Get days passed in the current month
  int get _daysPassedInMonth {
    final now = DateTime.now();
    return now.day;
  }

  /// Get remaining days in the current month
  int get _remainingDaysInMonth {
    return _endOfMonth.day - _daysPassedInMonth;
  }

  /// Get shifts for current month so far
  List<Shift> get _currentMonthShifts {
    return _confirmedShifts.where((shift) {
      return shift.date.isAfter(
            _startOfMonth.subtract(const Duration(days: 1)),
          ) &&
          shift.date.isBefore(DateTime.now().add(const Duration(days: 1)));
    }).toList();
  }

  /// Get expenses for current month so far
  List<Expense> get _currentMonthExpenses {
    return expenses.where((expense) {
      return expense.date.isAfter(
            _startOfMonth.subtract(const Duration(days: 1)),
          ) &&
          expense.date.isBefore(DateTime.now().add(const Duration(days: 1)));
    }).toList();
  }

  /// Check if there is enough data for analysis
  bool get hasEnoughData {
    return _confirmedShifts.isNotEmpty || expenses.isNotEmpty;
  }

  // ============ DATA-BASED CALCULATIONS (Only count days with actual data) ============

  /// Get unique days that have shift entries (from all history)
  Set<String> get _daysWithShifts {
    return _confirmedShifts.map((s) => _dateToKey(s.date)).toSet();
  }

  /// Get unique days that have expense entries (from all history)
  Set<String> get _daysWithExpenses {
    return expenses.map((e) => _dateToKey(e.date)).toSet();
  }

  /// Convert date to string key for comparison
  String _dateToKey(DateTime date) {
    return '${date.year}-${date.month}-${date.day}';
  }

  /// Number of days that have at least one shift entry
  int get _totalShiftDays => _daysWithShifts.length;

  /// Number of days that have at least one expense entry
  int get _totalExpenseDays => _daysWithExpenses.length;

  /// Total earnings from ALL shifts (historical)
  double get _totalHistoricalEarnings {
    return _confirmedShifts.fold(0.0, (total, s) => total + s.totalEarnings);
  }

  /// Total expenses from ALL expenses (historical)
  double get _totalHistoricalExpenses {
    return expenses.fold(0.0, (total, e) => total + e.amount);
  }

  /// Average earnings per WORKING DAY (only days with shifts)
  double get _averageDailyEarnings {
    if (_totalShiftDays == 0) return 0;
    return _totalHistoricalEarnings / _totalShiftDays;
  }

  /// Average expense per SPENDING DAY (only days with expenses)
  double get _averageDailySpending {
    if (_totalExpenseDays == 0) return 0;
    return _totalHistoricalExpenses / _totalExpenseDays;
  }

  /// Average earnings per shift
  double get _averagePerShift {
    if (_confirmedShifts.isEmpty) return 0;
    return _totalHistoricalEarnings / _confirmedShifts.length;
  }

  /// Get current month shift days count
  int get _currentMonthShiftDays {
    return _currentMonthShifts.map((s) => _dateToKey(s.date)).toSet().length;
  }

  /// Get current month expense days count
  int get _currentMonthExpenseDays {
    return _currentMonthExpenses.map((e) => _dateToKey(e.date)).toSet().length;
  }

  // ============ PREDICTIONS ============

  /// 1. Monthly Savings Prediction
  /// Uses actual working days pattern to predict
  FinancialAnalysisResult calculateMonthlySavingsPrediction() {
    if (!hasEnoughData) {
      return FinancialAnalysisResult(
        title: 'Monthly Savings',
        value: 0,
        description: 'Not enough data for prediction',
        isPositive: false,
      );
    }

    // Current month actuals
    final currentMonthIncome = _currentMonthShifts.fold(
      0.0,
      (total, s) => total + s.totalEarnings,
    );
    final currentMonthExpense = _currentMonthExpenses.fold(
      0.0,
      (total, e) => total + e.amount,
    );

    // Calculate average working days per month based on history
    // Assume similar pattern for remaining days

    // Project remaining based on current month's pattern
    double projectedAdditionalIncome = 0;
    double projectedAdditionalExpense = 0;

    if (_currentMonthShiftDays > 0 && _daysPassedInMonth > 0) {
      final avgIncomePerWorkDay = currentMonthIncome / _currentMonthShiftDays;
      final workDaysPerMonthRate = _currentMonthShiftDays / _daysPassedInMonth;
      final expectedRemainingWorkDays =
          workDaysPerMonthRate * _remainingDaysInMonth;
      projectedAdditionalIncome =
          avgIncomePerWorkDay * expectedRemainingWorkDays;
    } else if (_averageDailyEarnings > 0) {
      // Use historical average if no current month data
      final workDaysRate = _totalShiftDays / 30.0; // rough estimate
      projectedAdditionalIncome =
          _averageDailyEarnings * (workDaysRate * _remainingDaysInMonth);
    }

    if (_currentMonthExpenseDays > 0 && _daysPassedInMonth > 0) {
      final avgExpensePerSpendDay =
          currentMonthExpense / _currentMonthExpenseDays;
      final spendDaysPerMonthRate =
          _currentMonthExpenseDays / _daysPassedInMonth;
      final expectedRemainingSpendDays =
          spendDaysPerMonthRate * _remainingDaysInMonth;
      projectedAdditionalExpense =
          avgExpensePerSpendDay * expectedRemainingSpendDays;
    } else if (_averageDailySpending > 0) {
      final spendDaysRate = _totalExpenseDays / 30.0;
      projectedAdditionalExpense =
          _averageDailySpending * (spendDaysRate * _remainingDaysInMonth);
    }

    final predictedTotalIncome = currentMonthIncome + projectedAdditionalIncome;
    final predictedTotalExpense =
        currentMonthExpense + projectedAdditionalExpense;
    final predictedSavings = predictedTotalIncome - predictedTotalExpense;

    return FinancialAnalysisResult(
      title: 'Monthly Savings',
      value: predictedSavings,
      description: predictedSavings >= 0
          ? 'You are on track to save money this month!'
          : 'Your expenses may exceed your income this month.',
      isPositive: predictedSavings >= 0,
      details: {
        'currentIncome': currentMonthIncome,
        'currentExpense': currentMonthExpense,
        'currentSavings': currentMonthIncome - currentMonthExpense,
        'predictedTotalIncome': predictedTotalIncome,
        'predictedTotalExpense': predictedTotalExpense,
        'avgDailyEarning': _averageDailyEarnings,
        'avgDailySpending': _averageDailySpending,
        'workDaysThisMonth': _currentMonthShiftDays,
        'spendDaysThisMonth': _currentMonthExpenseDays,
        'totalShiftDays': _totalShiftDays,
        'totalExpenseDays': _totalExpenseDays,
        'daysRemaining': _remainingDaysInMonth,
      },
    );
  }

  /// 2. Expense Prediction
  /// Based on days that actually have expense entries
  FinancialAnalysisResult calculateExpensePrediction() {
    if (expenses.isEmpty) {
      return FinancialAnalysisResult(
        title: 'Expense Prediction',
        value: 0,
        description: 'No expenses recorded yet',
        isPositive: true,
      );
    }

    // Current month actuals
    final currentMonthExpense = _currentMonthExpenses.fold(
      0.0,
      (total, e) => total + e.amount,
    );

    // Calculate how many days user typically spends per month
    double projectedAdditionalExpense = 0;
    double avgPerSpendDay = _averageDailySpending;
    int estimatedRemainingSpendDays = 0;

    if (_currentMonthExpenseDays > 0 && _daysPassedInMonth > 0) {
      avgPerSpendDay = currentMonthExpense / _currentMonthExpenseDays;
      final spendDaysRate = _currentMonthExpenseDays / _daysPassedInMonth;
      estimatedRemainingSpendDays = (spendDaysRate * _remainingDaysInMonth)
          .round();
      projectedAdditionalExpense = avgPerSpendDay * estimatedRemainingSpendDays;
    } else {
      // Use historical if no current month data
      estimatedRemainingSpendDays = (_remainingDaysInMonth * 0.5)
          .round(); // assume 50% of days
      projectedAdditionalExpense = avgPerSpendDay * estimatedRemainingSpendDays;
    }

    final predictedTotalExpense =
        currentMonthExpense + projectedAdditionalExpense;

    return FinancialAnalysisResult(
      title: 'Expense Prediction',
      value: predictedTotalExpense,
      description:
          'Based on \$${avgPerSpendDay.toStringAsFixed(2)} avg per spending day',
      isPositive: true,
      details: {
        'currentMonthExpense': currentMonthExpense,
        'avgPerSpendDay': avgPerSpendDay,
        'totalHistoricalExpense': _totalHistoricalExpenses,
        'spendDaysThisMonth': _currentMonthExpenseDays,
        'totalSpendDays': _totalExpenseDays,
        'estimatedRemainingSpendDays': estimatedRemainingSpendDays,
        'projectedAdditional': projectedAdditionalExpense,
        'daysRemaining': _remainingDaysInMonth,
        'totalExpenseEntries': expenses.length,
      },
    );
  }

  /// 3. Income Prediction
  /// Based on days that actually have shift entries
  FinancialAnalysisResult calculateIncomePrediction() {
    if (_confirmedShifts.isEmpty) {
      return FinancialAnalysisResult(
        title: 'Income Prediction',
        value: 0,
        description: 'No shifts recorded yet',
        isPositive: false,
      );
    }

    // Current month actuals
    final currentMonthIncome = _currentMonthShifts.fold(
      0.0,
      (total, s) => total + s.totalEarnings,
    );

    // Calculate how many days user typically works per month
    double projectedAdditionalIncome = 0;
    double avgPerWorkDay = _averageDailyEarnings;
    int estimatedRemainingWorkDays = 0;

    if (_currentMonthShiftDays > 0 && _daysPassedInMonth > 0) {
      avgPerWorkDay = currentMonthIncome / _currentMonthShiftDays;
      final workDaysRate = _currentMonthShiftDays / _daysPassedInMonth;
      estimatedRemainingWorkDays = (workDaysRate * _remainingDaysInMonth)
          .round();
      projectedAdditionalIncome = avgPerWorkDay * estimatedRemainingWorkDays;
    } else {
      // Use historical if no current month data
      estimatedRemainingWorkDays = (_remainingDaysInMonth * 0.4)
          .round(); // assume 40% work days
      projectedAdditionalIncome = avgPerWorkDay * estimatedRemainingWorkDays;
    }

    final predictedTotalIncome = currentMonthIncome + projectedAdditionalIncome;

    return FinancialAnalysisResult(
      title: 'Income Prediction',
      value: predictedTotalIncome,
      description:
          'Based on \$${avgPerWorkDay.toStringAsFixed(2)} avg per work day',
      isPositive: true,
      details: {
        'currentMonthIncome': currentMonthIncome,
        'avgPerWorkDay': avgPerWorkDay,
        'avgPerShift': _averagePerShift,
        'totalHistoricalEarnings': _totalHistoricalEarnings,
        'workDaysThisMonth': _currentMonthShiftDays,
        'totalWorkDays': _totalShiftDays,
        'currentMonthShifts': _currentMonthShifts.length,
        'totalShifts': _confirmedShifts.length,
        'estimatedRemainingWorkDays': estimatedRemainingWorkDays,
        'projectedAdditional': projectedAdditionalIncome,
        'daysRemaining': _remainingDaysInMonth,
      },
    );
  }

  /// 4. Trend Analysis
  /// Compares recent 2 weeks vs previous 2 weeks for trend direction
  TrendAnalysisResult analyzeTrend() {
    final now = DateTime.now();

    // Last 2 weeks (recent period)
    final recentStart = now.subtract(const Duration(days: 14));
    final recentEnd = now;

    // Previous 2 weeks (comparison period)
    final previousStart = now.subtract(const Duration(days: 28));
    final previousEnd = now.subtract(const Duration(days: 14));

    // Calculate recent period totals
    final recentShifts = _confirmedShifts
        .where(
          (s) =>
              s.date.isAfter(recentStart) &&
              s.date.isBefore(recentEnd.add(const Duration(days: 1))),
        )
        .toList();
    final recentExpenses = expenses
        .where(
          (e) =>
              e.date.isAfter(recentStart) &&
              e.date.isBefore(recentEnd.add(const Duration(days: 1))),
        )
        .toList();

    final recentIncome = recentShifts.fold(
      0.0,
      (total, s) => total + s.totalEarnings,
    );
    final recentExpense = recentExpenses.fold(
      0.0,
      (total, e) => total + e.amount,
    );

    // Calculate previous period totals
    final previousShifts = _confirmedShifts
        .where(
          (s) =>
              s.date.isAfter(previousStart) &&
              s.date.isBefore(previousEnd.add(const Duration(days: 1))),
        )
        .toList();
    final previousExpensesData = expenses
        .where(
          (e) =>
              e.date.isAfter(previousStart) &&
              e.date.isBefore(previousEnd.add(const Duration(days: 1))),
        )
        .toList();

    final previousIncome = previousShifts.fold(
      0.0,
      (total, s) => total + s.totalEarnings,
    );
    final previousExpense = previousExpensesData.fold(
      0.0,
      (total, e) => total + e.amount,
    );

    // Calculate percentage changes
    double incomeChangePercent = 0;
    double expenseChangePercent = 0;

    if (previousIncome > 0) {
      incomeChangePercent =
          ((recentIncome - previousIncome) / previousIncome) * 100;
    } else if (recentIncome > 0) {
      incomeChangePercent = 100;
    }

    if (previousExpense > 0) {
      expenseChangePercent =
          ((recentExpense - previousExpense) / previousExpense) * 100;
    } else if (recentExpense > 0) {
      expenseChangePercent = 100;
    }

    // Determine directions (5% threshold for change)
    TrendDirection incomeDirection;
    if (incomeChangePercent > 5) {
      incomeDirection = TrendDirection.increasing;
    } else if (incomeChangePercent < -5) {
      incomeDirection = TrendDirection.decreasing;
    } else {
      incomeDirection = TrendDirection.stable;
    }

    TrendDirection expenseDirection;
    if (expenseChangePercent > 5) {
      expenseDirection = TrendDirection.increasing;
    } else if (expenseChangePercent < -5) {
      expenseDirection = TrendDirection.decreasing;
    } else {
      expenseDirection = TrendDirection.stable;
    }

    // Generate summary
    String summary = _generateTrendSummary(incomeDirection, expenseDirection);

    return TrendAnalysisResult(
      incomeDirection: incomeDirection,
      expenseDirection: expenseDirection,
      incomeChangePercent: incomeChangePercent,
      expenseChangePercent: expenseChangePercent,
      summary: summary,
      details: {
        'recentIncome': recentIncome,
        'previousIncome': previousIncome,
        'recentExpense': recentExpense,
        'previousExpense': previousExpense,
        'recentShiftCount': recentShifts.length,
        'previousShiftCount': previousShifts.length,
        'recentExpenseCount': recentExpenses.length,
        'previousExpenseCount': previousExpensesData.length,
        'recentNetSavings': recentIncome - recentExpense,
        'previousNetSavings': previousIncome - previousExpense,
      },
    );
  }

  String _generateTrendSummary(TrendDirection income, TrendDirection expense) {
    if (income == TrendDirection.increasing &&
        expense == TrendDirection.decreasing) {
      return 'Great job! Your income is up and expenses are down.';
    } else if (income == TrendDirection.increasing &&
        expense == TrendDirection.stable) {
      return 'Your income is growing while expenses remain stable.';
    } else if (income == TrendDirection.increasing &&
        expense == TrendDirection.increasing) {
      return 'Both income and expenses are increasing.';
    } else if (income == TrendDirection.stable &&
        expense == TrendDirection.decreasing) {
      return 'You\'re spending less with stable income.';
    } else if (income == TrendDirection.stable &&
        expense == TrendDirection.stable) {
      return 'Your finances are stable this period.';
    } else if (income == TrendDirection.stable &&
        expense == TrendDirection.increasing) {
      return 'Watch out! Expenses are rising with stable income.';
    } else if (income == TrendDirection.decreasing &&
        expense == TrendDirection.decreasing) {
      return 'Both income and expenses are decreasing.';
    } else if (income == TrendDirection.decreasing &&
        expense == TrendDirection.stable) {
      return 'Caution: Income is dropping with stable expenses.';
    } else {
      return 'Warning: Income is down while expenses are up.';
    }
  }
}
