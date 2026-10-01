import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';

/// Category data class for expense categories
class ExpenseCategory {
  final String key;
  final IconData icon;
  final Color color;

  const ExpenseCategory({
    required this.key,
    required this.icon,
    required this.color,
  });

  /// Get localized display name
  String getDisplayName(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (l10n == null) return key;

    switch (key) {
      case 'food':
        return l10n.food;
      case 'transport':
        return l10n.transport;
      case 'market':
        return l10n.market;
      case 'fun':
        return l10n.fun;
      default:
        return key;
    }
  }
}

/// Utility functions for expense category handling
class ExpenseHelpers {
  /// All available expense categories
  static const List<ExpenseCategory> categories = [
    ExpenseCategory(key: 'food', icon: Icons.restaurant, color: Colors.orange),
    ExpenseCategory(
      key: 'transport',
      icon: Icons.directions_car,
      color: Colors.blue,
    ),
    ExpenseCategory(
      key: 'market',
      icon: Icons.shopping_cart,
      color: Colors.green,
    ),
    ExpenseCategory(
      key: 'fun',
      icon: Icons.sports_esports,
      color: Colors.purple,
    ),
  ];

  /// Get category keys list
  static List<String> get categoryKeys => categories.map((c) => c.key).toList();

  /// Normalize category key - converts old Turkish/English names to standard keys
  static String normalizeCategory(String category) {
    final lower = category.toLowerCase();

    // Map Turkish names to keys
    if (lower == 'yemek') return 'food';
    if (lower == 'ulaşım') return 'transport';
    if (lower == 'eğlence') return 'fun';

    // Map English names to keys (already standard)
    if (lower == 'food') return 'food';
    if (lower == 'transport') return 'transport';
    if (lower == 'market') return 'market';
    if (lower == 'fun') return 'fun';

    // Return lowercase as-is if not found
    return lower;
  }

  /// Get category by key
  static ExpenseCategory? getCategoryByKey(String key) {
    final normalizedKey = normalizeCategory(key);
    try {
      return categories.firstWhere((c) => c.key == normalizedKey);
    } catch (_) {
      return null;
    }
  }

  /// Get localized display name for a category
  static String getDisplayName(BuildContext context, String category) {
    final cat = getCategoryByKey(category);
    if (cat != null) {
      return cat.getDisplayName(context);
    }
    return category; // Return as-is if not found
  }

  /// Get color for expense category
  static Color getCategoryColor(String category) {
    final cat = getCategoryByKey(category);
    if (cat != null) return cat.color;

    // Fallback for legacy/unknown categories
    final lower = category.toLowerCase();
    switch (lower) {
      case 'yemek':
      case 'food':
        return Colors.orange;
      case 'ulaşım':
      case 'transport':
        return Colors.blue;
      case 'market':
        return Colors.green;
      case 'eğlence':
      case 'fun':
        return Colors.purple;
      case 'kira':
      case 'rent':
        return Colors.brown;
      case 'fatura':
      case 'bills':
        return Colors.red;
      case 'sağlık':
      case 'health':
        return Colors.pink;
      case 'eğitim':
      case 'education':
        return Colors.indigo;
      default:
        return Colors.grey;
    }
  }

  /// Get icon for expense category
  static IconData getCategoryIcon(String category) {
    final cat = getCategoryByKey(category);
    if (cat != null) return cat.icon;

    // Fallback for legacy/unknown categories
    final lower = category.toLowerCase();
    switch (lower) {
      case 'yemek':
      case 'food':
        return Icons.restaurant;
      case 'ulaşım':
      case 'transport':
        return Icons.directions_car;
      case 'market':
        return Icons.shopping_cart;
      case 'eğlence':
      case 'fun':
        return Icons.sports_esports;
      case 'kira':
      case 'rent':
        return Icons.home;
      case 'fatura':
      case 'bills':
        return Icons.receipt_long;
      case 'sağlık':
      case 'health':
        return Icons.local_hospital;
      case 'eğitim':
      case 'education':
        return Icons.school;
      default:
        return Icons.receipt;
    }
  }

  /// Build a category placeholder widget
  static Widget buildCategoryPlaceholder(
    String category,
    IconData icon,
    Color color,
  ) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }
}

/// Period data for expense limits
class ExpensePeriod {
  final String key;
  final IconData icon;

  const ExpensePeriod({required this.key, required this.icon});

  String getDisplayName(BuildContext context) {
    final isTr =
        AppLocalizations.of(context)?.localeName.startsWith('tr') ?? false;
    switch (key) {
      case 'daily':
        return isTr ? 'Günlük' : 'Daily';
      case 'weekly':
        return isTr ? 'Haftalık' : 'Weekly';
      case 'monthly':
        return isTr ? 'Aylık' : 'Monthly';
      default:
        return key;
    }
  }
}

class ExpensePeriodHelpers {
  static const List<ExpensePeriod> periods = [
    ExpensePeriod(key: 'daily', icon: Icons.today),
    ExpensePeriod(key: 'weekly', icon: Icons.view_week),
    ExpensePeriod(key: 'monthly', icon: Icons.calendar_month),
  ];

  static List<String> get periodKeys => periods.map((p) => p.key).toList();

  /// Normalize period - converts old Turkish names to standard keys
  static String normalizePeriod(String period) {
    final lower = period.toLowerCase();
    if (lower == 'günlük') return 'daily';
    if (lower == 'haftalık') return 'weekly';
    if (lower == 'aylık') return 'monthly';
    return lower;
  }

  static ExpensePeriod? getPeriodByKey(String key) {
    final normalizedKey = normalizePeriod(key);
    try {
      return periods.firstWhere((p) => p.key == normalizedKey);
    } catch (_) {
      return null;
    }
  }

  static String getDisplayName(BuildContext context, String period) {
    final p = getPeriodByKey(period);
    if (p != null) {
      return p.getDisplayName(context);
    }
    return period;
  }

  static IconData getPeriodIcon(String period) {
    final p = getPeriodByKey(period);
    if (p != null) return p.icon;
    return Icons.schedule;
  }
}
