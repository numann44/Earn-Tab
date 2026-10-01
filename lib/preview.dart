import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme/app_theme.dart';
import 'l10n/app_localizations.dart';
import 'models/earning_goal.dart';
import 'models/expense.dart';
import 'models/expense_limit.dart';
import 'models/shift.dart';
import 'screens/expense_list_page.dart';
import 'screens/home_screen.dart';
import 'screens/shift_schedule_page.dart';
import 'screens/statistics_screen.dart';

/// Read-only gallery of the real screens. No Firebase or store initialization.
void main() => runApp(const EarnTabPreview());

class EarnTabPreview extends StatefulWidget {
  final int initialScreen;
  const EarnTabPreview({super.key, this.initialScreen = 0});

  @override
  State<EarnTabPreview> createState() => _EarnTabPreviewState();
}

class _EarnTabPreviewState extends State<EarnTabPreview> {
  late int _selected = widget.initialScreen;
  final DateTime _today = DateUtils.dateOnly(DateTime.now());

  late final List<Shift> _shifts = List.generate(18, (index) {
    return Shift(
      id: 'sample-shift-$index',
      date: _today.subtract(Duration(days: index)),
      workingHours: index.isEven ? 8 : 6.5,
      hourlyRate: 18.5,
      tips: index.isEven ? 42 : 28,
      jobTitle: 'Beachside Café',
      startTime: '09:00',
      endTime: index.isEven ? '17:00' : '15:30',
      isConfirmed: true,
    );
  });

  late final List<Expense> _expenses = [
    Expense(
      id: 'sample-1',
      title: 'Weekly groceries',
      amount: 48.75,
      date: _today,
      category: 'market',
    ),
    Expense(
      id: 'sample-2',
      title: 'Bus pass',
      amount: 24,
      date: _today,
      category: 'transport',
    ),
    Expense(
      id: 'sample-3',
      title: 'Lunch with friends',
      amount: 16.50,
      date: _today,
      category: 'food',
    ),
    Expense(
      id: 'sample-4',
      title: 'Weekend activities',
      amount: 35,
      date: _today.subtract(const Duration(days: 1)),
      category: 'fun',
    ),
  ];

  late final List<ExpenseLimit> _limits = [
    ExpenseLimit(
      id: 'sample-limit-1',
      category: 'market',
      limitAmount: 100,
      period: 'weekly',
      createdAt: _today,
    ),
    ExpenseLimit(
      id: 'sample-limit-2',
      category: 'food',
      limitAmount: 60,
      period: 'weekly',
      createdAt: _today,
    ),
  ];

  Widget _screen() => switch (_selected) {
    0 => HomeScreen(
      isShiftActive: false,
      elapsedTime: Duration.zero,
      earnedAmount: 0,
      hourlyRate: 18.5,
      onStartShift: () {},
      onStopShift: () {},
      shifts: _shifts,
      allShifts: _shifts,
      expenses: _expenses,
      allExpenses: _expenses,
      selectedPeriod: 'all',
      onPeriodChanged: (_) {},
      premiumBanner: const SizedBox.shrink(),
      goalsStream: () => Stream.value([
        EarningGoal(
          id: 'sample-goal',
          targetAmount: 5000,
          createdDate: _today.subtract(const Duration(days: 30)),
          targetDate: _today.add(const Duration(days: 60)),
        ),
      ]),
    ),
    1 => ExpenseListPage(
      expenses: _expenses,
      limitsStream: () => Stream.value(_limits),
    ),
    2 => ShiftSchedulePage(
      shifts: [
        ..._shifts,
        Shift(
          id: 'sample-planned',
          date: _today.add(const Duration(days: 1)),
          workingHours: 0,
          hourlyRate: 18.5,
          isPlannedShift: true,
          plannedStartTime: '09:00',
          plannedEndTime: '17:00',
          jobTitle: 'Beachside Café',
        ),
      ],
    ),
    _ => StatisticsScreen(expenses: _expenses, shifts: _shifts),
  };

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'EarnTab Preview',
    debugShowCheckedModeBanner: false,
    locale: const Locale('en'),
    supportedLocales: const [Locale('en'), Locale('tr')],
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: AppTheme.light,
    home: Scaffold(
      appBar: AppBar(
        title: const Text('EarnTab'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                'PREVIEW · SAMPLE DATA',
                style: TextStyle(fontSize: 10, letterSpacing: 0.8),
              ),
            ),
          ),
        ],
      ),
      body: IgnorePointer(
        child: KeyedSubtree(key: ValueKey(_selected), child: _screen()),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selected,
        onDestinationSelected: (index) => setState(() => _selected = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            label: 'Expenses',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            label: 'Shifts',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart),
            label: 'Statistics',
          ),
        ],
      ),
    ),
  );
}
