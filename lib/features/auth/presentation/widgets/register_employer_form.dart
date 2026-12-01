import 'package:flutter/material.dart';

import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';

/// İş veren kayıt formu (Ekran 1 — "İş Veren" sekmesi).
///
/// Vergi levhası belgesi/fotoğrafı toplamaz; yalnızca ad soyad, firma ünvanı
/// (metin), iletişim bilgisi, e-posta ve şifre alır.
class RegisterEmployerForm extends StatefulWidget {
  const RegisterEmployerForm({
    super.key,
    required this.isLoading,
    required this.onSubmit,
  });

  final bool isLoading;
  final void Function({
    required String fullName,
    required String companyTitle,
    required String contactInfo,
    required String email,
    required String password,
  }) onSubmit;

  @override
  State<RegisterEmployerForm> createState() => _RegisterEmployerFormState();
}

class _RegisterEmployerFormState extends State<RegisterEmployerForm> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _companyTitleController = TextEditingController();
  final _contactInfoController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _fullNameController.dispose();
    _companyTitleController.dispose();
    _contactInfoController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    widget.onSubmit(
      fullName: _fullNameController.text.trim(),
      companyTitle: _companyTitleController.text.trim(),
      contactInfo: _contactInfoController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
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
            controller: _companyTitleController,
            label: AppStrings.companyTitleLabel,
            hintText: AppStrings.companyTitleHint,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            validator: (value) => AppValidators.validateRequired(
              value,
              fieldName: AppStrings.companyTitleLabel,
            ),
            enabled: !widget.isLoading,
          ),
          const SizedBox(height: AppPaddings.md),
          AppTextField(
            controller: _contactInfoController,
            label: AppStrings.contactInfoLabel,
            hintText: AppStrings.contactInfoHint,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            validator: (value) => AppValidators.validateRequired(
              value,
              fieldName: AppStrings.contactInfoLabel,
            ),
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
