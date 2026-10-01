import 'package:flutter/material.dart';

/// Uygulama genelinde kullanılan renk sabitleri
class AppColors {
  AppColors._();

  // Primary Colors
  static const Color primary = Color(0xFF1976D2);
  static const Color primaryLight = Color(0xFF42A5F5);
  static const Color primaryDark = Color(0xFF1565C0);

  // Secondary Colors
  static const Color secondary = Color(0xFF26A69A);
  static const Color secondaryLight = Color(0xFF4DB6AC);

  // Status Colors
  static const Color success = Color(0xFF43A047);
  static const Color successLight = Color(0xFF66BB6A);
  static const Color error = Color(0xFFE53935);
  static const Color errorLight = Color(0xFFEF5350);
  static const Color warning = Color(0xFFFFA726);
  static const Color warningLight = Color(0xFFFFB74D);
  static const Color info = Color(0xFF29B6F6);

  // Neutral Colors
  static const Color white = Colors.white;
  static const Color black = Colors.black;
  static const Color grey = Color(0xFF9E9E9E);
  static const Color greyLight = Color(0xFFF5F5F5);
  static const Color greyDark = Color(0xFF616161);

  // Background Colors
  static const Color background = Color(0xFFF5F5F5);
  static const Color surface = Colors.white;
  static const Color cardBackground = Colors.white;

  // Gradient Colors
  static const List<Color> primaryGradient = [
    Color(0xFF1976D2),
    Color(0xFF42A5F5),
  ];

  static const List<Color> successGradient = [
    Color(0xFF1B5E20),
    Color(0xFF2E7D32),
  ];

  static const List<Color> errorGradient = [
    Color(0xFFC62828),
    Color(0xFFE53935),
  ];

  static const List<Color> warningGradient = [
    Color(0xFFE65100),
    Color(0xFFF57C00),
  ];

  static const List<Color> purpleGradient = [
    Color(0xFF667EEA),
    Color(0xFF764BA2),
  ];

  // Expense Category Colors
  static const Color foodColor = Color(0xFFFF9800);
  static const Color transportColor = Color(0xFF2196F3);
  static const Color marketColor = Color(0xFF4CAF50);
  static const Color funColor = Color(0xFF9C27B0);
  static const Color otherColor = Color(0xFF607D8B);

  // Chart Colors
  static const Color chartGreen = Color(0xFF4CAF50);
  static const Color chartOrange = Color(0xFFFF9800);
  static const Color chartPurple = Color(0xFF9C27B0);
  static const Color chartBlue = Color(0xFF2196F3);
  static const Color chartRed = Color(0xFFF44336);

  // Opacity helpers
  static Color withOpacity(Color color, double opacity) {
    return color.withValues(alpha: opacity);
  }

  static Color primaryWithOpacity(double opacity) =>
      primary.withValues(alpha: opacity);
  static Color successWithOpacity(double opacity) =>
      success.withValues(alpha: opacity);
  static Color errorWithOpacity(double opacity) =>
      error.withValues(alpha: opacity);
}
