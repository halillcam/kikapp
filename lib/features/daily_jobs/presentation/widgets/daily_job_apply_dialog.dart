import 'package:flutter/material.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/consent_dialog.dart';
import '../../../../core/widgets/profile_card.dart';
import '../../../applications/cubit/applications_state.dart';

/// Günlük iş başvuru diyaloğundan onaylanarak dönen kullanıcı iletişim bilgileri.
typedef DailyApplyDialogResult = ({String fullName, String phone});

/// Günlük iş başvuru onay diyaloğu (Ekran 14 — Stitch ekran 21-23 tasarımı).
///
/// Kullanıcının kayıtlı ad soyad ve telefon bilgisini ayrı ayrı denetler:
/// - Kayıtlı olan alanlar bilgi satırı olarak gösterilir.
/// - Eksik olan alan(lar) (örn. Google/Apple ile kayıt) dialog içinde
///   doğrulamalı giriş alanı olarak istenir ve profiline kaydedileceği belirtilir.
/// - Tüm gerekli alanlar geçerli VE paylaşım onayı işaretli olunca "Başvur"
///   butonu aktif olur.
class DailyJobApplyDialog extends StatefulWidget {
  const DailyJobApplyDialog({
    super.key,
    required this.jobTitle,
    required this.existingFullName,
    required this.existingPhone,
    required this.applicantCheck,
  });

  final String jobTitle;
  final String existingFullName;
  final String? existingPhone;
  final DailyApplicantCheck applicantCheck;

  static Future<DailyApplyDialogResult?> show(
    BuildContext context, {
    required String jobTitle,
    required String existingFullName,
    required String? existingPhone,
    required DailyApplicantCheck applicantCheck,
  }) {
    return showDialog<DailyApplyDialogResult>(
      context: context,
      builder: (_) => DailyJobApplyDialog(
        jobTitle: jobTitle,
        existingFullName: existingFullName,
        existingPhone: existingPhone,
        applicantCheck: applicantCheck,
      ),
    );
  }

  @override
  State<DailyJobApplyDialog> createState() => _DailyJobApplyDialogState();
}

class _DailyJobApplyDialogState extends State<DailyJobApplyDialog> {
  late final TextEditingController _fullNameController;
  late final TextEditingController _phoneController;
  bool _shareConsentAccepted = false;
  bool _fullNameTouched = false;
  bool _phoneTouched = false;

  @override
  void initState() {
    super.initState();
    _fullNameController = TextEditingController(text: widget.existingFullName);
    _phoneController = TextEditingController(text: widget.existingPhone ?? '');
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  String get _effectiveFullName => widget.applicantCheck.needsFullName
      ? _fullNameController.text.trim()
      : widget.existingFullName.trim();

  String get _effectivePhone => widget.applicantCheck.needsPhone
      ? _phoneController.text.trim()
      : (widget.existingPhone ?? '').trim();

  String? get _fullNameError => widget.applicantCheck.needsFullName
      ? AppValidators.validateFullName(_effectiveFullName)
      : null;

  String? get _phoneError => widget.applicantCheck.needsPhone
      ? AppValidators.validateTurkishPhone(_effectivePhone)
      : null;

  bool get _canSubmit =>
      _fullNameError == null && _phoneError == null && _shareConsentAccepted;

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
                AppStrings.dailyApplyIntro,
                style: AppStyles.bodySmall,
              ),
              const SizedBox(height: AppPaddings.md),
              if (widget.applicantCheck.needsFullName) ...[
                AppTextField(
                  controller: _fullNameController,
                  label: AppStrings.fullNameLabel,
                  hintText: AppStrings.fullNameHint,
                  textCapitalization: TextCapitalization.words,
                  errorText: _fullNameTouched ? _fullNameError : null,
                  onChanged: (_) => setState(() => _fullNameTouched = true),
                ),
                const SizedBox(height: AppPaddings.sm),
              ] else ...[
                Container(
                  width: double.infinity,
                  padding: AppPaddings.cardCompact,
                  decoration: AppStyles.infoBannerDecoration,
                  child: ProfileInfoRow(
                    label: AppStrings.fullNameLabel,
                    value: widget.existingFullName,
                  ),
                ),
                const SizedBox(height: AppPaddings.sm),
              ],
              if (widget.applicantCheck.needsPhone) ...[
                AppTextField(
                  controller: _phoneController,
                  label: AppStrings.phoneLabel,
                  hintText: AppStrings.phoneHint,
                  keyboardType: TextInputType.phone,
                  prefixIcon: Icons.call_outlined,
                  errorText: _phoneTouched ? _phoneError : null,
                  onChanged: (_) => setState(() => _phoneTouched = true),
                ),
                const SizedBox(height: AppPaddings.xs),
              ] else ...[
                Container(
                  width: double.infinity,
                  padding: AppPaddings.cardCompact,
                  decoration: AppStyles.infoBannerDecoration,
                  child: ProfileInfoRow(
                    label: AppStrings.phoneLabel,
                    value: widget.existingPhone ?? '',
                  ),
                ),
                const SizedBox(height: AppPaddings.xs),
              ],
              Text(
                AppStrings.dailyJobContactInfoNote,
                style: AppStyles.caption,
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
                              isDailyJob: true,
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
                      onPressed: () => Navigator.of(context).pop(null),
                    ),
                  ),
                  const SizedBox(width: AppPaddings.sm),
                  Expanded(
                    child: AppButton(
                      label: AppStrings.applyDailyJobButton,
                      isCompact: true,
                      onPressed: _canSubmit
                          ? () => Navigator.of(context).pop((
                                fullName: _effectiveFullName,
                                phone: _effectivePhone,
                              ))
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
