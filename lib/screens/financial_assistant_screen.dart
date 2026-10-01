import 'package:flutter/material.dart';
import '../models/shift.dart';
import '../models/expense.dart';
import '../core/utils/financial_analyzer.dart';
import '../l10n/app_localizations.dart';

class FinancialAssistantScreen extends StatefulWidget {
  final List<Shift> allShifts;
  final List<Expense> allExpenses;

  const FinancialAssistantScreen({
    super.key,
    required this.allShifts,
    required this.allExpenses,
  });

  @override
  State<FinancialAssistantScreen> createState() =>
      _FinancialAssistantScreenState();
}

class _FinancialAssistantScreenState extends State<FinancialAssistantScreen> {
  late FinancialAnalyzer _analyzer;
  int? _selectedCardIndex;

  @override
  void initState() {
    super.initState();
    _analyzer = FinancialAnalyzer(
      shifts: widget.allShifts,
      expenses: widget.allExpenses,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.financialAssistant),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.deepPurple,
              Colors.deepPurple.shade300,
              Colors.grey.shade50,
            ],
            stops: const [0.0, 0.15, 0.3],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Card
                _buildHeaderCard(l10n),
                const SizedBox(height: 24),

                // Question Cards
                _buildQuestionCard(
                  index: 0,
                  icon: Icons.savings,
                  iconColor: Colors.purple,
                  title: l10n.monthlySavingsPrediction,
                  question: l10n.monthlySavingsQuestion,
                  onTap: () => _showAnalysisResult(0),
                ),
                const SizedBox(height: 16),

                _buildQuestionCard(
                  index: 1,
                  icon: Icons.trending_down,
                  iconColor: Colors.red,
                  title: l10n.expensePrediction,
                  question: l10n.expenseQuestion,
                  onTap: () => _showAnalysisResult(1),
                ),
                const SizedBox(height: 16),

                _buildQuestionCard(
                  index: 2,
                  icon: Icons.trending_up,
                  iconColor: Colors.green,
                  title: l10n.incomePrediction,
                  question: l10n.incomeQuestion,
                  onTap: () => _showAnalysisResult(2),
                ),
                const SizedBox(height: 16),

                _buildQuestionCard(
                  index: 3,
                  icon: Icons.analytics,
                  iconColor: Colors.blue,
                  title: l10n.trendAnalysis,
                  question: l10n.trendQuestion,
                  onTap: () => _showAnalysisResult(3),
                ),

                const SizedBox(height: 24),

