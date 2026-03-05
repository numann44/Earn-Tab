import '../constants/app_strings.dart';

/// Para birimi işlemleri için helper sınıfı
class CurrencyUtils {
  CurrencyUtils._();

  /// Tutarı formatlı string olarak döndür
  static String format(
    double amount, {
    String symbol = AppStrings.currencySymbol,
    int decimals = 2,
    bool showSymbol = true,
  }) {
    final formatted = amount.toStringAsFixed(decimals);
    return showSymbol ? '$symbol$formatted' : formatted;
  }

  /// Tutarı binlik ayraçlı formatta döndür
  static String formatWithSeparator(
    double amount, {
    String symbol = AppStrings.currencySymbol,
    int decimals = 2,
    String thousandSeparator = ',',
    String decimalSeparator = '.',
  }) {
    final parts = amount.toStringAsFixed(decimals).split('.');
    final integerPart = parts[0].replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]}$thousandSeparator',
    );
    final decimalPart = parts.length > 1 ? parts[1] : '';
    return '$symbol$integerPart$decimalSeparator$decimalPart';
  }

  /// String'den double'a çevir (güvenli)
  static double? parse(String? value) {
    if (value == null || value.isEmpty) return null;
    // Sadece rakamları ve noktayı al
    final cleaned = value.replaceAll(RegExp(r'[^\d.]'), '');
    return double.tryParse(cleaned);
  }

  /// Yüzde hesapla
  static double calculatePercentage(double value, double total) {
    if (total == 0) return 0;
    return (value / total) * 100;
  }

  /// Net kazanç hesapla
  static double calculateNetEarnings(double income, double expenses) {
    return income - expenses;
  }

  /// Saatlik kazanç hesapla
  static double calculateHourlyEarnings(double totalEarnings, double hours) {
    if (hours == 0) return 0;
    return totalEarnings / hours;
  }
}
