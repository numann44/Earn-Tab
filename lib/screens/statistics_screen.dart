import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/expense.dart';
import '../models/shift.dart';
import '../l10n/app_localizations.dart';
import '../core/utils/expense_helpers.dart';

class StatisticsScreen extends StatefulWidget {
  final List<Expense> expenses;
  final List<Shift> shifts;
  final Function(int)? onTabChange;

  const StatisticsScreen({
    Key? key,
    required this.expenses,
    required this.shifts,
    this.onTabChange,
  }) : super(key: key);

  @override
  _StatisticsScreenState createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  
  // Date range - defaults to current week
  late DateTime _startDate;
  late DateTime _endDate;
  String _selectedFilter = 'week';

  @override
  void initState() {
    super.initState();
    _initializeDateRange();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _animationController.forward();
  }

  void _initializeDateRange() {
    final now = DateTime.now();
    final weekday = now.weekday;
    _startDate = DateTime(now.year, now.month, now.day).subtract(Duration(days: weekday - 1));
    _endDate = _startDate.add(const Duration(days: 6));
    _selectedFilter = 'week';
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  // Filter data by date range
  List<Shift> get _filteredShifts {
    return widget.shifts.where((shift) {
      final shiftDate = DateTime(shift.date.year, shift.date.month, shift.date.day);
      return shiftDate.isAfter(_startDate.subtract(const Duration(days: 1))) &&
             shiftDate.isBefore(_endDate.add(const Duration(days: 1)));
    }).toList();
  }

  List<Expense> get _filteredExpenses {
    return widget.expenses.where((expense) {
      final expenseDate = DateTime(expense.date.year, expense.date.month, expense.date.day);
      return expenseDate.isAfter(_startDate.subtract(const Duration(days: 1))) &&
             expenseDate.isBefore(_endDate.add(const Duration(days: 1)));
    }).toList();
  }

  // Calculations
  double get _totalIncome => _filteredShifts.fold(0.0, (sum, s) => sum + s.estimatedEarnings);
  double get _totalSalary => _filteredShifts.fold(0.0, (sum, s) => sum + s.salary);
  double get _totalTips => _filteredShifts.fold(0.0, (sum, s) => sum + s.tips);
  double get _totalExpenses => _filteredExpenses.fold(0.0, (sum, e) => sum + e.amount);
  double get _netEarnings => _totalIncome - _totalExpenses;
  double get _totalHours => _filteredShifts.fold(0.0, (sum, s) => sum + s.workingHours);
  int get _shiftCount => _filteredShifts.length;
  double get _avgEarningsPerShift => _shiftCount > 0 ? _totalIncome / _shiftCount : 0;
  double get _avgHoursPerShift => _shiftCount > 0 ? _totalHours / _shiftCount : 0;
  double get _avgHourlyRate => _totalHours > 0 ? _totalIncome / _totalHours : 0;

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
              primary: Color(0xFF1976D2),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black87,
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

  @override
  Widget build(BuildContext context) {
    final isTr = AppLocalizations.of(context)!.localeName.startsWith('tr');
    
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.statistics),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Date Filter Section
              _buildDateFilterSection(isTr),
              const SizedBox(height: 16),
              
              // Summary Cards
              _buildSummaryCards(isTr),
              const SizedBox(height: 20),
              
              // Earnings Breakdown - Donut Chart
              _buildEarningsBreakdownCard(isTr),
              const SizedBox(height: 16),
              
              // Expense Categories - Modern Pie Chart
              _buildExpenseCategoriesCard(isTr),
              const SizedBox(height: 16),
              
              // Income vs Expense - Bar Chart
              _buildIncomeExpenseComparisonCard(isTr),
              const SizedBox(height: 16),
              
              // Shift Statistics Grid
              _buildShiftStatisticsCard(isTr),
              const SizedBox(height: 16),
              
              // Additional Metrics
              _buildAdditionalMetricsCard(isTr),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDateFilterSection(bool isTr) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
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
                    colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.date_range, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                isTr ? 'Tarih Aralığı' : 'Date Range',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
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
                _buildFilterChip(isTr ? 'Bu Hafta' : 'Week', 'week'),
                const SizedBox(width: 8),
                _buildFilterChip(isTr ? 'Bu Ay' : 'Month', 'month'),
                const SizedBox(width: 8),
                _buildFilterChip(isTr ? 'Tümü' : 'All', 'all'),
                const SizedBox(width: 8),
                _buildCustomDateButton(isTr),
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
                const Icon(Icons.calendar_today, size: 16, color: Color(0xFF667EEA)),
                const SizedBox(width: 8),
                Text(
                  _selectedFilter == 'all' 
                    ? (isTr ? 'Tüm Zamanlar' : 'All Time')
                    : '${_formatDate(_startDate)} - ${_formatDate(_endDate)}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.black87,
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
              ? const LinearGradient(colors: [Color(0xFF1976D2), Color(0xFF42A5F5)])
              : null,
          color: isSelected ? null : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20),
          boxShadow: isSelected
              ? [BoxShadow(color: const Color(0xFF1976D2).withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 2))]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.black54,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildCustomDateButton(bool isTr) {
    final isSelected = _selectedFilter == 'custom';
    return GestureDetector(
      onTap: _selectCustomDateRange,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(colors: [Color(0xFF667EEA), Color(0xFF764BA2)])
              : null,
          color: isSelected ? null : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.edit_calendar,
              size: 16,
              color: isSelected ? Colors.white : Colors.black54,
            ),
            const SizedBox(width: 4),
            Text(
              isTr ? 'Özel' : 'Custom',
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.black54,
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
    return Row(
      children: [
        Expanded(
          child: _buildSummaryCard(
            isTr ? 'Gelir' : 'Income',
            _totalIncome,
            const [Color(0xFF10B981), Color(0xFF34D399)],
            Icons.trending_up,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildSummaryCard(
            isTr ? 'Gider' : 'Expenses',
            _totalExpenses,
            const [Color(0xFFEF4444), Color(0xFFF87171)],
            Icons.trending_down,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildSummaryCard(
            isTr ? 'Net' : 'Net',
            _netEarnings,
            const [Color(0xFF3B82F6), Color(0xFF60A5FA)],
            Icons.account_balance_wallet,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(String title, double amount, List<Color> colors, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: colors[0].withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white.withOpacity(0.8), size: 24),
          const SizedBox(height: 8),
          Text(
            '\$${amount.abs().toStringAsFixed(0)}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEarningsBreakdownCard(bool isTr) {
    final hasSalary = _totalSalary > 0;
    final hasTips = _totalTips > 0;
    
    if (!hasSalary && !hasTips) {
      return _buildEmptyCard(
        isTr ? 'Kazanç Dağılımı' : 'Earnings Breakdown',
        isTr ? 'Henüz kazanç verisi yok' : 'No earnings data yet',
        Icons.pie_chart_outline,
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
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
                  color: const Color(0xFF10B981).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.donut_large, color: Color(0xFF10B981), size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                isTr ? 'Kazanç Dağılımı' : 'Earnings Breakdown',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 180,
            child: Row(
              children: [
                Expanded(
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 3,
                      centerSpaceRadius: 50,
                      sections: [
                        PieChartSectionData(
                          color: const Color(0xFF3B82F6),
                          value: _totalSalary,
                          title: '${((_totalSalary / _totalIncome) * 100).toStringAsFixed(0)}%',
                          radius: 35,
                          titleStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        PieChartSectionData(
                          color: const Color(0xFFF59E0B),
                          value: _totalTips,
                          title: '${((_totalTips / _totalIncome) * 100).toStringAsFixed(0)}%',
                          radius: 35,
                          titleStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLegendItem(isTr ? 'Maaş' : 'Salary', _totalSalary, const Color(0xFF3B82F6)),
                    const SizedBox(height: 12),
                    _buildLegendItem(isTr ? 'Bahşiş' : 'Tips', _totalTips, const Color(0xFFF59E0B)),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${isTr ? 'Toplam' : 'Total'}: \$${_totalIncome.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF10B981),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, double value, Color color) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
            Text(
              '\$${value.toStringAsFixed(0)}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildExpenseCategoriesCard(bool isTr) {
    if (_filteredExpenses.isEmpty) {
      return _buildEmptyCard(
        isTr ? 'Gider Kategorileri' : 'Expense Categories',
        isTr ? 'Henüz gider yok' : 'No expenses yet',
        Icons.category_outlined,
      );
    }

    // Group expenses by NORMALIZED category (merge "Yemek" and "food" etc.)
    final Map<String, double> categoryTotals = {};
    for (final expense in _filteredExpenses) {
      final normalizedCategory = ExpenseHelpers.normalizeCategory(expense.category);
      categoryTotals[normalizedCategory] = (categoryTotals[normalizedCategory] ?? 0) + expense.amount;
    }

    final sortedCategories = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Container(
      padding: const EdgeInsets.all(20),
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
                child: const Icon(Icons.category, color: Color(0xFFEF4444), size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                isTr ? 'Gider Kategorileri' : 'Expense Categories',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 180,
            child: Row(
              children: [
                Expanded(
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 2,
                      centerSpaceRadius: 40,
                      sections: sortedCategories.asMap().entries.map((entry) {
                        final index = entry.key;
                        final category = entry.value;
                        final percentage = (category.value / _totalExpenses * 100);
                        final categoryColor = ExpenseHelpers.getCategoryColor(category.key);
                        return PieChartSectionData(
                          color: categoryColor,
                          value: category.value,
                          title: percentage >= 10 ? '${percentage.toStringAsFixed(0)}%' : '',
                          radius: 45,
                          titleStyle: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: sortedCategories.take(5).toList().asMap().entries.map((entry) {
                      final category = entry.value;
                      final categoryColor = ExpenseHelpers.getCategoryColor(category.key);
                      final displayName = ExpenseHelpers.getDisplayName(context, category.key);
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: categoryColor,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                displayName,
                                style: const TextStyle(fontSize: 12),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              '\$${category.value.toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEarningsTrendCard(bool isTr) {
    if (_filteredShifts.isEmpty && _filteredExpenses.isEmpty) {
      return _buildEmptyCard(
        isTr ? 'Kazanç Trendi' : 'Earnings Trend',
        isTr ? 'Henüz veri yok' : 'No data yet',
        Icons.show_chart,
      );
    }

    // Generate data points based on date range
    final daysDiff = _endDate.difference(_startDate).inDays + 1;
    final List<FlSpot> incomeSpots = [];
    final List<FlSpot> expenseSpots = [];
    
    for (int i = 0; i < daysDiff && i < 14; i++) {
      final day = _startDate.add(Duration(days: i));
      final dayIncome = widget.shifts
          .where((s) => _isSameDay(s.date, day))
          .fold(0.0, (sum, s) => sum + s.estimatedEarnings);
      final dayExpense = widget.expenses
          .where((e) => _isSameDay(e.date, day))
          .fold(0.0, (sum, e) => sum + e.amount);
      
      incomeSpots.add(FlSpot(i.toDouble(), dayIncome));
      expenseSpots.add(FlSpot(i.toDouble(), dayExpense));
    }

    if (incomeSpots.isEmpty) {
      incomeSpots.add(const FlSpot(0, 0));
    }
    if (expenseSpots.isEmpty) {
      expenseSpots.add(const FlSpot(0, 0));
    }

    final maxY = [...incomeSpots, ...expenseSpots].map((s) => s.y).reduce((a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3B82F6).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.trending_up, color: Color(0xFF3B82F6), size: 20),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    isTr ? 'Kazanç Trendi' : 'Earnings Trend',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              Row(
                children: [
                  _buildSmallLegend(isTr ? 'Gelir' : 'Income', const Color(0xFF10B981)),
                  const SizedBox(width: 12),
                  _buildSmallLegend(isTr ? 'Gider' : 'Expense', const Color(0xFFEF4444)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 200,
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: maxY > 0 ? maxY * 1.2 : 100,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: Colors.grey.shade200,
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        if (value.toInt() >= daysDiff || value.toInt() >= 14) return const SizedBox();
                        final day = _startDate.add(Duration(days: value.toInt()));
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            '${day.day}',
                            style: const TextStyle(fontSize: 10, color: Colors.grey),
                          ),
                        );
                      },
                      interval: daysDiff > 7 ? 2 : 1,
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: incomeSpots,
                    isCurved: true,
                    color: const Color(0xFF10B981),
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(
                        radius: 4,
                        color: Colors.white,
                        strokeWidth: 2,
                        strokeColor: const Color(0xFF10B981),
                      ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          const Color(0xFF10B981).withOpacity(0.3),
                          const Color(0xFF10B981).withOpacity(0.0),
                        ],
                      ),
                    ),
                  ),
                  LineChartBarData(
                    spots: expenseSpots,
                    isCurved: true,
                    color: const Color(0xFFEF4444),
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(
                        radius: 4,
                        color: Colors.white,
                        strokeWidth: 2,
                        strokeColor: const Color(0xFFEF4444),
                      ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          const Color(0xFFEF4444).withOpacity(0.2),
                          const Color(0xFFEF4444).withOpacity(0.0),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmallLegend(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Colors.grey),
        ),
      ],
    );
  }

  Widget _buildIncomeExpenseComparisonCard(bool isTr) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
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
                  color: const Color(0xFF8B5CF6).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.bar_chart, color: Color(0xFF8B5CF6), size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                isTr ? 'Gelir vs Gider' : 'Income vs Expense',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: _buildComparisonBar(
                  isTr ? 'Gelir' : 'Income',
                  _totalIncome,
                  const Color(0xFF10B981),
                  _totalIncome > _totalExpenses ? 1.0 : (_totalIncome / (_totalExpenses > 0 ? _totalExpenses : 1)),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildComparisonBar(
                  isTr ? 'Gider' : 'Expense',
                  _totalExpenses,
                  const Color(0xFFEF4444),
                  _totalExpenses > _totalIncome ? 1.0 : (_totalExpenses / (_totalIncome > 0 ? _totalIncome : 1)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: _netEarnings >= 0 
                    ? const Color(0xFF10B981).withOpacity(0.1)
                    : const Color(0xFFEF4444).withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _netEarnings >= 0 ? Icons.trending_up : Icons.trending_down,
                    color: _netEarnings >= 0 ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${isTr ? 'Net' : 'Net'}: \$${_netEarnings.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: _netEarnings >= 0 ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComparisonBar(String label, double value, Color color, double percentage) {
    return Column(
      children: [
        Container(
          height: 120,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 800),
                curve: Curves.easeOutCubic,
                height: 120 * percentage.clamp(0.0, 1.0),
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [color, color.withOpacity(0.7)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              Positioned(
                bottom: 8,
                child: Text(
                  '\$${value.toStringAsFixed(0)}',
                  style: TextStyle(
                    color: percentage > 0.3 ? Colors.white : Colors.black87,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: Colors.black54,
          ),
        ),
      ],
    );
  }

  Widget _buildShiftStatisticsCard(bool isTr) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1976D2), Color(0xFF42A5F5)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1976D2).withOpacity(0.3),
            blurRadius: 12,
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
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.work, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                isTr ? 'Vardiya İstatistikleri' : 'Shift Statistics',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _buildShiftStatItem(
                  isTr ? 'Vardiya' : 'Shifts',
                  _shiftCount.toString(),
                  Icons.calendar_today,
                ),
              ),
              Expanded(
                child: _buildShiftStatItem(
                  isTr ? 'Saat' : 'Hours',
                  '${_totalHours.toStringAsFixed(1)}h',
                  Icons.access_time,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildShiftStatItem(
                  isTr ? 'Ort/Vardiya' : 'Avg/Shift',
                  '\$${_avgEarningsPerShift.toStringAsFixed(0)}',
                  Icons.attach_money,
                ),
              ),
              Expanded(
                child: _buildShiftStatItem(
                  isTr ? 'Ort Saat' : 'Avg Hours',
                  '${_avgHoursPerShift.toStringAsFixed(1)}h',
                  Icons.schedule,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildShiftStatItem(String label, String value, IconData icon) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white.withOpacity(0.8), size: 20),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.8),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAdditionalMetricsCard(bool isTr) {
    // Calculate actual days with shifts (not calendar days)
    final Set<String> daysWithShifts = {};
    for (final shift in _filteredShifts) {
      daysWithShifts.add('${shift.date.year}-${shift.date.month}-${shift.date.day}');
    }
    final actualWorkDays = daysWithShifts.length;
    
    // Daily average based on actual work days
    final dailyAvgIncome = actualWorkDays > 0 ? _totalIncome / actualWorkDays : 0.0;
    final dailyAvgExpense = actualWorkDays > 0 ? _totalExpenses / actualWorkDays : 0.0;
    final dailyAvgNet = dailyAvgIncome - dailyAvgExpense;
    
    // Savings Rate = Net / Income (how much you keep from what you earn)
    final savingsRate = _totalIncome > 0 ? ((_netEarnings / _totalIncome) * 100) : 0.0;
    
    // Monthly projection based on actual work pattern
    // Assumes same work pattern continues (work days per week ratio)
    final projectedMonthly = dailyAvgNet * 22; // Assuming ~22 work days per month
    
    return Container(
      padding: const EdgeInsets.all(20),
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
                child: const Icon(Icons.insights, color: Color(0xFF6366F1), size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                isTr ? 'Finansal Özet' : 'Financial Summary',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 20),
          
          // Savings Rate with explanation
          _buildMetricWithExplanation(
            isTr ? 'Tasarruf Oranı' : 'Savings Rate',
            '${savingsRate.toStringAsFixed(1)}%',
            isTr 
                ? 'Kazancınızın %${savingsRate.toStringAsFixed(0)}i kaldı (Gelir - Gider / Gelir)' 
                : '${savingsRate.toStringAsFixed(0)}% of your income remained after expenses',
            savingsRate >= 0 ? const Color(0xFF10B981) : const Color(0xFFEF4444),
            Icons.savings,
          ),
          const SizedBox(height: 12),
          
          // Hourly Rate
          _buildMetricWithExplanation(
            isTr ? 'Saatlik Ücret' : 'Hourly Rate',
            '\$${_avgHourlyRate.toStringAsFixed(2)}',
            isTr 
                ? '${_totalHours.toStringAsFixed(1)} saat çalışma için \$${_totalIncome.toStringAsFixed(0)} kazandınız'
                : 'Earned \$${_totalIncome.toStringAsFixed(0)} for ${_totalHours.toStringAsFixed(1)} hours worked',
            const Color(0xFF3B82F6),
            Icons.timer,
          ),
          const SizedBox(height: 12),
          
          // Daily Average (per work day)
          _buildMetricWithExplanation(
            isTr ? 'İş Günü Ortalaması' : 'Per Work Day',
            '\$${dailyAvgNet.toStringAsFixed(0)}',
            isTr 
                ? '$actualWorkDays iş gününde günlük ortalama net kazanç'
                : 'Average net earnings across $actualWorkDays work days',
            const Color(0xFFF59E0B),
            Icons.today,
          ),
          const SizedBox(height: 12),
          
          // Monthly Projection
          _buildMetricWithExplanation(
            isTr ? 'Aylık Tahmin' : 'Monthly Estimate',
            '\$${projectedMonthly.toStringAsFixed(0)}',
            isTr 
                ? 'Ayda 22 iş günü ile tahmini net kazanç'
                : 'Estimated monthly net with 22 work days',
            const Color(0xFF8B5CF6),
            Icons.calendar_month,
          ),
        ],
      ),
    );
  }
  
  Widget _buildMetricWithExplanation(String label, String value, String explanation, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withAlpha(50)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
              const Spacer(),
              Text(
                value,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            explanation,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricItem(String label, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              const Spacer(),
              Text(
                value,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCard(String title, String message, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: Colors.grey.shade400, size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 32),
          Icon(
            icon,
            size: 48,
            color: Colors.grey.shade300,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade500,
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final months = AppLocalizations.of(context)!.localeName.startsWith('tr')
        ? ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara']
        : ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${date.day} ${months[date.month - 1]}';
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
