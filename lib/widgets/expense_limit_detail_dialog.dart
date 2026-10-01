import 'package:flutter/material.dart';
import '../models/expense_limit.dart';
import '../l10n/app_localizations.dart';
import '../core/utils/expense_helpers.dart';

class ExpenseLimitDetailDialog extends StatelessWidget {
  final ExpenseLimit expenseLimit;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const ExpenseLimitDetailDialog({
    super.key,
    required this.expenseLimit,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isTr = l10n.localeName.startsWith('tr');

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [const Color(0xFFF5F7FA), const Color(0xFFE8ECF4)],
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
                        gradient: LinearGradient(
                          colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.account_balance_wallet,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      isTr ? 'Harcama Limiti' : 'Expense Limit',
                      style: TextStyle(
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

            // Limit Details Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(13),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Category
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: ExpenseHelpers.getCategoryColor(
                            expenseLimit.category,
                          ).withAlpha(30),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          ExpenseHelpers.getCategoryIcon(expenseLimit.category),
                          color: ExpenseHelpers.getCategoryColor(
                            expenseLimit.category,
                          ),
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        ExpenseHelpers.getDisplayName(
                          context,
                          expenseLimit.category,
                        ),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1F2937),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Amount
                  _buildDetailRow(
                    icon: Icons.attach_money,
                    iconColor: const Color(0xFF10B981),
                    label: isTr ? 'Limit Tutarı' : 'Limit Amount',
                    value: '\$${expenseLimit.limitAmount.toStringAsFixed(2)}',
                    valueColor: const Color(0xFF10B981),
                  ),
                  const SizedBox(height: 14),

                  // Period
                  _buildDetailRow(
                    icon: Icons.schedule,
                    iconColor: const Color(0xFF3B82F6),
                    label: isTr ? 'Periyot' : 'Period',
                    value: ExpensePeriodHelpers.getDisplayName(
                      context,
                      expenseLimit.period,
                    ),
                    valueColor: const Color(0xFF3B82F6),
                  ),
                  const SizedBox(height: 14),

                  // Created Date
                  _buildDetailRow(
                    icon: Icons.calendar_today,
                    iconColor: const Color(0xFF8B5CF6),
                    label: isTr ? 'Oluşturulma' : 'Created',
                    value:
                        '${expenseLimit.createdAt.day}/${expenseLimit.createdAt.month}/${expenseLimit.createdAt.year}',
                    valueColor: const Color(0xFF8B5CF6),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      onEdit();
                    },
                    icon: const Icon(Icons.edit, size: 18),
                    label: Text(
                      isTr ? 'Düzenle' : 'Edit',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF3B82F6),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      _showDeleteConfirmation(context, isTr);
                    },
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: Text(
                      isTr ? 'Sil' : 'Delete',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFEF4444),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    required Color valueColor,
  }) {
    return Row(
      children: [
        Icon(icon, color: iconColor, size: 20),
        const SizedBox(width: 10),
        Text(
          '$label:',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.grey[600],
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: valueColor.withAlpha(20),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }

  void _showDeleteConfirmation(BuildContext context, bool isTr) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: const Color(0xFFEF4444),
              size: 24,
            ),
            const SizedBox(width: 10),
            Text(isTr ? 'Limiti Sil' : 'Delete Limit'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isTr
                  ? 'Bu harcama limitini silmek istediğinizden emin misiniz?'
                  : 'Are you sure you want to delete this expense limit?',
              style: TextStyle(fontSize: 15, color: Colors.grey[700]),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    ExpenseHelpers.getCategoryIcon(expenseLimit.category),
                    color: ExpenseHelpers.getCategoryColor(
                      expenseLimit.category,
                    ),
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${ExpenseHelpers.getDisplayName(context, expenseLimit.category)} - \$${expenseLimit.limitAmount.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              isTr
                  ? 'Bu işlem geri alınamaz.'
                  : 'This action cannot be undone.',
              style: TextStyle(
                fontSize: 13,
                color: const Color(0xFFEF4444),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              isTr ? 'İptal' : 'Cancel',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              onDelete();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(isTr ? 'Sil' : 'Delete'),
          ),
        ],
      ),
    );
  }
}
