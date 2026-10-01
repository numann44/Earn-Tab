import 'package:flutter/material.dart';
import '../models/expense_limit.dart';
import '../l10n/app_localizations.dart';
import '../core/utils/expense_helpers.dart';

class SetExpenseLimitDialog extends StatefulWidget {
  final void Function(ExpenseLimit) onSave;
  final ExpenseLimit? existingLimit;

  const SetExpenseLimitDialog({
    super.key,
    required this.onSave,
    this.existingLimit,
  });

  @override
  State<SetExpenseLimitDialog> createState() => _SetExpenseLimitDialogState();
}

class _SetExpenseLimitDialogState extends State<SetExpenseLimitDialog> {
  final _limitAmountController = TextEditingController();
  String _selectedCategoryKey = 'food';
  String _selectedPeriodKey = 'monthly';

  @override
  void initState() {
    super.initState();

    if (widget.existingLimit != null) {
      // Normalize existing category and period to standard keys
      _selectedCategoryKey = ExpenseHelpers.normalizeCategory(
        widget.existingLimit!.category,
      );
      _selectedPeriodKey = ExpensePeriodHelpers.normalizePeriod(
        widget.existingLimit!.period,
      );

      // Ensure valid keys
      if (!ExpenseHelpers.categoryKeys.contains(_selectedCategoryKey)) {
        _selectedCategoryKey = 'food';
      }
      if (!ExpensePeriodHelpers.periodKeys.contains(_selectedPeriodKey)) {
        _selectedPeriodKey = 'monthly';
      }

      _limitAmountController.text = widget.existingLimit!.limitAmount
          .toString();
    }
  }

  @override
  void dispose() {
    _limitAmountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isTr = l10n.localeName.startsWith('tr');

    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      behavior: HitTestBehavior.opaque,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFEEF2FF), Color(0xFFE0E7FF)],
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.account_balance_wallet,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        widget.existingLimit != null
                            ? (isTr ? 'Limiti Düzenle' : 'Edit Limit')
                            : (isTr ? 'Limit Belirle' : 'Set Limit'),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1F2937),
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close, color: Colors.grey[600]),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Category Selection
              Text(
                isTr ? 'Kategori' : 'Category',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF374151),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(10),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedCategoryKey,
                    isExpanded: true,
                    icon: Icon(Icons.arrow_drop_down, color: Colors.grey[600]),
                    items: ExpenseHelpers.categories.map((cat) {
                      return DropdownMenuItem(
                        value: cat.key,
                        child: Row(
                          children: [
                            Icon(cat.icon, color: cat.color, size: 20),
                            const SizedBox(width: 10),
                            Text(
                              cat.getDisplayName(context),
                              style: const TextStyle(fontSize: 15),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _selectedCategoryKey = value;
                        });
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Period Selection
              Text(
                isTr ? 'Periyot' : 'Period',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF374151),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(10),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedPeriodKey,
                    isExpanded: true,
                    icon: Icon(Icons.arrow_drop_down, color: Colors.grey[600]),
                    items: ExpensePeriodHelpers.periods.map((period) {
                      return DropdownMenuItem(
                        value: period.key,
                        child: Row(
                          children: [
                            Icon(
                              period.icon,
                              color: const Color(0xFF6366F1),
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              period.getDisplayName(context),
                              style: const TextStyle(fontSize: 15),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _selectedPeriodKey = value;
                        });
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Limit Amount
              Text(
                isTr ? 'Limit Tutarı' : 'Limit Amount',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF374151),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(10),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _limitAmountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    hintText: isTr ? 'Tutar girin...' : 'Enter amount...',
                    hintStyle: TextStyle(color: Colors.grey[400]),
                    prefixIcon: Icon(
                      Icons.attach_money,
                      color: Colors.grey[500],
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        l10n.cancel,
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        final amountText = _limitAmountController.text
                            .replaceAll(',', '.');
                        final amount = double.tryParse(amountText) ?? 0;

                        if (amount > 0) {
                          final expenseLimit = ExpenseLimit(
                            id:
                                widget.existingLimit?.id ??
                                DateTime.now().millisecondsSinceEpoch
                                    .toString(),
                            category:
                                _selectedCategoryKey, // Store standard key
                            limitAmount: amount,
                            period: _selectedPeriodKey, // Store standard key
                            createdAt:
                                widget.existingLimit?.createdAt ??
                                DateTime.now(),
                          );
                          widget.onSave(expenseLimit);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isTr
                                    ? 'Geçerli bir tutar girin'
                                    : 'Enter a valid amount',
                              ),
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6366F1),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
                      ),
                      child: Text(
                        widget.existingLimit != null
                            ? (isTr ? 'Güncelle' : 'Update')
                            : (isTr ? 'Kaydet' : 'Save'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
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
    );
  }
}
