import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/user.dart';
import '../../l10n/app_localizations.dart';

/// Dialog widget for adding or editing a job.
/// 
/// Provides fields for job title and hourly rate.
/// Limits users to a maximum of 5 jobs.
class JobDialog extends StatefulWidget {
  final Job? job;
  final String? companyName;

  const JobDialog({
    super.key,
    this.job,
    this.companyName,
  });

  @override
  State<JobDialog> createState() => _JobDialogState();
}

class _JobDialogState extends State<JobDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _hourlyRateController;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.job?.position);
    _hourlyRateController = TextEditingController(
      text: widget.job?.hourlyRate?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _hourlyRateController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    final title = _titleController.text.trim();
    final hourlyRate = double.tryParse(_hourlyRateController.text);
    
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.pleaseEnterJobTitle)),
      );
      return;
    }
    
    final authProvider = context.read<AuthProvider>();
    final userProfile = authProvider.userProfile;
    
    // Check job limit for new jobs
    if (widget.job == null && (userProfile?.jobs.length ?? 0) >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.maxJobsAllowed),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    setState(() => _isSubmitting = true);
    
    try {
      if (widget.job == null) {
        // Add new job
        final newJob = Job(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          companyName: widget.companyName ?? '',
          position: title,
          hourlyRate: hourlyRate,
          order: userProfile?.jobs.length ?? 0,
        );
        await authProvider.addJob(newJob);
      } else {
        // Update existing job
        final updatedJob = widget.job!.copyWith(
          position: title,
          hourlyRate: hourlyRate,
        );
        await authProvider.updateJob(widget.job!.id, updatedJob);
      }
      
      if (context.mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${AppLocalizations.of(context)!.uploadError}: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.job != null;
    
    return AlertDialog(
      title: Text(
        isEditing 
            ? AppLocalizations.of(context)!.editJob 
            : AppLocalizations.of(context)!.addNewJob,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _titleController,
            decoration: InputDecoration(
              labelText: AppLocalizations.of(context)!.jobTitle,
              border: const OutlineInputBorder(),
            ),
            enabled: !_isSubmitting,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _hourlyRateController,
            decoration: InputDecoration(
              labelText: AppLocalizations.of(context)!.hourlyRateCurrency,
              border: const OutlineInputBorder(),
            ),
            keyboardType: TextInputType.number,
            enabled: !_isSubmitting,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.pop(context),
          child: Text(AppLocalizations.of(context)!.cancel),
        ),
        ElevatedButton(
          onPressed: _isSubmitting ? null : _handleSubmit,
          child: _isSubmitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : Text(AppLocalizations.of(context)!.save),
        ),
      ],
    );
  }
}

/// Shows the job dialog for adding or editing a job.
void showJobDialog(BuildContext context, {Job? job, String? companyName}) {
  showDialog(
    context: context,
    builder: (context) => JobDialog(
      job: job,
      companyName: companyName,
    ),
  );
}
