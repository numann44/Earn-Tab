import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/utils/localized_app_text.dart';
import '../models/expense.dart';
import '../models/expense_limit.dart';
import '../services/firestore_service.dart';
import '../widgets/dialogs/add_expense_dialog.dart';
import '../widgets/dialogs/edit_expense_dialog.dart';
import '../widgets/set_expense_limit_dialog.dart';
import '../widgets/expense_limit_detail_dialog.dart';
import '../l10n/app_localizations.dart';
import '../core/utils/expense_helpers.dart';

class ExpenseListPage extends StatefulWidget {
  final List<Expense> expenses;

  /// Optional data source for previews and isolated UI tests.
  final Stream<List<ExpenseLimit>> Function()? limitsStream;

  const ExpenseListPage({super.key, this.limitsStream, required this.expenses});

  @override
  State<ExpenseListPage> createState() => _ExpenseListPageState();
}

class _ExpenseListPageState extends State<ExpenseListPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now();
  String _selectedFilter = 'week';

  @override
  void initState() {
    super.initState();
    _initializeDateRange();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _animationController.forward();
  }

  void _initializeDateRange() {
    final now = DateTime.now();
    final weekday = now.weekday;
    _startDate = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: weekday - 1));
    _endDate = _startDate.add(const Duration(days: 6));
    _selectedFilter = 'week';
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  List<Expense> get _filteredExpenses {
    return widget.expenses.where((expense) {
      final expenseDate = DateTime(
        expense.date.year,
        expense.date.month,
        expense.date.day,
      );
      return expenseDate.isAfter(
            _startDate.subtract(const Duration(days: 1)),
          ) &&
          expenseDate.isBefore(_endDate.add(const Duration(days: 1)));
    }).toList()..sort((a, b) => b.date.compareTo(a.date));
  }

  // Get expenses for limit calculation based on limit period
  List<Expense> _getExpensesForLimit(ExpenseLimit limit) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    DateTime periodStart;
    DateTime periodEnd;

    final normalizedPeriod = ExpensePeriodHelpers.normalizePeriod(limit.period);

    switch (normalizedPeriod) {
      case 'daily':
        periodStart = today;
        periodEnd = today;
        break;
      case 'weekly':
        final weekday = now.weekday;
        periodStart = today.subtract(Duration(days: weekday - 1));
        periodEnd = periodStart.add(const Duration(days: 6));
        break;
      case 'monthly':
        periodStart = DateTime(now.year, now.month, 1);
        periodEnd = DateTime(now.year, now.month + 1, 0);
        break;
      default:
        periodStart = today;
        periodEnd = today;
    }

    return widget.expenses.where((expense) {
      final expenseDate = DateTime(
        expense.date.year,
        expense.date.month,
        expense.date.day,
      );
      final normalizedExpenseCategory = ExpenseHelpers.normalizeCategory(
        expense.category,
      );
      final normalizedLimitCategory = ExpenseHelpers.normalizeCategory(
        limit.category,
      );

      return normalizedExpenseCategory == normalizedLimitCategory &&
          expenseDate.isAfter(periodStart.subtract(const Duration(days: 1))) &&
          expenseDate.isBefore(periodEnd.add(const Duration(days: 1)));
    }).toList();
  }

  Map<String, List<Expense>> get _expensesByCategory {
    Map<String, List<Expense>> grouped = {};
    for (var expense in _filteredExpenses) {
      final key = ExpenseHelpers.normalizeCategory(expense.category);
      if (!grouped.containsKey(key)) {
        grouped[key] = [];
      }
      grouped[key]!.add(expense);
    }
    return grouped;
  }

  double get _totalExpenses =>
      _filteredExpenses.fold(0, (total, e) => total + e.amount);

  void _selectFilter(String filter) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    setState(() {
      _selectedFilter = filter;
      switch (filter) {
        case 'today':
          _startDate = today;
          _endDate = today;
          break;
        case 'week':
          final weekday = now.weekday;
          _startDate = today.subtract(Duration(days: weekday - 1));
          _endDate = _startDate.add(const Duration(days: 6));
          break;
        case 'month':
          _startDate = DateTime(now.year, now.month, 1);
          _endDate = DateTime(now.year, now.month + 1, 0);
          break;
        case 'all':
          _startDate = DateTime(2020, 1, 1);
          _endDate = DateTime(2100, 12, 31);
          break;
      }
    });
  }

  Future<void> _selectCustomDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFFEF4444),
              onPrimary: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
        _selectedFilter = 'custom';
      });
    }
  }

  void _showAddExpenseDialog() {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      builder: (dialogContext) => AddExpenseDialog(
        onSave: (expense) async {
          Navigator.of(context).pop();
          try {
            await FirestoreService().addExpense(expense);
            if (!mounted || !scaffoldMessenger.mounted) return;
            scaffoldMessenger.showSnackBar(
              SnackBar(
                content: Text(LocalizedAppText.expenseAddedShort(context)),
                backgroundColor: const Color(0xFF10B981),
              ),
            );
          } catch (e) {
            if (!mounted || !scaffoldMessenger.mounted) return;
            scaffoldMessenger.showSnackBar(
              SnackBar(
                content: Text(LocalizedAppText.genericError(context, e)),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
      ),
    );
  }

  void _showSetExpenseLimitDialog() {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      builder: (dialogContext) => SetExpenseLimitDialog(
        onSave: (expenseLimit) async {
          Navigator.of(context).pop();
          try {
            await FirestoreService().addExpenseLimit(expenseLimit);
            if (!mounted || !scaffoldMessenger.mounted) return;
            scaffoldMessenger.showSnackBar(
              SnackBar(
                content: Text(LocalizedAppText.expenseLimitSetShort(context)),
                backgroundColor: const Color(0xFF6366F1),
              ),
            );
          } catch (e) {
            if (!mounted || !scaffoldMessenger.mounted) return;
            scaffoldMessenger.showSnackBar(
              SnackBar(
                content: Text(LocalizedAppText.genericError(context, e)),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isTr = l10n.localeName.startsWith('tr');

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Date Filter Card - Like Statistics
                      _buildDateFilterCard(isTr),
                      const SizedBox(height: 16),

                      // Summary Cards Row
                      _buildSummaryCards(isTr),
                      const SizedBox(height: 16),

                      // Expense Limits Card
                      _buildExpenseLimitsCard(isTr),
                      const SizedBox(height: 16),

                      // Expenses List Card
                      _buildExpensesListCard(isTr),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
            // Bottom Status Bar
            _buildBottomBar(isTr),
          ],
        ),
      ),
    );
  }

  Widget _buildDateFilterCard(bool isTr) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(13),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFEF4444), Color(0xFFF87171)],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.receipt_long,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                isTr ? 'Harcamalar' : 'Expenses',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F2937),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip(isTr ? 'Bugün' : 'Today', 'today'),
                const SizedBox(width: 8),
                _buildFilterChip(isTr ? 'Hafta' : 'Week', 'week'),
                const SizedBox(width: 8),
                _buildFilterChip(isTr ? 'Ay' : 'Month', 'month'),
                const SizedBox(width: 8),
                _buildFilterChip(isTr ? 'Tümü' : 'All', 'all'),
                const SizedBox(width: 8),
                _buildCustomDateChip(isTr),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.calendar_today,
                  size: 14,
                  color: Color(0xFFEF4444),
                ),
                const SizedBox(width: 8),
                Text(
                  _selectedFilter == 'all'
                      ? (isTr ? 'Tüm Zamanlar' : 'All Time')
                      : '${_formatDate(_startDate)} - ${_formatDate(_endDate)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF374151),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String filter) {
    final isSelected = _selectedFilter == filter;
    return GestureDetector(
      onTap: () => _selectFilter(filter),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
                  colors: [Color(0xFFEF4444), Color(0xFFF87171)],
                )
              : null,
          color: isSelected ? null : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFFEF4444).withAlpha(75),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : const Color(0xFF64748B),
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildCustomDateChip(bool isTr) {
    final isSelected = _selectedFilter == 'custom';
    return GestureDetector(
      onTap: _selectCustomDateRange,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
                  colors: [Color(0xFFEF4444), Color(0xFFF87171)],
                )
              : null,
          color: isSelected ? null : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.edit_calendar,
              size: 14,
              color: isSelected ? Colors.white : const Color(0xFF64748B),
            ),
            const SizedBox(width: 4),
            Text(
              isTr ? 'Özel' : 'Custom',
              style: TextStyle(
                color: isSelected ? Colors.white : const Color(0xFF64748B),
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCards(bool isTr) {
    final expenseCount = _filteredExpenses.length;

    return StreamBuilder<List<ExpenseLimit>>(
      stream:
          widget.limitsStream?.call() ?? FirestoreService().expenseLimitsStream,
      builder: (context, snapshot) {
        final limitsCount = snapshot.data?.length ?? 0;
        final totalLimitsAmount =
            snapshot.data?.fold(
              0.0,
              (total, limit) => total + limit.limitAmount,
            ) ??
            0.0;

        double totalSpentOnLimits = 0.0;
        if (snapshot.hasData) {
          for (final limit in snapshot.data!) {
            final categoryExpenses = _getExpensesForLimit(limit);
            totalSpentOnLimits += categoryExpenses.fold(
              0.0,
              (total, e) => total + e.amount,
            );
          }
        }

        final usagePercentage = totalLimitsAmount > 0
            ? (totalSpentOnLimits / totalLimitsAmount * 100)
            : 0.0;

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Total Expenses Card (includes item count)
              Expanded(
                flex: 2,
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFEF4444), Color(0xFFF87171)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFEF4444).withAlpha(75),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Icon(
                            Icons.trending_down,
                            color: Colors.white.withAlpha(200),
                            size: 22,
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withAlpha(50),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '$expenseCount ${isTr ? "işlem" : "items"}',
                              style: TextStyle(
                                color: Colors.white.withAlpha(230),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '\$${_totalExpenses.toStringAsFixed(2)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isTr ? 'Toplam Harcama' : 'Total Expenses',
                            style: TextStyle(
                              color: Colors.white.withAlpha(220),
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          // Add empty space to match the extra line in limits card if needed,
                          // but mainAxisAlignment.spaceBetween handles distribution better or
                          // alignment.stretch makes container equal height.
                          // To visually align the bottom text, I'll add a transparent text placeholder
                          // or just rely on stretch.
                          // Actually, let's just let stretch handle the container height,
                          // and use MainAxisAlignment to distribute content.
                          const SizedBox(
                            height: 18,
                          ), // Spacer to match the generic "Used: ..." line height approx
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              // Active Limits Card
              Expanded(
                flex: 2,
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF6366F1), Color(0xFF818CF8)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF6366F1).withAlpha(75),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Icon(
                            Icons.account_balance_wallet,
                            color: Colors.white.withAlpha(200),
                            size: 22,
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withAlpha(50),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '$limitsCount ${isTr ? "limit" : "limits"}',
                              style: TextStyle(
                                color: Colors.white.withAlpha(230),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '\$${totalLimitsAmount.toStringAsFixed(0)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Text(
                                isTr ? 'Toplam Limit' : 'Total Limits',
                                style: TextStyle(
                                  color: Colors.white.withAlpha(220),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${isTr ? "Kullanılan" : "Used"}: \$${totalSpentOnLimits.toStringAsFixed(0)} (${usagePercentage.toStringAsFixed(0)}%)',
                            style: TextStyle(
                              color: Colors.white.withAlpha(180),
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildExpenseLimitsCard(bool isTr) {
    return StreamBuilder<List<ExpenseLimit>>(
      stream:
          widget.limitsStream?.call() ?? FirestoreService().expenseLimitsStream,
      builder: (context, snapshot) {
        final limits = snapshot.data ?? [];

        if (limits.isEmpty) {
          return const SizedBox.shrink();
        }

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(13),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF6366F1).withAlpha(25),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet,
                      color: Color(0xFF6366F1),
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    isTr ? 'Harcama Limitleri' : 'Expense Limits',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1F2937),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...limits.map((limit) => _buildLimitItem(limit, isTr)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLimitItem(ExpenseLimit limit, bool isTr) {
    // Calculate based on limit's own period, not screen filter
    final categoryExpenses = _getExpensesForLimit(limit);
    final currentSpent = categoryExpenses.fold(
      0.0,
      (total, e) => total + e.amount,
    );
    final percentage = limit.limitAmount > 0
        ? (currentSpent / limit.limitAmount * 100)
        : 0.0;
    final isOverLimit = currentSpent > limit.limitAmount;
    final categoryColor = ExpenseHelpers.getCategoryColor(limit.category);

    return GestureDetector(
      onTap: () {
        showDialog(
          context: context,
          builder: (dialogContext) => ExpenseLimitDetailDialog(
            expenseLimit: limit,
            onEdit: () {
              showDialog(
                context: context,
                builder: (dialogContext) => SetExpenseLimitDialog(
                  existingLimit: limit,
                  onSave: (updatedLimit) async {
                    Navigator.of(context).pop();
                    try {
                      await FirestoreService().updateExpenseLimit(updatedLimit);
                    } catch (_) {}
                  },
                ),
              );
            },
            onDelete: () async {
              try {
                await FirestoreService().deleteExpenseLimit(limit.id);
              } catch (_) {}
            },
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: isOverLimit
              ? Border.all(
                  color: const Color(0xFFEF4444).withAlpha(100),
                  width: 1.5,
                )
              : null,
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [categoryColor, categoryColor.withAlpha(180)],
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    ExpenseHelpers.getCategoryIcon(limit.category),
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ExpenseHelpers.getDisplayName(context, limit.category),
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: Color(0xFF1F2937),
                        ),
                      ),
                      Text(
                        ExpensePeriodHelpers.getDisplayName(
                          context,
                          limit.period,
                        ),
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '\$${currentSpent.toStringAsFixed(0)} / \$${limit.limitAmount.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: isOverLimit
                            ? const Color(0xFFEF4444)
                            : const Color(0xFF1F2937),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isOverLimit
                            ? const Color(0xFFFEE2E2)
                            : const Color(0xFFD1FAE5),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${percentage.toStringAsFixed(0)}%',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isOverLimit
                              ? const Color(0xFFEF4444)
                              : const Color(0xFF10B981),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (percentage / 100).clamp(0.0, 1.0),
                backgroundColor: const Color(0xFFE2E8F0),
                valueColor: AlwaysStoppedAnimation<Color>(
                  isOverLimit
                      ? const Color(0xFFEF4444)
                      : percentage > 80
                      ? Colors.orange
                      : const Color(0xFF10B981),
                ),
                minHeight: 6,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExpensesListCard(bool isTr) {
    final grouped = _expensesByCategory;

    if (_filteredExpenses.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(13),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444).withAlpha(20),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.receipt_long,
                  size: 40,
                  color: Color(0xFFEF4444),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isTr ? 'Bu dönemde harcama yok' : 'No expenses in this period',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(13),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444).withAlpha(25),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.list_alt,
                  color: Color(0xFFEF4444),
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                isTr ? 'Kategoriler' : 'Categories',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F2937),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...grouped.entries.map(
            (entry) => _buildCategorySection(entry.key, entry.value, isTr),
          ),
        ],
      ),
    );
  }

  Widget _buildCategorySection(
    String categoryKey,
    List<Expense> expenses,
    bool isTr,
  ) {
    final categoryTotal = expenses.fold(0.0, (total, e) => total + e.amount);
    final percentage = _totalExpenses > 0
        ? (categoryTotal / _totalExpenses * 100)
        : 0.0;
    final categoryColor = ExpenseHelpers.getCategoryColor(categoryKey);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [categoryColor, categoryColor.withAlpha(180)],
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              ExpenseHelpers.getCategoryIcon(categoryKey),
              color: Colors.white,
              size: 16,
            ),
          ),
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                ExpenseHelpers.getDisplayName(context, categoryKey),
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: Color(0xFF1F2937),
                ),
              ),
              Text(
                '\$${categoryTotal.toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: categoryColor,
                ),
              ),
            ],
          ),
          subtitle: Text(
            '${expenses.length} ${isTr ? 'işlem' : 'items'} • ${percentage.toStringAsFixed(0)}%',
            style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
          ),
          children: expenses
              .map((expense) => _buildExpenseItem(expense))
              .toList(),
        ),
      ),
    );
  }

  Widget _buildExpenseItem(Expense expense) {
    return GestureDetector(
      onTap: () {
        final scaffoldMessenger = ScaffoldMessenger.of(context);
        showDialog(
          context: context,
          builder: (dialogContext) => EditExpenseDialog(
            expense: expense,
            onSave: (updatedExpense) async {
              Navigator.of(context).pop();
              try {
                await FirestoreService().updateExpense(updatedExpense);
                if (!mounted || !scaffoldMessenger.mounted) return;
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Text(LocalizedAppText.updatedShort(context)),
                    backgroundColor: const Color(0xFF3B82F6),
                  ),
                );
              } catch (e) {
                if (!mounted || !scaffoldMessenger.mounted) return;
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Text(LocalizedAppText.genericError(context, e)),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            onDelete: () async {
              try {
                await FirestoreService().deleteExpense(expense.id);
                if (!mounted || !scaffoldMessenger.mounted) return;
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Text(LocalizedAppText.deletedShort(context)),
                    backgroundColor: const Color(0xFFEF4444),
                  ),
                );
              } catch (e) {
                if (!mounted || !scaffoldMessenger.mounted) return;
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Text(LocalizedAppText.genericError(context, e)),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        margin: const EdgeInsets.only(bottom: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    expense.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                      color: Color(0xFF1F2937),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    DateFormat('d MMM').format(expense.date),
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '\$${expense.amount.toStringAsFixed(2)}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: Color(0xFFEF4444),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, size: 16, color: Color(0xFF94A3B8)),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar(bool isTr) {
    final duration = _endDate.difference(_startDate).inDays + 1;
    final dailyAvg = duration > 0 ? _totalExpenses / duration : 0.0;

    return Container(
      padding: EdgeInsets.fromLTRB(
        24,
        16,
        24,
        16 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Row(
        children: [
          // Left: Daily Average
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isTr ? 'Günlük Ort.' : 'Daily Avg',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '\$${dailyAvg.toStringAsFixed(1)}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F2937),
                  ),
                ),
              ],
            ),
          ),

          // Center: Action Buttons
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildActionButton(
                icon: Icons.add,
                color: const Color(0xFFEF4444),
                onTap: _showAddExpenseDialog,
              ),
              const SizedBox(width: 16),
              _buildActionButton(
                icon: Icons.add_chart,
                color: const Color(0xFF6366F1),
                onTap: _showSetExpenseLimitDialog,
              ),
            ],
          ),

          // Right: Limit Status
          Expanded(
            child: StreamBuilder<List<ExpenseLimit>>(
              stream:
                  widget.limitsStream?.call() ??
                  FirestoreService().expenseLimitsStream,
              builder: (context, snapshot) {
                final limits = snapshot.data ?? [];
                int exceededCount = 0;

                for (final limit in limits) {
                  final categoryExpenses = _getExpensesForLimit(limit);
                  final currentSpent = categoryExpenses.fold(
                    0.0,
                    (total, e) => total + e.amount,
                  );
                  if (currentSpent > limit.limitAmount) exceededCount++;
                }

                final isAllGood = exceededCount == 0;

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      isTr ? 'Limit Durumu' : 'Limit Status',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isAllGood
                              ? Icons.check_circle
                              : Icons.warning_rounded,
                          size: 16,
                          color: isAllGood
                              ? const Color(0xFF10B981)
                              : const Color(0xFFEF4444),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isAllGood
                              ? (isTr ? 'Sorun Yok' : 'All Good')
                              : '$exceededCount ${isTr ? "Aşıldı" : "Over"}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: isAllGood
                                ? const Color(0xFF10B981)
                                : const Color(0xFFEF4444),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: color.withAlpha(80),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 24),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final isTr =
        AppLocalizations.of(context)?.localeName.startsWith('tr') ?? false;
    final months = isTr
        ? [
            'Oca',
            'Şub',
            'Mar',
            'Nis',
            'May',
            'Haz',
            'Tem',
            'Ağu',
            'Eyl',
            'Eki',
            'Kas',
            'Ara',
          ]
        : [
            'Jan',
            'Feb',
            'Mar',
            'Apr',
            'May',
            'Jun',
            'Jul',
            'Aug',
            'Sep',
            'Oct',
            'Nov',
            'Dec',
          ];
    return '${date.day} ${months[date.month - 1]}';
  }
}
