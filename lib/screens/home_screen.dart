import 'package:flutter/material.dart';

import '../core/utils/localized_app_text.dart';
import '../models/shift.dart';
import '../models/expense.dart';
import '../models/earning_goal.dart';
import '../services/firestore_service.dart';
import '../widgets/set_earning_goal_dialog.dart';
import '../widgets/premium_expiration_banner.dart';
import '../l10n/app_localizations.dart';

class HomeScreen extends StatefulWidget {
  /// Optional data source for previews and isolated UI tests.
  final Stream<List<EarningGoal>> Function()? goalsStream;
  final Widget? premiumBanner;
  final bool isShiftActive;
  final Duration elapsedTime;
  final double earnedAmount;
  final double hourlyRate;
  final VoidCallback onStartShift;
  final VoidCallback onStopShift;
  final List<Shift> shifts;
  final List<Expense> expenses;
  final List<Shift> allShifts;
  final List<Expense> allExpenses;
  final VoidCallback? onManualShiftAdd;
  final String selectedPeriod;
  final Function(String) onPeriodChanged;

  const HomeScreen({
    super.key,
    this.goalsStream,
    this.premiumBanner,
    required this.isShiftActive,
    required this.elapsedTime,
    required this.earnedAmount,
    required this.hourlyRate,
    required this.onStartShift,
    required this.onStopShift,
    required this.shifts,
    required this.expenses,
    required this.allShifts,
    required this.allExpenses,
    this.onManualShiftAdd,
    required this.selectedPeriod,
    required this.onPeriodChanged,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late AnimationController _scaleController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    // Scale animasyon kontrolcüsü
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.elasticOut),
    );

