import 'package:flutter/material.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/consent_dialog.dart';

/// Normal ilana başvururken kullanıcının CV'si yoksa açılan yönlendirme diyaloğu (Ekran 9a).
class CvRequiredDialog extends StatelessWidget {
  const CvRequiredDialog({super.key});

  static Future<bool> show(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => const CvRequiredDialog(),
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
            Text(
              AppStrings.cvRequiredDialogTitle,
              style: AppStyles.titleMedium,
            ),
            const SizedBox(height: AppPaddings.xs),
            Text(
              AppStrings.cvRequiredDialogBody,
              style: AppStyles.bodySmall,
            ),
            const SizedBox(height: AppPaddings.lg),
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
                    label: AppStrings.goToCvButton,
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

/// Normal iş ilanına başvuru ve bilgi paylaşım onayı diyaloğu (Ekran 9b-c).
///
/// Kayıttaki rızadan ayrı olarak her başvuruda gösterilir; onay kutusu
/// işaretlenmeden "Başvur" butonu aktif olmaz.
class NormalJobApplyDialog extends StatefulWidget {
  const NormalJobApplyDialog({
    super.key,
    required this.jobTitle,
  });

  final String jobTitle;

  static Future<bool> show(
    BuildContext context, {
    required String jobTitle,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => NormalJobApplyDialog(jobTitle: jobTitle),
    );
    return result == true;
  }

  @override
  State<NormalJobApplyDialog> createState() => _NormalJobApplyDialogState();
}

class _NormalJobApplyDialogState extends State<NormalJobApplyDialog> {
  bool _shareConsentAccepted = false;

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
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.applyConfirmTitle,
                style: AppStyles.titleMedium,
              ),
              const SizedBox(height: AppPaddings.xxs),
              Text(
                widget.jobTitle,
                style: AppStyles.labelLarge,
              ),
              const SizedBox(height: AppPaddings.sm),
              Text(
                AppStrings.consentNormalApplicationBody,
                style: AppStyles.bodySmall,
              ),
              const SizedBox(height: AppPaddings.md),
              Container(
                padding: AppPaddings.cardCompact,
                decoration: AppStyles.infoBannerDecoration,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: AppPaddings.xl,
                      height: AppPaddings.xl,
                      child: Checkbox(
                        value: _shareConsentAccepted,
                        onChanged: (value) => setState(
                          () => _shareConsentAccepted = value ?? false,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppPaddings.xs),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            onTap: () => setState(
                              () => _shareConsentAccepted =
                                  !_shareConsentAccepted,
                            ),
                            child: Text(
                              AppStrings.shareConsentCheckboxLabel,
                              style: AppStyles.bodySmall.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppPaddings.xxs),
                          GestureDetector(
                            onTap: () => ConsentDialog.showApplicationShareInfo(
                              context,
                              isDailyJob: false,
                            ),
                            child: Text(
                              AppStrings.readShareConsentLink,
                              style: AppStyles.link.copyWith(
                                fontSize: AppStyles.labelMedium.fontSize,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppPaddings.xs),
              Text(
                AppStrings.shareConsentRequiredWarning,
                style: AppStyles.caption,
              ),
              const SizedBox(height: AppPaddings.lg),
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
                      label: AppStrings.applyDailyJobButton,
                      isCompact: true,
                      onPressed: _shareConsentAccepted
                          ? () => Navigator.of(context).pop(true)
                          : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
