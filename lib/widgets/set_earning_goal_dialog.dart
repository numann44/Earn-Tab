import 'package:flutter/material.dart';
import '../models/earning_goal.dart';
import '../l10n/app_localizations.dart';

class SetEarningGoalDialog extends StatefulWidget {
  final void Function(EarningGoal) onSave;
  final void Function()? onDelete;
  final EarningGoal? existingGoal;

  const SetEarningGoalDialog({
    super.key,
    required this.onSave,
    this.onDelete,
    this.existingGoal,
  });

  @override
  State<SetEarningGoalDialog> createState() => _SetEarningGoalDialogState();
}

class _SetEarningGoalDialogState extends State<SetEarningGoalDialog> {
  final _targetAmountController = TextEditingController();
  DateTime? _targetDate;
  bool _isSubmitting = false;

  bool get isFormValid {
    final targetAmount = double.tryParse(_targetAmountController.text) ?? 0;
    return targetAmount > 0 && _targetDate != null;
  }

  @override
  void initState() {
    super.initState();
    // If editing existing goal, populate fields
    if (widget.existingGoal != null) {
      _targetAmountController.text = widget.existingGoal!.targetAmount
          .toStringAsFixed(0);
      _targetDate = widget.existingGoal!.targetDate;
    }
  }

  @override
  void dispose() {
    _targetAmountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
              colors: [Color(0xFF1B5E20), Color(0xFF2E7D32)],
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
                      widget.existingGoal != null
                          ? AppLocalizations.of(context)!.editEarningGoal
                          : AppLocalizations.of(context)!.setEarningGoal,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Target Amount
                Text(
                  AppLocalizations.of(context)!.targetAmount,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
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
                    controller: _targetAmountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (value) => setState(() {}),
                    decoration: InputDecoration(
                      hintText:
                          '${AppLocalizations.of(context)!.dollarPlaceholder}5000',
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Target Date
                Text(
                  AppLocalizations.of(context)!.targetDateRequired,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () async {
                    FocusManager.instance.primaryFocus?.unfocus();

                    final date = await showDatePicker(
                      context: context,
                      initialDate:
                          _targetDate ??
                          DateTime.now().add(const Duration(days: 30)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(
                        const Duration(days: 365 * 3),
                      ),
                    );
                    if (date != null) {
                      setState(() {
                        _targetDate = date;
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
                          _targetDate != null
                              ? '${_targetDate!.day}/${_targetDate!.month}/${_targetDate!.year}'
                              : AppLocalizations.of(context)!.selectTargetDate,
                          style: TextStyle(
                            fontSize: 16,
                            color: _targetDate != null
                                ? Colors.black
                                : Colors.grey[600],
                          ),
                        ),
                        const Spacer(),
                        if (_targetDate != null)
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                _targetDate = null;
                              });
                            },
                            child: const Icon(
                              Icons.clear,
                              size: 20,
                              color: Colors.grey,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Info Box
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Color.fromRGBO(76, 175, 80, 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Color.fromRGBO(76, 175, 80, 0.3)),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.flag, color: Colors.green, size: 20),
                      const SizedBox(height: 4),
                      Text(
                        AppLocalizations.of(context)!.earningGoal,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Colors.green,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppLocalizations.of(context)!.earningGoalDescription,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.green.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Action Buttons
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

                              final targetAmount = double.parse(
                                _targetAmountController.text,
                              );
                              final earningGoal = EarningGoal(
                                id:
                                    widget.existingGoal?.id ??
                                    DateTime.now().millisecondsSinceEpoch
                                        .toString(),
                                targetAmount: targetAmount,
                                createdDate:
                                    widget.existingGoal?.createdDate ??
                                    DateTime.now(),
                                targetDate: _targetDate!,
                              );

                              Navigator.of(context).pop();
                              widget.onSave(earningGoal);
                            } catch (e) {
                              debugPrint('Error creating earning goal: $e');
                              if (mounted) {
                                setState(() {
                                  _isSubmitting = false;
                                });
                              }
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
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
                            widget.existingGoal != null
                                ? AppLocalizations.of(context)!.updateGoal
                                : AppLocalizations.of(context)!.setGoal,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
                // Delete Button (only show if editing existing goal)
                if (widget.existingGoal != null && widget.onDelete != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () async {
                          final shouldDelete = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: Text(
                                AppLocalizations.of(context)!.deleteGoal,
                              ),
                              content: Text(
                                AppLocalizations.of(context)!.deleteGoalConfirm,
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.of(context).pop(false),
                                  child: Text(
                                    AppLocalizations.of(context)!.cancel,
                                  ),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      Navigator.of(context).pop(true),
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.red,
                                  ),
                                  child: Text(
                                    AppLocalizations.of(context)!.delete,
                                  ),
                                ),
                              ],
                            ),
                          );

                          if (shouldDelete == true) {
                            if (!context.mounted) return;
                            Navigator.of(context).pop();
                            widget.onDelete!();
                          }
                        },
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.red),
                          foregroundColor: Colors.red,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.delete, size: 18),
                            const SizedBox(width: 8),
                            Text(
                              AppLocalizations.of(context)!.deleteGoal,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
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
}
