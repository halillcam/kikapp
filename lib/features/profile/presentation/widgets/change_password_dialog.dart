import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../auth/cubit/auth_cubit.dart';
import '../../../auth/cubit/auth_state.dart';

/// Profil ekranından açılan şifre değiştirme diyaloğu (Ekran 15).
class ChangePasswordDialog extends StatefulWidget {
  const ChangePasswordDialog({super.key});

  static Future<bool> show(BuildContext context) async {
    final authCubit = context.read<AuthCubit>();
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: authCubit,
        child: const ChangePasswordDialog(),
      ),
    );
    return result == true;
  }

  @override
  State<ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final authCubit = context.read<AuthCubit>();
    await authCubit.changePassword(
      currentPassword: _currentPasswordController.text,
      newPassword: _newPasswordController.text,
    );

    if (!mounted) return;
    final state = authCubit.state;
    if (state is AuthError) {
      setState(() {
        _isSubmitting = false;
        _errorMessage = state.failure.message;
      });
    } else {
      Navigator.of(context).pop(true);
    }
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
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  AppStrings.changePasswordTitle,
                  style: AppStyles.titleMedium,
                ),
                const SizedBox(height: AppPaddings.md),
                AppTextField(
                  controller: _currentPasswordController,
                  label: AppStrings.currentPasswordLabel,
                  obscureText: true,
                  validator: (value) => AppValidators.validateRequired(
                    value,
                    fieldName: AppStrings.currentPasswordLabel,
                  ),
                  enabled: !_isSubmitting,
                ),
                const SizedBox(height: AppPaddings.sm),
                AppTextField(
                  controller: _newPasswordController,
                  label: AppStrings.newPasswordLabel,
                  hintText: AppStrings.passwordHint,
                  obscureText: true,
                  validator: AppValidators.validatePassword,
                  enabled: !_isSubmitting,
                ),
                const SizedBox(height: AppPaddings.sm),
                AppTextField(
                  controller: _confirmPasswordController,
                  label: AppStrings.newPasswordConfirmLabel,
                  obscureText: true,
                  validator: (value) => AppValidators.validatePasswordConfirm(
                    value,
                    _newPasswordController.text,
                  ),
                  enabled: !_isSubmitting,
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: AppPaddings.xs),
                  Text(_errorMessage!, style: AppStyles.error),
                ],
                const SizedBox(height: AppPaddings.lg),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: AppStrings.cancel,
                        variant: AppButtonVariant.secondary,
                        isCompact: true,
                        onPressed: _isSubmitting
                            ? null
                            : () => Navigator.of(context).pop(false),
                      ),
                    ),
                    const SizedBox(width: AppPaddings.sm),
                    Expanded(
                      child: AppButton(
                        label: AppStrings.update,
                        isCompact: true,
                        isLoading: _isSubmitting,
                        onPressed: _handleSubmit,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
