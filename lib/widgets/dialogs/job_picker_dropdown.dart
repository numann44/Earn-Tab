import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../models/user.dart';

/// Dropdown that lets the user pick one of their saved jobs (from
/// [UserProfile.jobs]) to auto-fill a shift's hourly rate. Renders nothing
/// if there are no saved jobs, so users with no jobs see no UI change.
class JobPickerDropdown extends StatelessWidget {
  final List<Job> jobs;
  final String? selectedJobId;
  final ValueChanged<Job?> onChanged;

  const JobPickerDropdown({
    super.key,
    required this.jobs,
    required this.selectedJobId,
    required this.onChanged,
  });

  static String _jobLabel(Job job) {
    final rateLabel = job.hourlyRate != null
        ? '\$${job.hourlyRate!.toStringAsFixed(2)}/hr'
        : 'custom rate';
    if (job.companyName.trim().isEmpty) {
      return '${job.position} — $rateLabel';
    }
    return '${job.position} · ${job.companyName} — $rateLabel';
  }

  @override
  Widget build(BuildContext context) {
    if (jobs.isEmpty) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context)!;
    final effectiveValue = jobs.any((job) => job.id == selectedJobId)
        ? selectedJobId
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.selectJobOptional,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButtonFormField<String?>(
              initialValue: effectiveValue,
              isExpanded: true,
              icon: const Icon(Icons.keyboard_arrow_down_rounded),
              decoration: const InputDecoration(
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
              items: [
                DropdownMenuItem<String?>(
                  value: null,
                  child: Text(l10n.customRate),
                ),
                ...jobs.map(
                  (job) => DropdownMenuItem<String?>(
                    value: job.id,
                    child: Text(
                      _jobLabel(job),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
              onChanged: (jobId) {
                if (jobId == null) {
                  onChanged(null);
                  return;
                }
                final job = jobs.firstWhere((j) => j.id == jobId);
                onChanged(job);
              },
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}
