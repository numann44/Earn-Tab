import 'package:earn_tab/core/utils/statistics_calculator.dart';
import 'package:earn_tab/models/expense.dart';
import 'package:earn_tab/models/shift.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Shift earnings', () {
    test('combines hourly earnings and tips', () {
      final shift = Shift(
        id: 'shift-1',
        date: DateTime(2026, 7, 10),
        workingHours: 8,
        hourlyRate: 15,
        tips: 30,
      );

      expect(shift.salary, 120);
      expect(shift.totalEarnings, 150);
    });

    test('does not count a planned shift as earned income', () {
      final shift = Shift(
        id: 'planned-1',
        date: DateTime(2026, 7, 11),
        workingHours: 8,
        hourlyRate: 15,
        tips: 30,
        isPlannedShift: true,
      );

      expect(shift.totalEarnings, 0);
    });
  });

  group('StatisticsCalculator', () {
    late StatisticsCalculator calculator;

    setUp(() {
      calculator = StatisticsCalculator(
        shifts: [
          Shift(
            id: 'shift-1',
            date: DateTime(2026, 7, 6),
            workingHours: 8,
            hourlyRate: 15,
            tips: 20,
          ),
          Shift(
            id: 'shift-2',
            date: DateTime(2026, 7, 8),
            workingHours: 6,
            hourlyRate: 16,
            tips: 4,
          ),
          Shift(
            id: 'shift-3',
            date: DateTime(2026, 8, 1),
            workingHours: 5,
            hourlyRate: 18,
          ),
        ],
        expenses: [
          Expense(
            id: 'expense-1',
            title: 'Groceries',
            amount: 40,
            date: DateTime(2026, 7, 6),
            category: 'market',
          ),
          Expense(
            id: 'expense-2',
            title: 'Transport',
            amount: 15,
            date: DateTime(2026, 7, 8),
            category: 'transport',
          ),
        ],
      );
    });

    test('calculates daily income, expense, and net earnings', () {
      final day = DateTime(2026, 7, 6);

      expect(calculator.getTotalIncomeForDay(day), 140);
      expect(calculator.getTotalExpenseForDay(day), 40);
      expect(calculator.getNetEarningsForDay(day), 100);
    });

    test('uses inclusive week and month boundaries', () {
      expect(calculator.getTotalIncomeForWeek(DateTime(2026, 7, 6)), 240);
      expect(calculator.getTotalIncomeForMonth(DateTime(2026, 7)), 240);
      expect(calculator.getTotalIncomeForMonth(DateTime(2026, 8)), 90);
    });

    test('calculates income, expenses, and net earnings for a date range', () {
      final startDate = DateTime(2026, 7, 6);
      final endDate = DateTime(2026, 7, 8);

      expect(calculator.getTotalIncomeForDateRange(startDate, endDate), 240);
      expect(calculator.getTotalExpenseForDateRange(startDate, endDate), 55);
      expect(calculator.getNetEarningsForDateRange(startDate, endDate), 185);
    });

    test('groups expenses by category', () {
      expect(calculator.getExpensesByCategory(), {
        'market': 40,
        'transport': 15,
      });
    });
  });
}
