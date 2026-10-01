import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../models/expense.dart';

/// A pie chart widget that displays expenses by category for a given week.
class ExpensePieChart extends StatelessWidget {
  final List<Expense> expenses;
  final DateTime selectedStartOfWeek;
  final String title;

  const ExpensePieChart({
    super.key,
    required this.expenses,
    required this.selectedStartOfWeek,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      elevation: 4,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 200,
              child: PieChart(
                PieChartData(
                  sections: _generatePieChartData(),
                  sectionsSpace: 2,
                  centerSpaceRadius: 40,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Wrap(spacing: 16, children: _generateLegend()),
          ],
        ),
      ),
    );
  }

  /// Get expenses grouped by category for the selected week
  Map<String, double> _getExpensesByCategory() {
    DateTime endOfWeek = selectedStartOfWeek.add(const Duration(days: 6));
    Map<String, double> dataMap = {};

    expenses
        .where(
          (expense) =>
              expense.date.isAfter(
                selectedStartOfWeek.subtract(const Duration(days: 1)),
              ) &&
              expense.date.isBefore(endOfWeek.add(const Duration(days: 1))),
        )
        .forEach((expense) {
          String category = expense.category;
          double amount = expense.amount;
          if (dataMap.containsKey(category)) {
            dataMap[category] = dataMap[category]! + amount;
          } else {
            dataMap[category] = amount;
          }
        });

    return dataMap;
  }

  /// Generate pie chart sections from expense data
  List<PieChartSectionData> _generatePieChartData() {
    Map<String, double> dataMap = _getExpensesByCategory();

    return dataMap.entries.map((entry) {
      return PieChartSectionData(
        color:
            Colors.primaries[dataMap.keys.toList().indexOf(entry.key) %
                Colors.primaries.length],
        value: entry.value,
        title: entry.value.toStringAsFixed(0),
        radius: 50,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();
  }

  /// Generate legend items for the pie chart
  List<Widget> _generateLegend() {
    Map<String, double> dataMap = _getExpensesByCategory();

    return dataMap.keys.map((category) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 12,
            height: 12,
            color:
                Colors.primaries[dataMap.keys.toList().indexOf(category) %
                    Colors.primaries.length],
          ),
          const SizedBox(width: 4),
          Text(category, style: const TextStyle(fontSize: 12)),
        ],
      );
    }).toList();
  }
}
