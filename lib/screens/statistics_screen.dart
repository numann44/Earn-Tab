import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/expense.dart';
import '../models/shift.dart';

class StatisticsScreen extends StatefulWidget {
  final List<Expense> expenses;
  final List<Shift> shifts;
  final Function(int)? onTabChange;

  const StatisticsScreen({Key? key, required this.expenses, required this.shifts, this.onTabChange}) : super(key: key);

  @override
  _StatisticsScreenState createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  DateTime _selectedStartOfWeek = DateTime.now().subtract(Duration(days: DateTime.now().weekday - 1));

  @override
  Widget build(BuildContext context) {
    final hasExpenses = widget.expenses.isNotEmpty;
    final hasShifts = widget.shifts.isNotEmpty;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistics'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_today),
            onPressed: () async {
              DateTime? picked = await showDatePicker(
                context: context,
                initialDate: _selectedStartOfWeek,
                firstDate: DateTime(2020),
                lastDate: DateTime(2101),
              );
              if (picked != null) {
                setState(() {
                  _selectedStartOfWeek = picked.subtract(Duration(days: picked.weekday - 1));
                });
              }
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Pie Chart Section
              if (hasExpenses) ...[
                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 4,
                  margin: EdgeInsets.only(bottom: 16),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        Container(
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
                        Wrap(
                          spacing: 16,
                          children: _generateLegend(),
                        ),
                      ],
                    ),
                  ),
                ),
              ] else ...[
                _buildEmptyStateMessage('No expenses recorded yet!', 'Go to Expenses'),
              ],

              // Bar Chart Section
              if (hasShifts) ...[
                SizedBox(
                  height: 300,
                  child: Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    elevation: 4,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: BarChart(
                        BarChartData(
                          alignment: BarChartAlignment.spaceAround,
                          maxY: _calculateMaxY(),
                          barGroups: _generateBarChartData(),
                          groupsSpace: 12,
                          titlesData: FlTitlesData(
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (value, meta) {
                                  return Text(
                                    ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][value.toInt()],
                                    style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 10),
                                  );
                                },
                              ),
                            ),
                            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          ),
                          borderData: FlBorderData(
                            show: false,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ] else ...[
                _buildEmptyStateMessage('No shifts recorded yet!', 'Go to Shifts'),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<PieChartSectionData> _generatePieChartData() {
    Map<String, double> dataMap = {};
    DateTime endOfWeek = _selectedStartOfWeek.add(Duration(days: 6));

    widget.expenses
        .where((expense) => expense.date.isAfter(_selectedStartOfWeek.subtract(Duration(days: 1))) && 
                            expense.date.isBefore(endOfWeek.add(Duration(days: 1))))
        .forEach((expense) {
      String category = expense.category;
      double amount = expense.amount;
      if (dataMap.containsKey(category)) {
        dataMap[category] = dataMap[category]! + amount;
      } else {
        dataMap[category] = amount;
      }
    });

    return dataMap.entries.map((entry) {
      return PieChartSectionData(
        color: Colors.primaries[dataMap.keys.toList().indexOf(entry.key) % Colors.primaries.length],
        value: entry.value,
        title: entry.value.toStringAsFixed(0),
        radius: 50,
        titleStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
      );
    }).toList();
  }

  List<Widget> _generateLegend() {
    Map<String, double> dataMap = {};
    DateTime endOfWeek = _selectedStartOfWeek.add(Duration(days: 6));

    widget.expenses
        .where((expense) => expense.date.isAfter(_selectedStartOfWeek.subtract(Duration(days: 1))) && 
                            expense.date.isBefore(endOfWeek.add(Duration(days: 1))))
        .forEach((expense) {
      String category = expense.category;
      double amount = expense.amount;
      if (dataMap.containsKey(category)) {
        dataMap[category] = dataMap[category]! + amount;
      } else {
        dataMap[category] = amount;
      }
    });

    return dataMap.keys.map((category) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 12,
            height: 12,
            color: Colors.primaries[dataMap.keys.toList().indexOf(category) % Colors.primaries.length],
          ),
          const SizedBox(width: 4),
          Text(category, style: const TextStyle(fontSize: 12)),
        ],
      );
    }).toList();
  }

  List<BarChartGroupData> _generateBarChartData() {
    List<BarChartGroupData> barGroups = [];
    List<String> days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

    for (int i = 0; i < 7; i++) {
      double income = _getTotalIncomeForDay(_selectedStartOfWeek.add(Duration(days: i)));
      double expense = _getTotalExpenseForDay(_selectedStartOfWeek.add(Duration(days: i)));

      barGroups.add(
        BarChartGroupData(
          x: i,
          barRods: [
BarChartRodData(toY: income, color: Colors.blue, width: 15),
            BarChartRodData(toY: expense, color: Colors.red, width: 15),
          ],
        ),
      );
    }

    return barGroups;
  }

  double _getTotalIncomeForDay(DateTime day) {
    return widget.shifts
.where((shift) => isSameDay(day, shift.date))
        .fold(0.0, (prev, shift) => prev + shift.estimatedEarnings);
  }

  double _getTotalExpenseForDay(DateTime day) {
    return widget.expenses
.where((expense) => isSameDay(day, expense.date))
        .fold(0.0, (prev, expense) => prev + expense.amount);
  }

  bool isSameDay(DateTime day1, DateTime day2) {
    return day1.year == day2.year && day1.month == day2.month && day1.day == day2.day;
  }

  double _calculateMaxY() {
    double maxValue = 0;
    for (int i = 0; i < 7; i++) {
      double income = _getTotalIncomeForDay(_selectedStartOfWeek.add(Duration(days: i)));
      double expense = _getTotalExpenseForDay(_selectedStartOfWeek.add(Duration(days: i)));
      maxValue = [maxValue, income, expense].reduce((a, b) => a > b ? a : b);
    }
    return maxValue * 1.2; // Add 20% padding
  }

  Widget _buildEmptyStateMessage(String message, String buttonText) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            message,
            style: const TextStyle(fontSize: 16, color: Colors.grey),
          ),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: () {
              if (widget.onTabChange != null) {
                if (buttonText == 'Go to Expenses') {
                  widget.onTabChange!(1); // Navigate to Expenses Tab (index 1)
                } else if (buttonText == 'Go to Shifts') {
                  widget.onTabChange!(2); // Navigate to Shifts Tab (index 2)
                }
              }
            },
            child: Text(buttonText),
          ),
        ],
      ),
    );
  }
}
