import 'package:flutter/material.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/widgets/app_button.dart';

/// Google ve Apple ile giriş/kayıt butonları bölümü (Ekran 1 & 2).
class SocialAuthSection extends StatelessWidget {
  const SocialAuthSection({
    super.key,
    required this.onGooglePressed,
    required this.onApplePressed,
    this.isLoading = false,
  });

  final VoidCallback? onGooglePressed;
  final VoidCallback? onApplePressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const Expanded(child: Divider()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppPaddings.md),
              child: Text(
                AppStrings.orSeparator,
                style: AppStyles.bodySmall.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ),
            const Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: AppPaddings.md),
        AppButton(
          label: AppStrings.continueWithGoogle,
          variant: AppButtonVariant.secondary,
          leadingIcon: Icons.g_mobiledata_rounded,
          onPressed: isLoading ? null : onGooglePressed,
        ),
        const SizedBox(height: AppPaddings.sm),
        AppButton(
          label: AppStrings.continueWithApple,
          variant: AppButtonVariant.secondary,
          leadingIcon: Icons.apple,
          onPressed: isLoading ? null : onApplePressed,
        ),
      ],
    );
  }
}
