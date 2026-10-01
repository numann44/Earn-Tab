import 'package:flutter/material.dart';

import '../core/utils/localized_app_text.dart';
import '../models/shift.dart';
import '../services/firestore_service.dart';
import '../services/planned_shift_notification_service.dart';
import '../widgets/dialogs/add_planned_shift_dialog.dart';
import '../widgets/dialogs/add_shift_dialog.dart';
import '../widgets/dialogs/edit_shift_dialog.dart';
import '../l10n/app_localizations.dart';

class ShiftSchedulePage extends StatefulWidget {
  final List<Shift> shifts;
  final PlannedShiftNotificationService? plannedShiftNotificationService;

  const ShiftSchedulePage({
    super.key,
    required this.shifts,
    this.plannedShiftNotificationService,
  });

  @override
  State<ShiftSchedulePage> createState() => _ShiftSchedulePageState();
}

class _ShiftSchedulePageState extends State<ShiftSchedulePage> {
  DateTime _selectedWeek = DateTime.now();

  // Get week days
  List<DateTime> get _weekDays {
    final now = _selectedWeek;
    final monday = now.subtract(Duration(days: now.weekday - 1));
    return List.generate(7, (index) => monday.add(Duration(days: index)));
  }

  // Get shifts for a specific day
  List<Shift> _getShiftsForDay(DateTime day) {
    return widget.shifts
        .where(
          (shift) =>
              shift.date.year == day.year &&
              shift.date.month == day.month &&
              shift.date.day == day.day,
        )
        .toList();
  }

  // Get total hours for a day
  double _getTotalHoursForDay(DateTime day) {
    final shifts = _getShiftsForDay(day);
    return shifts.fold(0.0, (total, shift) => total + shift.workingHours);
  }

  // Get total earnings for a day
  double _getTotalEarningsForDay(DateTime day) {
    final shifts = _getShiftsForDay(day);
    return shifts.fold(0.0, (total, shift) => total + shift.totalEarnings);
  }

  // Get day name
  String _getDayName(DateTime date) {
    final l10n = AppLocalizations.of(context)!;
    final days = [
      l10n.monday,
      l10n.tuesday,
      l10n.wednesday,
      l10n.thursday,
      l10n.friday,
      l10n.saturday,
      l10n.sunday,
    ];
    return days[date.weekday - 1];
  }

  // Get month name
  String _getMonthName(int month) {
    final l10n = AppLocalizations.of(context)!;
    final months = [
      l10n.january,
      l10n.february,
      l10n.march,
      l10n.april,
      l10n.may,
      l10n.june,
      l10n.july,
      l10n.august,
      l10n.september,
      l10n.october,
      l10n.november,
      l10n.december,
    ];
    return months[month - 1];
  }

