import 'package:flutter/material.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/consent_dialog.dart';

/// İş arayan kayıt formu (Ekran 1 — "İş Arayan" sekmesi).
///
/// Ad soyad, telefon, e-posta, şifre ve isteğe bağlı kayıtlı iş arayanlar
/// açık rıza onay kutusunu içerir; onay vermeden de kayıt tamamlanabilir.
class RegisterJobSeekerForm extends StatefulWidget {
  const RegisterJobSeekerForm({
    super.key,
    required this.consentAccepted,
    required this.onConsentChanged,
    required this.isLoading,
    required this.onSubmit,
  });

  final bool consentAccepted;
  final ValueChanged<bool> onConsentChanged;
  final bool isLoading;
  final void Function({
    required String fullName,
    required String phone,
    required String email,
    required String password,
    required bool consentAccepted,
  }) onSubmit;

  @override
  State<RegisterJobSeekerForm> createState() => _RegisterJobSeekerFormState();
}

class _RegisterJobSeekerFormState extends State<RegisterJobSeekerForm> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    widget.onSubmit(
      fullName: _fullNameController.text.trim(),
      phone: _phoneController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
      consentAccepted: widget.consentAccepted,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: _fullNameController,
            label: AppStrings.fullNameLabel,
            hintText: AppStrings.fullNameHint,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            validator: AppValidators.validateFullName,
            enabled: !widget.isLoading,
          ),
          const SizedBox(height: AppPaddings.md),
          AppTextField(
            controller: _phoneController,
            label: AppStrings.phoneLabel,
            hintText: AppStrings.phoneHint,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            validator: AppValidators.validateTurkishPhone,
            enabled: !widget.isLoading,
          ),
          const SizedBox(height: AppPaddings.md),
          AppTextField(
            controller: _emailController,
            label: AppStrings.emailLabel,
            hintText: AppStrings.emailHint,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            validator: AppValidators.validateEmail,
            enabled: !widget.isLoading,
          ),
          const SizedBox(height: AppPaddings.md),
          AppTextField(
            controller: _passwordController,
            label: AppStrings.passwordLabel,
            hintText: AppStrings.passwordHint,
            obscureText: true,
            textInputAction: TextInputAction.done,
            validator: AppValidators.validatePassword,
            enabled: !widget.isLoading,
            onFieldSubmitted: (_) => _handleSubmit(),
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
                    value: widget.consentAccepted,
                    onChanged: widget.isLoading
                        ? null
                        : (value) => widget.onConsentChanged(value ?? false),
                  ),
                ),
                const SizedBox(width: AppPaddings.xs),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                        onTap: widget.isLoading
                            ? null
                            : () => widget
                                .onConsentChanged(!widget.consentAccepted),
                        child: Text(
                          AppStrings.registerConsentCheckbox,
                          style: AppStyles.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppPaddings.xxs),
                      GestureDetector(
                        onTap: () => ConsentDialog.showListingConsentInfo(
                          context,
                        ),
                        child: Text(
                          AppStrings.readConsentTextLink,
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
          const SizedBox(height: AppPaddings.lg),
          AppButton(
            label: AppStrings.registerTitle,
            isLoading: widget.isLoading,
            onPressed: _handleSubmit,
          ),
        ],
      ),
    );
  }
}
