import 'package:flutter/foundation.dart';
import '../services/goal_notification_service.dart';
import '../models/earning_goal.dart';
import '../models/shift.dart';
import '../models/expense.dart';

/// Example showing how to use the goal progress reminder system
class GoalReminderExample {
  final GoalNotificationService _goalService = GoalNotificationService();

  /// Initialize the reminder system
  Future<void> initializeReminderSystem() async {
    await _goalService.initialize();
    debugPrint('Goal reminder system initialized');
  }

  /// Example: Send immediate goal reminder (test)
  Future<void> sendImmediateReminders() async {
    // Example data - in your app, fetch from your providers
    final goals = [
      EarningGoal(
        id: 'goal1',
        targetAmount: 1000.0,
        createdDate: DateTime.now().subtract(const Duration(days: 10)),
        targetDate: DateTime.now().add(const Duration(days: 20)),
      ),
    ];

    final shifts = <Shift>[
      // Your shift data here
    ];

    final expenses = <Expense>[
      // Your expense data here
    ];

    // Save current data for periodic reminders
    await _goalService.checkGoalProgressReminder(
      goals: goals,
      shifts: shifts,
      expenses: expenses,
    );

    // Note: sendTestReminder method was removed from GoalNotificationService
    // The checkGoalProgressReminder method handles reminder logic now
    // await _goalService.sendTestReminder();

    debugPrint('Goal progress check complete');
  }

  /// Example: How to integrate with your existing providers
  Future<void> integrateWithProviders() async {
    // This is how you might integrate this with your existing code:
    /*
    final shiftProvider = Provider.of<ShiftProvider>(context, listen: false);
    final goals = await getEarningGoals(); // Your method to get goals
    final shifts = shiftProvider.shifts;
    final expenses = await getExpenses(); // Your method to get expenses

    await _goalService.checkGoalProgressReminder(
      goals: goals,
      shifts: shifts,
      expenses: expenses,
    );

    // Optionally trigger a test notification immediately
    await _goalService.sendTestReminder();
    */
  }

  /// Example: Test the reminder notification
  Future<void> testReminderNotification() async {
    await _goalService.initialize();
    // Note: sendTestReminder was removed - use checkGoalProgressReminder instead
    // await _goalService.sendTestReminder();
    debugPrint('Reminder service initialized');
  }
}

/// Example usage in main app
class AppUsageExample {
  /// How to use this in your main app initialization
  Future<void> initializeApp() async {
    final goalService = GoalNotificationService();

    // Initialize when app starts (sets up periodic reminders)
    await goalService.initialize();

    // The service will send progress reminders periodically (every 2 days at ~9 AM)
    debugPrint('App initialized with goal progress reminders');
  }

  /// How to manually trigger saving progress and show a test reminder
  Future<void> onReminderButtonPressed({
    required List<EarningGoal> goals,
    required List<Shift> shifts,
    required List<Expense> expenses,
  }) async {
    final goalService = GoalNotificationService();

    await goalService.checkGoalProgressReminder(
      goals: goals,
      shifts: shifts,
      expenses: expenses,
    );

    // Note: sendTestReminder was removed
    // await goalService.sendTestReminder();
  }

  /// How to stop reminders (e.g., when user disables them in settings)
  void stopReminders() {
    final goalService = GoalNotificationService();
    goalService.dispose();
  }
}