  void _showShiftDetails(DateTime day) {
    final l10n = AppLocalizations.of(context)!;
    final shifts = _getShiftsForDay(day);
    if (shifts.isEmpty) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_getDayName(day)}, ${_getMonthName(day.month)} ${day.day}',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...shifts.map(
              (shift) => GestureDetector(
                onTap: () {
                  Navigator.pop(context);
                  _showEditShiftDialog(shift);
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[200]!),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: shift.isPlannedShift
                              ? Colors.orange[100]
                              : Colors.blue[100],
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.work,
                          color: shift.isPlannedShift
                              ? Colors.orange
                              : Colors.blue,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              shift.isPlannedShift
                                  ? shift.timeRangeDisplay
                                  : '${shift.workingHours.toStringAsFixed(2)} ${l10n.hours}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              shift.isPlannedShift
                                  ? l10n.plannedShift
                                  : '\$${shift.hourlyRate}/${l10n.perHour}',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '\$${shift.totalEarnings.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.green[700],
                            ),
                          ),
                          if (shift.tips > 0)
                            Text(
                              '+\$${shift.tips} ${l10n.tips.toLowerCase()}',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.chevron_right,
                        color: Colors.grey[400],
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditShiftDialog(Shift shift) {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      builder: (dialogContext) => EditShiftDialog(
        shift: shift,
        onSave: (updatedShift) async {
          try {
            await FirestoreService().updateShift(updatedShift);
            if (mounted) {
              if (!mounted || !scaffoldMessenger.mounted) return;
              scaffoldMessenger.showSnackBar(
                SnackBar(
                  content: Text(
                    LocalizedAppText.shiftUpdatedSuccessfully(context),
                  ),
                ),
              );
            }
          } catch (e) {
            if (mounted) {
              if (!mounted || !scaffoldMessenger.mounted) return;
              scaffoldMessenger.showSnackBar(
                SnackBar(
                  content: Text(
                    LocalizedAppText.errorUpdatingShift(context, e),
                  ),
                ),
              );
            }
          }
        },
        onDelete: () async {
          try {
            await FirestoreService().deleteShift(shift.id);
            if (mounted) {
              if (!mounted || !scaffoldMessenger.mounted) return;
              scaffoldMessenger.showSnackBar(
                SnackBar(
                  content: Text(
                    LocalizedAppText.shiftDeletedSuccessfully(context),
                  ),
                ),
              );
            }
          } catch (e) {
            if (mounted) {
              if (!mounted || !scaffoldMessenger.mounted) return;
              scaffoldMessenger.showSnackBar(
                SnackBar(
                  content: Text(
                    LocalizedAppText.errorDeletingShift(context, e),
                  ),
                ),
              );
            }
          }
        },
      ),
    );
  }

  void _showAddPlannedShiftDialog() {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      builder: (dialogContext) => AddPlannedShiftDialog(
        onSave: (date, startTime, endTime, jobId, jobTitle) async {
          try {
            final shift = await FirestoreService().addPlannedShift(
              date,
              startTime,
              endTime,
              jobId: jobId,
              jobTitle: jobTitle,
            );

            // Schedule notification for the planned shift
            if (widget.plannedShiftNotificationService != null) {
              await widget.plannedShiftNotificationService!
                  .schedulePlannedShiftReminder(shift);
              debugPrint(
                'Planned shift notification scheduled for: $startTime on $date',
              );
            }

            if (mounted) {
              if (!mounted || !scaffoldMessenger.mounted) return;
              scaffoldMessenger.showSnackBar(
                SnackBar(
                  content: Text(LocalizedAppText.plannedShiftAdded(context)),
                ),
              );
            }
          } catch (e) {
            debugPrint('Error adding planned shift: $e');
            if (mounted) {
              if (!mounted || !scaffoldMessenger.mounted) return;
              scaffoldMessenger.showSnackBar(
                SnackBar(
                  content: Text(
                    LocalizedAppText.errorAddingPlannedShift(context, e),
                  ),
                ),
              );
            }
          }
        },
      ),
    );
  }

  // Helper function to check if two dates are in the same week
  bool _isSameWeek(DateTime date1, DateTime date2) {
    final startOfWeek1 = date1.subtract(Duration(days: date1.weekday - 1));
    final startOfWeek2 = date2.subtract(Duration(days: date2.weekday - 1));
    return startOfWeek1.year == startOfWeek2.year &&
        startOfWeek1.month == startOfWeek2.month &&
        startOfWeek1.day == startOfWeek2.day;
  }

  @override
  Widget build(BuildContext buildContext) {
    return Container(
      color: Colors.white,
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Color.fromRGBO(158, 158, 158, 0.1),
                  spreadRadius: 1,
                  blurRadius: 5,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        AppLocalizations.of(context)!.shiftCalendar,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.calendar_today),
                          onPressed: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: _selectedWeek,
                              firstDate: DateTime.now().subtract(
                                const Duration(days: 365),
                              ),
                              lastDate: DateTime.now().add(
                                const Duration(days: 365),
                              ),
                            );
                            if (date != null) {
                              setState(() {
                                _selectedWeek = date;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 4),
                        ElevatedButton(
                          onPressed: _showAddPlannedShiftDialog,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                          ),
                          child: Text(
                            AppLocalizations.of(context)!.addPlannedShift,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Week Navigation Buttons
                Builder(
                  builder: (context) {
                    final now = DateTime.now();
                    final currentWeek = now.subtract(
                      Duration(days: now.weekday - 1),
                    );
                    final selectedWeekStart = _selectedWeek.subtract(
                      Duration(days: _selectedWeek.weekday - 1),
                    );

                    final isCurrentWeek = _isSameWeek(
                      selectedWeekStart,
                      currentWeek,
                    );
                    final isLastWeek = _isSameWeek(
                      selectedWeekStart,
                      currentWeek.subtract(const Duration(days: 7)),
                    );
                    final isNextWeek = _isSameWeek(
                      selectedWeekStart,
                      currentWeek.add(const Duration(days: 7)),
                    );

                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              setState(() {
                                _selectedWeek = currentWeek.subtract(
                                  const Duration(days: 7),
                                );
                              });
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isLastWeek
                                  ? Colors.blue
                                  : Colors.grey[200],
                              foregroundColor: isLastWeek
                                  ? Colors.white
                                  : Colors.black87,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            child: Text(
                              AppLocalizations.of(context)!.lastWeek,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              setState(() {
                                _selectedWeek = now;
                              });
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isCurrentWeek
                                  ? Colors.blue
                                  : Colors.grey[200],
                              foregroundColor: isCurrentWeek
                                  ? Colors.white
                                  : Colors.black87,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            child: Text(
                              AppLocalizations.of(context)!.thisWeek,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              setState(() {
                                _selectedWeek = currentWeek.add(
                                  const Duration(days: 7),
                                );
                              });
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isNextWeek
                                  ? Colors.blue
                                  : Colors.grey[200],
                              foregroundColor: isNextWeek
                                  ? Colors.white
                                  : Colors.black87,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            child: Text(
                              AppLocalizations.of(context)!.nextWeek,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),

          // Week Days List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: _weekDays.length,
              itemBuilder: (context, index) {
                final day = _weekDays[index];
                final shifts = _getShiftsForDay(day);
                final totalHours = _getTotalHoursForDay(day);
                final totalEarnings = _getTotalEarningsForDay(day);
                final isToday =
                    day.day == DateTime.now().day &&
                    day.month == DateTime.now().month &&
                    day.year == DateTime.now().year;

                return GestureDetector(
                  onTap: shifts.isNotEmpty
                      ? () => _showShiftDetails(day)
                      : null,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isToday ? Colors.blue[50] : Colors.grey[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isToday ? Colors.blue[200]! : Colors.grey[200]!,
                        width: isToday ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        // Day Info
                        Expanded(
                          flex: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _getDayName(day),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: isToday ? Colors.blue : Colors.black,
                                ),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                              Text(
                                '${_getMonthName(day.month)} ${day.day}, ${day.year}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Hours and Status
                        Expanded(
                          flex: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              if (shifts.isNotEmpty) ...[
                                Text(
                                  shifts.first.isPlannedShift &&
                                          shifts.length == 1
                                      ? shifts.first.timeRangeDisplay
                                      : '${totalHours.toStringAsFixed(2)} ${AppLocalizations.of(context)!.hours}',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  shifts.length == 1
                                      ? '1 ${AppLocalizations.of(context)!.shift}'
                                      : AppLocalizations.of(
                                          context,
                                        )!.shiftsCount(shifts.length),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ] else ...[
                                Text(
                                  AppLocalizations.of(context)!.off,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey[400],
                                  ),
                                ),
                                Text(
                                  AppLocalizations.of(context)!.noShifts,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[400],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),

                        // Earnings
                        Expanded(
                          flex: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              if (shifts.isNotEmpty) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: shifts.any((s) => s.isActive)
                                        ? Colors.green[100]
                                        : shifts.any((s) => s.isPlanned)
                                        ? Colors.orange[100]
                                        : Colors.grey[200],
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    shifts.any((s) => s.isActive)
                                        ? AppLocalizations.of(context)!.active
                                        : shifts.any((s) => s.isPlanned)
                                        ? AppLocalizations.of(context)!.planned
                                        : AppLocalizations.of(
                                            context,
                                          )!.confirmed,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: shifts.any((s) => s.isActive)
                                          ? Colors.green[700]
                                          : shifts.any((s) => s.isPlanned)
                                          ? Colors.orange[700]
                                          : Colors.grey[700],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '\$${totalEarnings.toStringAsFixed(2)}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.green[700],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Bottom Stats
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Color.fromRGBO(158, 158, 158, 0.1),
                  spreadRadius: 1,
                  blurRadius: 5,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        AppLocalizations.of(context)!.thisWeek,
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_weekDays.map((d) => _getTotalHoursForDay(d)).fold(0.0, (a, b) => a + b).toStringAsFixed(1)} ${AppLocalizations.of(context)!.hours}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                // Add Shift Button
                GestureDetector(
                  onTap: () {
                    final scaffoldMessenger = ScaffoldMessenger.of(context);
                    showDialog(
                      context: context,
                      builder: (dialogContext) => AddShiftDialog(
                        onSave: (shift) async {
                          try {
                            await FirestoreService().addShift(shift);
                            if (!mounted || !scaffoldMessenger.mounted) return;
                            scaffoldMessenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  LocalizedAppText.shiftSavedSuccessfully(
                                    context,
                                  ),
                                ),
                              ),
                            );
                          } catch (e) {
                            if (!mounted || !scaffoldMessenger.mounted) return;
                            scaffoldMessenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  LocalizedAppText.errorAddingShift(context, e),
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    );
                  },
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.blue,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Color.fromRGBO(33, 150, 243, 0.3),
                          spreadRadius: 2,
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.add, color: Colors.white, size: 24),
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        AppLocalizations.of(context)!.dailyAvg,
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${(_weekDays.map((d) => _getTotalHoursForDay(d)).fold(0.0, (a, b) => a + b) / 7).toStringAsFixed(1)} ${AppLocalizations.of(context)!.hours}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
