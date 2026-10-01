import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/localized_app_text.dart';
import '../../l10n/app_localizations.dart';
import '../../models/shift.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import 'job_picker_dropdown.dart';

class AddShiftDialog extends StatefulWidget {
  final void Function(Shift) onSave;

  const AddShiftDialog({super.key, required this.onSave});

  @override
  State<AddShiftDialog> createState() => _AddShiftDialogState();
}

class _AddShiftDialogState extends State<AddShiftDialog> {
  final _hoursController = TextEditingController();
  final _tipsController = TextEditingController();
  final _hourlyRateController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  bool _isSubmitting = false;
  String? _selectedJobId;

  double _parseHours(String input) {
    if (input.isEmpty) return 0;

    input = input.replaceAll(',', '.');

    if (input.contains('.')) {
      final parts = input.split('.');
      if (parts.length == 2) {
        final hours = int.tryParse(parts[0]) ?? 0;
        final minutes = int.tryParse(parts[1]) ?? 0;

        if (minutes <= 59) {
          return hours + (minutes / 60.0);
        }
      }
    }

    return double.tryParse(input) ?? 0;
  }

  bool get isFormValid {
    final hours = _parseHours(_hoursController.text);
    final hourlyRate = double.tryParse(_hourlyRateController.text) ?? 0;
    return hours > 0 && hourlyRate > 0;
  }

  double get estimatedEarnings {
    final hours = _parseHours(_hoursController.text);
    final tips = double.tryParse(_tipsController.text) ?? 0;
    final hourlyRate = double.tryParse(_hourlyRateController.text) ?? 0;
    return hours * hourlyRate + tips;
  }

  Color _getStatusColor() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final shiftDate = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );

    if (shiftDate.isAfter(today)) {
      return Colors.orange;
    } else if (shiftDate.isAtSameMomentAs(today)) {
      return Colors.green;
    } else {
      return Colors.grey;
    }
  }

  String _getStatusText(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final shiftDate = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );

    if (shiftDate.isAfter(today)) {
      return l10n.future;
    } else if (shiftDate.isAtSameMomentAs(today)) {
      return l10n.today;
    } else {
      return l10n.past;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final jobs = context.watch<AuthProvider>().userProfile?.jobs ?? [];

    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      behavior: HitTestBehavior.opaque,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFE3F2FD), Color(0xFFBBDEFB)],
            ),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      l10n.addShift,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                JobPickerDropdown(
                  jobs: jobs,
                  selectedJobId: _selectedJobId,
                  onChanged: (job) {
                    setState(() {
                      _selectedJobId = job?.id;
                      if (job?.hourlyRate != null) {
                        _hourlyRateController.text = job!.hourlyRate!
                            .toStringAsFixed(2);
                      }
                    });
                  },
                ),
                Text(
                  l10n.workingHours,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: TextField(
                    controller: _hoursController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.next,
                    onChanged: (value) => setState(() {}),
                    onSubmitted: (_) {
                      FocusScope.of(context).nextFocus();
                    },
                    decoration: InputDecoration(
                      hintText: l10n.hoursPlaceholder,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.hourlyRatePerHour,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: TextField(
                    controller: _hourlyRateController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.next,
                    onChanged: (value) => setState(() {}),
                    onSubmitted: (_) {
                      FocusScope.of(context).nextFocus();
                    },
                    decoration: InputDecoration(
                      hintText: LocalizedAppText.hourlyRateHint(context),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.tipsOptional,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: TextField(
                    controller: _tipsController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.done,
                    onChanged: (value) => setState(() {}),
                    onSubmitted: (_) {
                      FocusManager.instance.primaryFocus?.unfocus();
                    },
                    decoration: InputDecoration(
                      hintText: l10n.dollarPlaceholder,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.shiftDate,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () async {
                    FocusManager.instance.primaryFocus?.unfocus();

                    final date = await showDatePicker(
                      context: context,
                      initialDate: _selectedDate,
                      firstDate: DateTime.now().subtract(
                        const Duration(days: 30),
                      ),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (date != null) {
                      setState(() {
                        _selectedDate = date;
                      });
                    }
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_today,
                          size: 20,
                          color: Colors.grey,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                          style: const TextStyle(fontSize: 16),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _getStatusColor(),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _getStatusText(context),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: const Color(0xFF4CAF50).withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        l10n.estimatedEarnings,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF4CAF50),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '\$${estimatedEarnings.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2E7D32),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: (_isSubmitting || !isFormValid)
                        ? null
                        : () async {
                            setState(() {
                              _isSubmitting = true;
                            });

                            try {
                              FocusManager.instance.primaryFocus?.unfocus();
                              await _addShift(context);
                            } catch (e) {
                              debugPrint('Error adding shift: $e');
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      LocalizedAppText.errorAddingShift(
                                        context,
                                        e,
                                      ),
                                    ),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                                setState(() {
                                  _isSubmitting = false;
                                });
                              }
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey.shade300,
                      disabledForegroundColor: Colors.grey.shade600,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : Text(
                            l10n.addShift,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _addShift(BuildContext context) async {
    final hours = _parseHours(_hoursController.text);
    final tips = double.tryParse(_tipsController.text) ?? 0;
    final hourlyRate = double.tryParse(_hourlyRateController.text) ?? 0;

    if (hours > 0 && hourlyRate > 0) {
      final jobs = context.read<AuthProvider>().userProfile?.jobs ?? [];
      Job? selectedJob;
      if (_selectedJobId != null) {
        for (final job in jobs) {
          if (job.id == _selectedJobId) {
            selectedJob = job;
            break;
          }
        }
      }

      final shift = Shift(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        workingHours: hours,
        tips: tips,
        hourlyRate: hourlyRate,
        date: _selectedDate,
        jobId: selectedJob?.id,
        jobTitle: selectedJob?.position,
      );

      if (mounted) {
        Navigator.of(context).pop();
        widget.onSave(shift);
      }
    }
  }
}
