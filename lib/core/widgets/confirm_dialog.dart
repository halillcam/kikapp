import 'package:flutter/material.dart';

import '../constants/colors.dart';
import '../constants/paddings.dart';
import '../constants/strings.dart';
import '../constants/styles.dart';
import 'app_button.dart';

/// KİK App ortak monokrom onay diyaloğu.
///
/// İlan kapatma/yeniden yayınlama, kampanya silme, açık rıza iptali ve çıkış
/// onayı gibi ikili karar diyaloglarında tutarlı Stitch görünümü sağlar.
class ConfirmDialog extends StatelessWidget {
  const ConfirmDialog({
    super.key,
    required this.title,
    required this.body,
    required this.confirmLabel,
    this.cancelLabel = AppStrings.cancel,
    this.icon,
    this.isDestructive = false,
  });

  final String title;
  final String body;
  final String confirmLabel;
  final String cancelLabel;
  final IconData? icon;
  final bool isDestructive;

  /// Diyaloğu açar; onaylanırsa `true`, vazgeçilirse `false` döner.
  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String body,
    required String confirmLabel,
    String cancelLabel = AppStrings.cancel,
    IconData? icon,
    bool isDestructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => ConfirmDialog(
        title: title,
        body: body,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        icon: icon,
        isDestructive: isDestructive,
      ),
    );
    return result == true;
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (icon != null) ...[
              Container(
                width: AppPaddings.avatarSm,
                height: AppPaddings.avatarSm,
                decoration: const BoxDecoration(
                  color: AppColors.surfaceVariant,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: AppPaddings.iconMenu,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppPaddings.md),
            ],
            Text(title, style: AppStyles.titleMedium),
            const SizedBox(height: AppPaddings.xs),
            Text(body, style: AppStyles.bodySmall),
            const SizedBox(height: AppPaddings.lg),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: cancelLabel,
                    variant: AppButtonVariant.secondary,
                    isCompact: true,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(width: AppPaddings.sm),
                Expanded(
                  child: AppButton(
                    label: confirmLabel,
                    variant: isDestructive
                        ? AppButtonVariant.destructive
                        : AppButtonVariant.primary,
                    isCompact: true,
                    onPressed: () => Navigator.of(context).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
