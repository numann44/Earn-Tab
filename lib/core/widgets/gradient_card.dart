import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_sizes.dart';

/// Gradient arka planlı kart widget'ı
class GradientCard extends StatelessWidget {
  final Widget child;
  final List<Color>? colors;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? borderRadius;
  final VoidCallback? onTap;
  final AlignmentGeometry? gradientBegin;
  final AlignmentGeometry? gradientEnd;
  final List<BoxShadow>? boxShadow;

  const GradientCard({
    super.key,
    required this.child,
    this.colors,
    this.padding,
    this.margin,
    this.borderRadius,
    this.onTap,
    this.gradientBegin,
    this.gradientEnd,
    this.boxShadow,
  });

  /// Primary gradient (mavi)
  factory GradientCard.primary({
    required Widget child,
    EdgeInsetsGeometry? padding,
    EdgeInsetsGeometry? margin,
    VoidCallback? onTap,
  }) {
    return GradientCard(
      colors: AppColors.primaryGradient,
      padding: padding,
      margin: margin,
      onTap: onTap,
      child: child,
    );
  }

  /// Success gradient (yeşil)
  factory GradientCard.success({
    required Widget child,
    EdgeInsetsGeometry? padding,
    EdgeInsetsGeometry? margin,
    VoidCallback? onTap,
  }) {
    return GradientCard(
      colors: AppColors.successGradient,
      padding: padding,
      margin: margin,
      onTap: onTap,
      child: child,
    );
  }

  /// Error gradient (kırmızı)
  factory GradientCard.error({
    required Widget child,
    EdgeInsetsGeometry? padding,
    EdgeInsetsGeometry? margin,
    VoidCallback? onTap,
  }) {
    return GradientCard(
      colors: AppColors.errorGradient,
      padding: padding,
      margin: margin,
      onTap: onTap,
      child: child,
    );
  }

  /// Warning gradient (turuncu)
  factory GradientCard.warning({
    required Widget child,
    EdgeInsetsGeometry? padding,
    EdgeInsetsGeometry? margin,
    VoidCallback? onTap,
  }) {
    return GradientCard(
      colors: AppColors.warningGradient,
      padding: padding,
      margin: margin,
      onTap: onTap,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cardWidget = Container(
      padding: padding ?? const EdgeInsets.all(AppSizes.paddingXL),
      margin: margin,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: gradientBegin ?? Alignment.topLeft,
          end: gradientEnd ?? Alignment.bottomRight,
          colors: colors ?? AppColors.primaryGradient,
        ),
        borderRadius: BorderRadius.circular(borderRadius ?? AppSizes.radiusL),
        boxShadow:
            boxShadow ??
            [
              BoxShadow(
                color: (colors?.first ?? AppColors.primary).withValues(
                  alpha: 0.3,
                ),
                spreadRadius: 1,
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
      ),
      child: child,
    );

    if (onTap != null) {
      return GestureDetector(onTap: onTap, child: cardWidget);
    }

    return cardWidget;
  }
}
