import 'package:flutter/material.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/widgets/app_button.dart';

/// CV oluşturma / güncelleme sonrası tik animasyonlu başarı diyaloğu (Ekran 6 & 16).
class CvSuccessDialog extends StatelessWidget {
  const CvSuccessDialog({
    super.key,
    required this.isUpdate,
  });

  final bool isUpdate;

  static Future<void> show(
    BuildContext context, {
    required bool isUpdate,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => CvSuccessDialog(isUpdate: isUpdate),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: AppPaddings.dialogInset,
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppPaddings.borderRadiusLg,
        side: const BorderSide(
          color: AppColors.border,
          width: AppPaddings.borderWidth,
        ),
      ),
      child: Padding(
        padding: AppPaddings.dialog,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.4, end: 1.0),
              duration: const Duration(milliseconds: 420),
              curve: Curves.easeOutBack,
              builder: (context, scale, child) {
                return Transform.scale(
                  scale: scale,
                  child: Opacity(
                    opacity: scale.clamp(0.0, 1.0),
                    child: child,
                  ),
                );
              },
              child: Container(
                width: AppPaddings.avatarLg,
                height: AppPaddings.avatarLg,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check,
                  color: AppColors.onPrimary,
                  size: AppPaddings.iconXl,
                ),
              ),
            ),
            const SizedBox(height: AppPaddings.lg),
            Text(
              isUpdate
                  ? AppStrings.cvUpdatedSuccessTitle
                  : AppStrings.cvSavedSuccessTitle,
              style: AppStyles.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppPaddings.xs),
            Text(
              AppStrings.cvSavedSuccessSubtitle,
              style: AppStyles.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppPaddings.lg),
            AppButton(
              label: AppStrings.okAction,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}
