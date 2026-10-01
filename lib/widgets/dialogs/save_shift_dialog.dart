import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/shift.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import 'job_picker_dropdown.dart';

class SaveShiftDialog extends StatefulWidget {
  final double workingHours;
  final double? initialHourlyRate;
  final String? initialJobId;
  final String? initialJobTitle;
  final void Function(Shift) onSave;

  const SaveShiftDialog({
    super.key,
    required this.workingHours,
    this.initialHourlyRate,
    this.initialJobId,
    this.initialJobTitle,
    required this.onSave,
  });

  @override
  State<SaveShiftDialog> createState() => _SaveShiftDialogState();
}

class _SaveShiftDialogState extends State<SaveShiftDialog> {
  final _tipsController = TextEditingController();
  final _hourlyRateController = TextEditingController();
  String? _selectedJobId;

  @override
  void initState() {
    super.initState();
    // Pre-fill hourly rate if provided
    if (widget.initialHourlyRate != null) {
      _hourlyRateController.text = widget.initialHourlyRate!.toStringAsFixed(2);
    }
    _selectedJobId = widget.initialJobId;
  }

  @override
  void dispose() {
    _tipsController.dispose();
    _hourlyRateController.dispose();
    super.dispose();
  }

  double get estimatedEarnings {
    final tips = double.tryParse(_tipsController.text) ?? 0;
    final hourlyRate = double.tryParse(_hourlyRateController.text) ?? 0;
    return widget.workingHours * hourlyRate + tips;
  }

  @override
  Widget build(BuildContext context) {
    final jobs = context.watch<AuthProvider>().userProfile?.jobs ?? [];

    return GestureDetector(
      onTap: () {
        // Close keyboard when tapping outside text fields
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Save Shift',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Working Hours',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '${widget.workingHours.toStringAsFixed(2)} hours',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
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
              const Text(
                'Hourly Rate (\$/hour)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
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
                  onChanged: (value) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: '\$/hour',
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Tips (Optional)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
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
                  onChanged: (value) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: '\$',
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFE1F5FE),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Estimated Earnings',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '\$${estimatedEarnings.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        final tips = double.tryParse(_tipsController.text) ?? 0;
                        final hourlyRate =
                            double.tryParse(_hourlyRateController.text) ?? 0;

                        if (hourlyRate > 0) {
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
                            id: DateTime.now().millisecondsSinceEpoch
                                .toString(),
                            workingHours: widget.workingHours,
                            tips: tips,
                            hourlyRate: hourlyRate,
                            date: DateTime.now(),
                            jobId: selectedJob?.id,
                            jobTitle:
                                selectedJob?.position ?? widget.initialJobTitle,
                          );
                          widget.onSave(shift);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'Save',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
