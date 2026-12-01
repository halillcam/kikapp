import 'package:flutter/material.dart';

import '../constants/colors.dart';
import '../constants/paddings.dart';
import '../constants/strings.dart';
import '../constants/styles.dart';
import 'app_button.dart';

/// KVKK Aydınlatma Metni ve Açık Rıza Metni görüntüleme/onay diyaloğu.
///
/// Kayıt ekranı (Ekran 1), Ayarlar gizlilik anahtarı (Ekran 25) ve başvuru
/// paylaşım onayı (Ekran 9 & 14) akışlarından açılır.
class ConsentDialog extends StatelessWidget {
  const ConsentDialog({
    super.key,
    required this.title,
    required this.body,
    this.secondaryTitle,
    this.secondaryBody,
    this.confirmLabel,
    this.showCancel = false,
  });

  final String title;
  final String body;
  final String? secondaryTitle;
  final String? secondaryBody;
  final String? confirmLabel;
  final bool showCancel;

  /// Yalnızca okuma amaçlı KVKK + Açık Rıza metni diyaloğunu açar.
  static Future<void> showListingConsentInfo(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (_) => const ConsentDialog(
        title: AppStrings.consentListingTitle,
        body: AppStrings.consentListingPlaceholder,
        secondaryTitle: AppStrings.kvkkClarificationTitle,
        secondaryBody: AppStrings.kvkkClarificationPlaceholder,
      ),
    );
  }

  /// Ayarlar ekranında açık rızayı yeniden etkinleştirirken onay alır.
  static Future<bool> showListingConsentConfirm(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => const ConsentDialog(
        title: AppStrings.consentListingTitle,
        body: AppStrings.consentListingPlaceholder,
        secondaryTitle: AppStrings.kvkkClarificationTitle,
        secondaryBody: AppStrings.kvkkClarificationPlaceholder,
        confirmLabel: AppStrings.confirm,
        showCancel: true,
      ),
    );
    return result == true;
  }

  /// Başvuru bilgi paylaşım metnini bilgilendirme diyaloğu olarak gösterir.
  static Future<void> showApplicationShareInfo(
    BuildContext context, {
    required bool isDailyJob,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => ConsentDialog(
        title: AppStrings.consentApplicationTitle,
        body: isDailyJob
            ? AppStrings.consentDailyApplicationBody
            : AppStrings.consentNormalApplicationBody,
        secondaryTitle: AppStrings.kvkkClarificationTitle,
        secondaryBody: AppStrings.kvkkClarificationPlaceholder,
      ),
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(title, style: AppStyles.titleMedium),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.close,
                    size: AppPaddings.iconSm,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppPaddings.sm),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      body,
                      style: AppStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (secondaryTitle != null && secondaryBody != null) ...[
                      const SizedBox(height: AppPaddings.md),
                      const Divider(),
                      const SizedBox(height: AppPaddings.md),
                      Text(secondaryTitle!, style: AppStyles.titleSmall),
                      const SizedBox(height: AppPaddings.xs),
                      Text(
                        secondaryBody!,
                        style: AppStyles.bodySmall,
                      ),
                    ],
                    const SizedBox(height: AppPaddings.sm),
                    Text(
                      AppStrings.consentListingVersion,
                      style: AppStyles.labelSmall,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppPaddings.lg),
            if (showCancel)
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: AppStrings.cancel,
                      variant: AppButtonVariant.secondary,
                      isCompact: true,
                      onPressed: () => Navigator.of(context).pop(false),
                    ),
                  ),
                  const SizedBox(width: AppPaddings.sm),
                  Expanded(
                    child: AppButton(
                      label: confirmLabel ?? AppStrings.confirm,
                      isCompact: true,
                      onPressed: () => Navigator.of(context).pop(true),
                    ),
                  ),
                ],
              )
            else
              AppButton(
                label: confirmLabel ?? AppStrings.close,
                isCompact: true,
                onPressed: () => Navigator.of(context).pop(true),
              ),
          ],
        ),
      ),
    );
  }
}
