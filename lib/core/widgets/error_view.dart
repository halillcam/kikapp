import 'package:flutter/material.dart';

import '../constants/colors.dart';
import '../constants/paddings.dart';
import '../constants/strings.dart';
import '../constants/styles.dart';
import 'app_button.dart';

/// Ortak hata görünümü ve yeniden deneme aksiyonu.
class ErrorView extends StatelessWidget {
  const ErrorView({
    super.key,
    required this.message,
    this.onRetry,
    this.retryLabel,
  });

  final String message;
  final VoidCallback? onRetry;
  final String? retryLabel;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: AppPaddings.allXl,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: AppPaddings.avatarMd,
              height: AppPaddings.avatarMd,
              decoration: BoxDecoration(
                color: AppColors.surfaceLow,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.border,
                  width: AppPaddings.borderWidth,
                ),
              ),
              child: const Icon(
                Icons.error_outline,
                size: AppPaddings.iconLg,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppPaddings.md),
            Text(
              message,
              style: AppStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: AppPaddings.lg),
              AppButton(
                label: retryLabel ?? AppStrings.retry,
                onPressed: onRetry,
                variant: AppButtonVariant.secondary,
                isExpanded: false,
                isCompact: true,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
