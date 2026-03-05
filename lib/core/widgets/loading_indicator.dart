import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_sizes.dart';

/// Yükleme göstergesi widget'ı
class LoadingIndicator extends StatelessWidget {
  final double? size;
  final Color? color;
  final double? strokeWidth;
  final String? message;

  const LoadingIndicator({
    super.key,
    this.size,
    this.color,
    this.strokeWidth,
    this.message,
  });

  /// Küçük boyut
  factory LoadingIndicator.small({Color? color}) {
    return LoadingIndicator(
      size: AppSizes.iconL,
      color: color,
      strokeWidth: 2,
    );
  }

  /// Orta boyut
  factory LoadingIndicator.medium({Color? color, String? message}) {
    return LoadingIndicator(
      size: AppSizes.avatarM,
      color: color,
      strokeWidth: 3,
      message: message,
    );
  }

  /// Büyük boyut
  factory LoadingIndicator.large({Color? color, String? message}) {
    return LoadingIndicator(
      size: AppSizes.avatarL,
      color: color,
      strokeWidth: 4,
      message: message,
    );
  }

  /// Tam sayfa yükleme
  factory LoadingIndicator.fullScreen({Color? color, String? message}) {
    return LoadingIndicator(
      size: AppSizes.avatarL,
      color: color,
      strokeWidth: 4,
      message: message,
    );
  }

  @override
  Widget build(BuildContext context) {
    final indicator = SizedBox(
      width: size ?? AppSizes.avatarM,
      height: size ?? AppSizes.avatarM,
      child: CircularProgressIndicator(
        strokeWidth: strokeWidth ?? 3,
        valueColor: AlwaysStoppedAnimation<Color>(
          color ?? AppColors.primary,
        ),
      ),
    );

    if (message != null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          indicator,
          const SizedBox(height: AppSizes.spaceM),
          Text(
            message!,
            style: TextStyle(
              color: AppColors.greyDark,
              fontSize: AppSizes.fontM,
            ),
          ),
        ],
      );
    }

    return indicator;
  }
}

/// Tam sayfa yükleme overlay'i
class LoadingOverlay extends StatelessWidget {
  final bool isLoading;
  final Widget child;
  final String? message;
  final Color? backgroundColor;

  const LoadingOverlay({
    super.key,
    required this.isLoading,
    required this.child,
    this.message,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        if (isLoading)
          Container(
            color: backgroundColor ?? Colors.black.withOpacity(0.3),
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(AppSizes.paddingXL),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(AppSizes.radiusM),
                ),
                child: LoadingIndicator.medium(message: message),
              ),
            ),
          ),
      ],
    );
  }
}