                // Info Card
                _buildInfoCard(l10n),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard(AppLocalizations l10n) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Color.fromRGBO(103, 58, 183, 0.2),
            spreadRadius: 2,
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.deepPurple.shade400,
                  Colors.deepPurple.shade700,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color.fromRGBO(103, 58, 183, 0.4),
                  spreadRadius: 2,
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: const Icon(Icons.psychology, color: Colors.white, size: 36),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.financialAssistant,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.financialAssistantDescription,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade600,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionCard({
    required int index,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String question,
    required VoidCallback onTap,
  }) {
    final isSelected = _selectedCardIndex == index;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isSelected ? iconColor : Colors.transparent,
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: isSelected
                      ? Color.fromRGBO(
                          (iconColor.r * 255).round().clamp(0, 255),
                          (iconColor.g * 255).round().clamp(0, 255),
                          (iconColor.b * 255).round().clamp(0, 255),
                          0.2,
                        )
                      : Color.fromRGBO(158, 158, 158, 0.1),
                  spreadRadius: isSelected ? 2 : 1,
                  blurRadius: isSelected ? 12 : 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: Color.fromRGBO(
                      (iconColor.r * 255).round().clamp(0, 255),
                      (iconColor.g * 255).round().clamp(0, 255),
                      (iconColor.b * 255).round().clamp(0, 255),
                      0.1,
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: iconColor, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        question,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  color: Colors.grey.shade400,
                  size: 16,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard(AppLocalizations l10n) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Color.fromRGBO(33, 150, 243, 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Color.fromRGBO(33, 150, 243, 0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: Colors.blue.shade600, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              l10n.financialAssistantInfo,
              style: TextStyle(
                fontSize: 13,
                color: Colors.blue.shade700,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showAnalysisResult(int index) {
    setState(() {
      _selectedCardIndex = index;
    });

    final l10n = AppLocalizations.of(context)!;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildResultSheet(index, l10n),
    ).then((_) {
      setState(() {
        _selectedCardIndex = null;
      });
    });
  }

  Widget _buildResultSheet(int index, AppLocalizations l10n) {
    switch (index) {
      case 0:
        return _buildSavingsPredictionSheet(l10n);
      case 1:
        return _buildExpensePredictionSheet(l10n);
      case 2:
        return _buildIncomePredictionSheet(l10n);
      case 3:
        return _buildTrendAnalysisSheet(l10n);
      default:
        return const SizedBox();
    }
  }

  Widget _buildSavingsPredictionSheet(AppLocalizations l10n) {
    final result = _analyzer.calculateMonthlySavingsPrediction();
    final details = result.details;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 24),
          _buildResultIcon(Icons.savings, Colors.purple, result.isPositive),
          const SizedBox(height: 16),
          Text(
            l10n.monthlySavingsPrediction,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 24),
          _buildResultValue(result.value, result.isPositive),
          const SizedBox(height: 16),
          Text(
            result.isPositive
                ? l10n.savingsPredictionPositive
                : l10n.savingsPredictionNegative,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
          ),
          if (details != null) ...[
            const SizedBox(height: 24),
            _buildDetailRow(
              l10n.predictedIncome,
              details['predictedTotalIncome'],
              Colors.green,
            ),
            _buildDetailRow(
              l10n.predictedExpenses,
              details['predictedTotalExpense'],
              Colors.red,
            ),
            _buildDetailRow(
              l10n.currentIncomeLabel,
              details['currentIncome'],
              Colors.teal,
            ),
            _buildDetailRow(
              l10n.currentExpensesLabel,
              details['currentExpense'],
              Colors.orange,
            ),
            _buildDetailRow(
              l10n.avgPerWorkDay,
              details['avgDailyEarning'],
              Colors.blue,
            ),
            _buildDetailRow(
              l10n.avgPerSpendDay,
              details['avgDailySpending'],
              Colors.purple,
            ),
            _buildDetailRow(
              l10n.workDaysThisMonth,
              details['workDaysThisMonth'].toDouble(),
              Colors.indigo,
              isNumber: true,
            ),
            _buildDetailRow(
              l10n.spendDaysThisMonth,
              details['spendDaysThisMonth'].toDouble(),
              Colors.pink,
              isNumber: true,
            ),
            _buildDetailRow(
              l10n.daysRemaining,
              details['daysRemaining'].toDouble(),
              Colors.grey,
              isNumber: true,
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildExpensePredictionSheet(AppLocalizations l10n) {
    final result = _analyzer.calculateExpensePrediction();
    final details = result.details;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 24),
          _buildResultIcon(Icons.trending_down, Colors.red, !result.isPositive),
          const SizedBox(height: 16),
          Text(
            l10n.expensePrediction,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 24),
          _buildResultValue(result.value, false, prefix: '-'),
          const SizedBox(height: 16),
          Text(
            l10n.expensePredictionDescription,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
          ),
          if (details != null) ...[
            const SizedBox(height: 24),
            _buildDetailRow(
              l10n.currentExpensesLabel,
              details['currentMonthExpense'],
              Colors.red,
            ),
            _buildDetailRow(
              l10n.avgPerSpendDay,
              details['avgPerSpendDay'],
              Colors.orange,
            ),
            _buildDetailRow(
              l10n.spendDaysThisMonth,
              details['spendDaysThisMonth'].toDouble(),
              Colors.purple,
              isNumber: true,
            ),
            _buildDetailRow(
              l10n.totalSpendDays,
              details['totalSpendDays'].toDouble(),
              Colors.teal,
              isNumber: true,
            ),
            _buildDetailRow(
              l10n.estimatedRemainingSpendDays,
              details['estimatedRemainingSpendDays'].toDouble(),
              Colors.blue,
              isNumber: true,
            ),
            _buildDetailRow(
              l10n.projectedAdditional,
              details['projectedAdditional'],
              Colors.pink,
            ),
            _buildDetailRow(
              l10n.daysRemaining,
              details['daysRemaining'].toDouble(),
              Colors.grey,
              isNumber: true,
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildIncomePredictionSheet(AppLocalizations l10n) {
    final result = _analyzer.calculateIncomePrediction();
    final details = result.details;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 24),
          _buildResultIcon(Icons.trending_up, Colors.green, true),
          const SizedBox(height: 16),
          Text(
            l10n.incomePrediction,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 24),
          _buildResultValue(result.value, true, prefix: '+'),
          const SizedBox(height: 16),
          Text(
            l10n.incomePredictionDescription,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
          ),
          if (details != null) ...[
            const SizedBox(height: 24),
            _buildDetailRow(
              l10n.currentIncomeLabel,
              details['currentMonthIncome'],
              Colors.green,
            ),
            _buildDetailRow(
              l10n.avgPerWorkDay,
              details['avgPerWorkDay'],
              Colors.blue,
            ),
            _buildDetailRow(
              l10n.averagePerShift,
              details['avgPerShift'],
              Colors.purple,
            ),
            _buildDetailRow(
              l10n.workDaysThisMonth,
              details['workDaysThisMonth'].toDouble(),
              Colors.teal,
              isNumber: true,
            ),
            _buildDetailRow(
              l10n.totalWorkDays,
              details['totalWorkDays'].toDouble(),
              Colors.indigo,
              isNumber: true,
            ),
            _buildDetailRow(
              l10n.currentMonthShifts,
              details['currentMonthShifts'].toDouble(),
              Colors.orange,
              isNumber: true,
            ),
            _buildDetailRow(
              l10n.estimatedRemainingWorkDays,
              details['estimatedRemainingWorkDays'].toDouble(),
              Colors.pink,
              isNumber: true,
            ),
            _buildDetailRow(
              l10n.projectedAdditional,
              details['projectedAdditional'],
              Colors.cyan,
            ),
            _buildDetailRow(
              l10n.daysRemaining,
              details['daysRemaining'].toDouble(),
              Colors.grey,
              isNumber: true,
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildTrendAnalysisSheet(AppLocalizations l10n) {
    final result = _analyzer.analyzeTrend();

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 24),
          _buildResultIcon(Icons.analytics, Colors.blue, true),
          const SizedBox(height: 16),
          Text(
            l10n.trendAnalysis,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 24),

          // Income Trend
          _buildTrendRow(
            l10n.incomeTrend,
            result.incomeDirection,
            result.incomeChangePercent,
            Colors.green,
            l10n,
          ),
          const SizedBox(height: 16),

          // Expense Trend
          _buildTrendRow(
            l10n.expenseTrend,
            result.expenseDirection,
            result.expenseChangePercent,
            Colors.red,
            l10n,
          ),

          const SizedBox(height: 24),

          // Summary
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _getLocalizedTrendSummary(result, l10n),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.blue.shade700,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildResultIcon(IconData icon, Color color, bool isPositive) {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        color: Color.fromRGBO(
          (color.r * 255).round().clamp(0, 255),
          (color.g * 255).round().clamp(0, 255),
          (color.b * 255).round().clamp(0, 255),
          0.1,
        ),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: 40),
    );
  }

  Widget _buildResultValue(
    double value,
    bool isPositive, {
    String prefix = '',
  }) {
    return Text(
      '$prefix\$${value.abs().toStringAsFixed(2)}',
      style: TextStyle(
        fontSize: 36,
        fontWeight: FontWeight.bold,
        color: isPositive ? Colors.green : Colors.red,
      ),
    );
  }

  Widget _buildDetailRow(
    String label,
    double value,
    Color color, {
    bool isNumber = false,
    bool isDecimal = false,
  }) {
    String displayValue;
    if (isNumber) {
      displayValue = value.toInt().toString();
    } else if (isDecimal) {
      displayValue = value.toStringAsFixed(1);
    } else {
      displayValue = '\$${value.toStringAsFixed(2)}';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Color.fromRGBO(
                (color.r * 255).round().clamp(0, 255),
                (color.g * 255).round().clamp(0, 255),
                (color.b * 255).round().clamp(0, 255),
                0.1,
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              displayValue,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrendRow(
    String label,
    TrendDirection direction,
    double changePercent,
    Color baseColor,
    AppLocalizations l10n,
  ) {
    IconData icon;
    Color color;
    String directionText;

    switch (direction) {
      case TrendDirection.increasing:
        icon = Icons.arrow_upward;
        color = baseColor == Colors.green ? Colors.green : Colors.red;
        directionText = l10n.increasing;
        break;
      case TrendDirection.decreasing:
        icon = Icons.arrow_downward;
        color = baseColor == Colors.green ? Colors.red : Colors.green;
        directionText = l10n.decreasing;
        break;
      case TrendDirection.stable:
        icon = Icons.remove;
        color = Colors.grey;
        directionText = l10n.stable;
        break;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Color.fromRGBO(
          (color.r * 255).round().clamp(0, 255),
          (color.g * 255).round().clamp(0, 255),
          (color.b * 255).round().clamp(0, 255),
          0.1,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Color.fromRGBO(
            (color.r * 255).round().clamp(0, 255),
            (color.g * 255).round().clamp(0, 255),
            (color.b * 255).round().clamp(0, 255),
            0.3,
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                ),
                Text(
                  directionText,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${changePercent >= 0 ? '+' : ''}${changePercent.toStringAsFixed(1)}%',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  String _getLocalizedTrendSummary(
    TrendAnalysisResult result,
    AppLocalizations l10n,
  ) {
    final income = result.incomeDirection;
    final expense = result.expenseDirection;

    if (income == TrendDirection.increasing &&
        expense == TrendDirection.decreasing) {
      return l10n.trendSummaryBest;
    } else if (income == TrendDirection.increasing &&
        expense == TrendDirection.stable) {
      return l10n.trendSummaryGood;
    } else if (income == TrendDirection.increasing &&
        expense == TrendDirection.increasing) {
      return l10n.trendSummaryBothUp;
    } else if (income == TrendDirection.stable &&
        expense == TrendDirection.decreasing) {
      return l10n.trendSummaryExpenseDown;
    } else if (income == TrendDirection.stable &&
        expense == TrendDirection.stable) {
      return l10n.trendSummaryStable;
    } else if (income == TrendDirection.stable &&
        expense == TrendDirection.increasing) {
      return l10n.trendSummaryExpenseUp;
    } else if (income == TrendDirection.decreasing &&
        expense == TrendDirection.decreasing) {
      return l10n.trendSummaryBothDown;
    } else if (income == TrendDirection.decreasing &&
        expense == TrendDirection.stable) {
      return l10n.trendSummaryIncomeDown;
    } else {
      return l10n.trendSummaryWorst;
    }
  }
}