    // Animasyonları başlat
    _scaleController.forward();
  }

  @override
  void dispose() {
    _scaleController.dispose();
    super.dispose();
  }

  double get totalEarnings {
    return widget.shifts.fold(
      0,
      (total, shift) => total + shift.estimatedEarnings,
    );
  }

  double get totalSalary {
    return widget.shifts.fold(
      0,
      (total, shift) => total + (shift.workingHours * shift.hourlyRate),
    );
  }

  double get totalTips {
    return widget.shifts.fold(0, (total, shift) => total + shift.tips);
  }

  double get totalExpenses {
    return widget.expenses.fold(0, (total, expense) => total + expense.amount);
  }

  double get netEarnings {
    return totalEarnings - totalExpenses;
  }

  double get totalHours {
    return widget.shifts.fold(0, (total, shift) => total + shift.workingHours);
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    return "${twoDigits(duration.inHours)}:$twoDigitMinutes:$twoDigitSeconds";
  }

  Widget _buildAddGoalPrompt() {
    return GestureDetector(
      onTap: () {
        final scaffoldMessenger = ScaffoldMessenger.of(context);
        showDialog(
          context: context,
          builder: (dialogContext) => SetEarningGoalDialog(
            onSave: (earningGoal) async {
              try {
                await FirestoreService().addEarningGoal(earningGoal);
                if (!mounted || !scaffoldMessenger.mounted) return;
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      LocalizedAppText.earningGoalSetSuccessfully(context),
                    ),
                  ),
                );
              } catch (e) {
                if (!mounted || !scaffoldMessenger.mounted) return;
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      LocalizedAppText.errorSettingEarningGoal(context, e),
                    ),
                  ),
                );
              }
            },
          ),
        );
      },
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppLocalizations.of(context)!.earningGoal,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Icon(
                Icons.edit,
                color: Color.fromRGBO(255, 255, 255, 0.8),
                size: 20,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: Color.fromRGBO(255, 255, 255, 0.2),
              borderRadius: BorderRadius.circular(30),
            ),
            child: const Icon(Icons.add, color: Colors.white, size: 30),
          ),
          const SizedBox(height: 12),
          Text(
            AppLocalizations.of(context)!.setYourEarningGoal,
            style: const TextStyle(
              fontSize: 16,
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            AppLocalizations.of(context)!.trackYourProgress,
            style: TextStyle(
              fontSize: 14,
              color: Color.fromRGBO(255, 255, 255, 0.8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGoalProgress(EarningGoal goal) {
    // Always use ALL TIME net earnings for goal progress (not affected by period filter)
    final allTimeTotalEarnings = widget.allShifts.fold(
      0.0,
      (total, shift) => total + shift.estimatedEarnings,
    );
    final allTimeTotalExpenses = widget.allExpenses.fold(
      0.0,
      (total, expense) => total + expense.amount,
    );
    final allTimeNetEarnings = allTimeTotalEarnings - allTimeTotalExpenses;

    final progress = goal.targetAmount > 0
        ? (allTimeNetEarnings / goal.targetAmount).clamp(0.0, 1.0)
        : 0.0;
    final remaining = (goal.targetAmount - allTimeNetEarnings).clamp(
      0.0,
      double.infinity,
    );
    final percentage = (progress * 100).toStringAsFixed(1);

    // Calculate remaining days
    final now = DateTime.now();
    final daysRemaining = goal.targetDate.difference(now).inDays;
    final isOverdue = daysRemaining < 0;

    return GestureDetector(
      onTap: () {
        final scaffoldMessenger = ScaffoldMessenger.of(context);
        showDialog(
          context: context,
          builder: (dialogContext) => SetEarningGoalDialog(
            existingGoal: goal,
            onSave: (earningGoal) async {
              try {
                if (goal.id == earningGoal.id) {
                  // Update existing goal
                  await FirestoreService().updateEarningGoal(earningGoal);
                  if (!mounted || !scaffoldMessenger.mounted) return;
                  scaffoldMessenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        LocalizedAppText.earningGoalUpdatedSuccessfully(
                          context,
                        ),
                      ),
                    ),
                  );
                } else {
                  // Add new goal (this shouldn't happen in edit mode)
                  await FirestoreService().addEarningGoal(earningGoal);
                  if (!mounted || !scaffoldMessenger.mounted) return;
                  scaffoldMessenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        LocalizedAppText.earningGoalUpdatedSuccessfully(
                          context,
                        ),
                      ),
                    ),
                  );
                }
              } catch (e) {
                if (!mounted || !scaffoldMessenger.mounted) return;
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      LocalizedAppText.errorUpdatingEarningGoal(context, e),
                    ),
                  ),
                );
              }
            },
            onDelete: () async {
              try {
                await FirestoreService().deleteEarningGoal(goal.id);
                if (!mounted || !scaffoldMessenger.mounted) return;
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      LocalizedAppText.earningGoalDeletedSuccessfully(context),
                    ),
                  ),
                );
              } catch (e) {
                if (!mounted || !scaffoldMessenger.mounted) return;
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      LocalizedAppText.errorDeletingEarningGoal(context, e),
                    ),
                  ),
                );
              }
            },
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppLocalizations.of(context)!.earningGoal,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Icon(
                Icons.edit,
                color: Color.fromRGBO(255, 255, 255, 0.8),
                size: 20,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context)!.current,
                    style: const TextStyle(fontSize: 14, color: Colors.white70),
                  ),
                  Text(
                    '\$${allTimeNetEarnings.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    AppLocalizations.of(context)!.target,
                    style: const TextStyle(fontSize: 14, color: Colors.white70),
                  ),
                  Text(
                    '\$${goal.targetAmount.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Progress Bar
          Container(
            width: double.infinity,
            height: 8,
            decoration: BoxDecoration(
              color: Color.fromRGBO(255, 255, 255, 0.3),
              borderRadius: BorderRadius.circular(4),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: progress,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$percentage%',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    AppLocalizations.of(context)!.remaining,
                    style: const TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                  Text(
                    '\$${remaining.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Target Date and Remaining Days Info
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            decoration: BoxDecoration(
              color: Color.fromRGBO(255, 255, 255, 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(context)!.targetDate,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                      ),
                    ),
                    Text(
                      '${goal.targetDate.day}/${goal.targetDate.month}/${goal.targetDate.year}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      isOverdue
                          ? AppLocalizations.of(context)!.overdue
                          : AppLocalizations.of(context)!.daysLeft,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                      ),
                    ),
                    Text(
                      isOverdue
                          ? '${-daysRemaining} days'
                          : '$daysRemaining days',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: isOverdue ? Colors.red.shade200 : Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (remaining <= 0)
            Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              decoration: BoxDecoration(
                color: Color.fromRGBO(255, 255, 255, 0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.celebration, color: Colors.white, size: 16),
                  const SizedBox(width: 4),
                  Text(
                    AppLocalizations.of(context)!.goalAchieved,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Premium expiration warning banner (shows only when expiring soon)
            widget.premiumBanner ?? const PremiumExpirationBanner(),
            // Total Earnings Card with Scale Animation
            ScaleTransition(
              scale: _scaleAnimation,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF1976D2), Color(0xFF42A5F5)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(context)!.netEarnings,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '\$ ${netEarnings.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Income and Expenses summary
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Color.fromRGBO(255, 255, 255, 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${AppLocalizations.of(context)!.income}: \$${totalEarnings.toStringAsFixed(2)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            '${AppLocalizations.of(context)!.expenses}: -\$${totalExpenses.toStringAsFixed(2)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppLocalizations.of(context)!.salary,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                '\$ ${totalSalary.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Text(
                                AppLocalizations.of(context)!.tips,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                '\$ ${totalTips.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                AppLocalizations.of(context)!.expenses,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                '-\$ ${totalExpenses.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => widget.onPeriodChanged('Daily'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: widget.selectedPeriod == 'Daily'
                                    ? Colors.white
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Center(
                                child: Text(
                                  AppLocalizations.of(context)!.daily,
                                  style: TextStyle(
                                    color: widget.selectedPeriod == 'Daily'
                                        ? Colors.blue
                                        : Colors.white70,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => widget.onPeriodChanged('Weekly'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: widget.selectedPeriod == 'Weekly'
                                    ? Colors.white
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Center(
                                child: Text(
                                  AppLocalizations.of(context)!.weekly,
                                  style: TextStyle(
                                    color: widget.selectedPeriod == 'Weekly'
                                        ? Colors.blue
                                        : Colors.white70,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => widget.onPeriodChanged('Monthly'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: widget.selectedPeriod == 'Monthly'
                                    ? Colors.white
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Center(
                                child: Text(
                                  AppLocalizations.of(context)!.monthly,
                                  style: TextStyle(
                                    color: widget.selectedPeriod == 'Monthly'
                                        ? Colors.blue
                                        : Colors.white70,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => widget.onPeriodChanged('All Time'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: widget.selectedPeriod == 'All Time'
                                    ? Colors.white
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Center(
                                child: Text(
                                  AppLocalizations.of(context)!.allTime,
                                  style: TextStyle(
                                    color: widget.selectedPeriod == 'All Time'
                                        ? Colors.blue
                                        : Colors.white70,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Shifts Section
            Text(
              AppLocalizations.of(context)!.shifts,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 12),

            // Timer Display (if shift is active)
            if (widget.isShiftActive)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E8),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green.shade300),
                ),
                child: Column(
                  children: [
                    Text(
                      AppLocalizations.of(context)!.shiftActive,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.green,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _formatDuration(widget.elapsedTime),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.green.shade200),
                      ),
                      child: Column(
                        children: [
                          Text(
                            AppLocalizations.of(context)!.liveEarnings,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.green.shade700,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '\$${widget.earnedAmount.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                          if (widget.hourlyRate > 0)
                            Text(
                              '\$${widget.hourlyRate.toStringAsFixed(2)}/hr',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.green.shade600,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            // Hourly Wage Display
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                AppLocalizations.of(context)!.hourlyWage,
                style: const TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ),

            // Start/Stop Shift Button
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              child: ElevatedButton(
                onPressed: widget.isShiftActive
                    ? widget.onStopShift
                    : widget.onStartShift,
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.isShiftActive
                      ? Colors.red
                      : const Color(0xFF1976D2),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      widget.isShiftActive ? Icons.stop : Icons.play_arrow,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      widget.isShiftActive
                          ? AppLocalizations.of(context)!.stopShift
                          : AppLocalizations.of(context)!.startToShift,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Manual Shift Adding Button
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 24),
              child: OutlinedButton(
                onPressed: widget.onManualShiftAdd,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  side: const BorderSide(color: Color(0xFF1976D2)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.add, color: Color(0xFF1976D2)),
                    const SizedBox(width: 8),
                    Text(
                      AppLocalizations.of(context)!.manualShiftAdding,
                      style: const TextStyle(
                        color: Color(0xFF1976D2),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Earning Goal Section
            StreamBuilder<List<EarningGoal>>(
              stream:
                  widget.goalsStream?.call() ??
                  FirestoreService().earningGoalsStream,
              builder: (context, goalsSnapshot) {
                final goals = goalsSnapshot.data ?? [];
                final hasGoal = goals.isNotEmpty;

                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: hasGoal
                          ? [const Color(0xFF1B5E20), const Color(0xFF2E7D32)]
                          : [Colors.grey.shade300, Colors.grey.shade400],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: hasGoal
                            ? Color.fromRGBO(76, 175, 80, 0.3)
                            : Color.fromRGBO(158, 158, 158, 0.3),
                        spreadRadius: 1,
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: hasGoal
                      ? _buildGoalProgress(goals.first)
                      : _buildAddGoalPrompt(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
