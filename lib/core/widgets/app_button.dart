import 'package:flutter/material.dart';

import '../constants/colors.dart';
import '../constants/paddings.dart';
import '../constants/styles.dart';

/// [AppButton] görsel varyantları (Stitch Monochrome Minimalist).
enum AppButtonVariant {
  /// Siyah (`#111111`) dolu ana aksiyon butonu.
  primary,

  /// Beyaz yüzey + 1px `#E0E0E0` kenarlıklı ikincil buton.
  secondary,

  /// Şeffaf yüzeyli metin/ghost butonu.
  ghost,

  /// Hata / silme / tehlikeli eylem vurgulu kenarlıklı buton.
  destructive,
}

/// KİK App ortak aksiyon butonu.
///
/// Stitch tasarım sistemine uygun olarak 52px yükseklik, 12px köşe yuvarlatma,
/// sıfır gölge ve yüklenme durumunda dahili monokrom spinner sunar.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.isExpanded = true,
    this.isCompact = false,
    this.leadingIcon,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isLoading;
  final bool isExpanded;
  final bool isCompact;
  final IconData? leadingIcon;

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = isLoading ? null : onPressed;
    final height =
        isCompact ? AppPaddings.buttonHeightSmall : AppPaddings.buttonHeight;
    final minSize = Size(isExpanded ? double.infinity : 0, height);
    final padding = isCompact ? AppPaddings.buttonSmall : AppPaddings.button;

    final content = _buildContent();

    return switch (variant) {
      AppButtonVariant.primary => ElevatedButton(
          onPressed: effectiveOnPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.onPrimary,
            disabledBackgroundColor: AppColors.gray200,
            disabledForegroundColor: AppColors.textDisabled,
            minimumSize: minSize,
            padding: padding,
            elevation: 0,
            shadowColor: AppColors.transparent,
            shape: const RoundedRectangleBorder(
              borderRadius: AppPaddings.borderRadiusMd,
            ),
            textStyle: isCompact ? AppStyles.buttonSmall : AppStyles.button,
          ),
          child: content,
        ),
      AppButtonVariant.secondary => OutlinedButton(
          onPressed: effectiveOnPressed,
          style: OutlinedButton.styleFrom(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.textPrimary,
            disabledForegroundColor: AppColors.textDisabled,
            minimumSize: minSize,
            padding: padding,
            elevation: 0,
            side: BorderSide(
              color: effectiveOnPressed == null
                  ? AppColors.gray200
                  : AppColors.border,
              width: AppPaddings.borderWidth,
            ),
            shape: const RoundedRectangleBorder(
              borderRadius: AppPaddings.borderRadiusMd,
            ),
            textStyle:
                isCompact ? AppStyles.buttonSmall : AppStyles.buttonOutlined,
          ),
          child: content,
        ),
      AppButtonVariant.ghost => TextButton(
          onPressed: effectiveOnPressed,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.textSecondary,
            disabledForegroundColor: AppColors.textDisabled,
            minimumSize: minSize,
            padding: padding,
            shape: const RoundedRectangleBorder(
              borderRadius: AppPaddings.borderRadiusMd,
            ),
            textStyle: AppStyles.labelLarge,
          ),
          child: content,
        ),
      AppButtonVariant.destructive => OutlinedButton(
          onPressed: effectiveOnPressed,
          style: OutlinedButton.styleFrom(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.error,
            disabledForegroundColor: AppColors.textDisabled,
            minimumSize: minSize,
            padding: padding,
            elevation: 0,
            side: BorderSide(
              color: effectiveOnPressed == null
                  ? AppColors.gray200
                  : AppColors.error,
              width: AppPaddings.borderWidth,
            ),
            shape: const RoundedRectangleBorder(
              borderRadius: AppPaddings.borderRadiusMd,
            ),
            textStyle: isCompact
                ? AppStyles.buttonSmall.copyWith(color: AppColors.error)
                : AppStyles.buttonOutlined.copyWith(color: AppColors.error),
          ),
          child: content,
        ),
    };
  }

  Widget _buildContent() {
    if (isLoading) {
      final indicatorColor = variant == AppButtonVariant.primary
          ? AppColors.onPrimary
          : AppColors.textPrimary;
      return SizedBox(
        width: AppPaddings.iconSm,
        height: AppPaddings.iconSm,
        child: CircularProgressIndicator(
          strokeWidth: AppPaddings.borderWidthThick + 0.5,
          valueColor: AlwaysStoppedAnimation<Color>(indicatorColor),
        ),
      );
    }

    if (leadingIcon == null) {
      return Text(label, textAlign: TextAlign.center);
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(leadingIcon, size: AppPaddings.iconSm),
        const SizedBox(width: AppPaddings.xs),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
