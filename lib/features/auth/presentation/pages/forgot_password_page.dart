import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../cubit/auth_cubit.dart';
import '../../cubit/auth_state.dart';

/// Şifremi Unuttum ekranı (Ekran 3 — Stitch tasarımı).
///
/// E-posta girildiğinde "Sıfırla" butonu pasiften aktife geçer; gönderim
/// başarılı olunca "Talebiniz Alındı" diyaloğu açılır ve giriş ekranına döner.
class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key, this.initialEmail});

  final String? initialEmail;

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  bool _hasEmailInput = false;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail ?? '');
    _hasEmailInput = _emailController.text.trim().isNotEmpty;
    _emailController.addListener(_onEmailChanged);
  }

  void _onEmailChanged() {
    final nextHasInput = _emailController.text.trim().isNotEmpty;
    if (nextHasInput != _hasEmailInput) {
      setState(() => _hasEmailInput = nextHasInput);
    }
  }

  @override
  void dispose() {
    _emailController
      ..removeListener(_onEmailChanged)
      ..dispose();
    super.dispose();
  }

  void _handleSubmit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context
        .read<AuthCubit>()
        .sendPasswordResetEmail(_emailController.text.trim());
  }

  Future<void> _showSuccessDialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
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
                Container(
                  width: AppPaddings.avatarMd,
                  height: AppPaddings.avatarMd,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check,
                    color: AppColors.onPrimary,
                    size: AppPaddings.iconLg,
                  ),
                ),
                const SizedBox(height: AppPaddings.md),
                Text(
                  AppStrings.resetPasswordDialogTitle,
                  style: AppStyles.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppPaddings.xs),
                Text(
                  AppStrings.resetPasswordDialogBody,
                  style: AppStyles.bodySmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppPaddings.lg),
                AppButton(
                  label: AppStrings.okAction,
                  isCompact: true,
                  onPressed: () => Navigator.of(dialogContext).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (context.mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.forgotPasswordTitle),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(AppPaddings.dividerThickness),
          child: Divider(),
        ),
      ),
      body: BlocConsumer<AuthCubit, AuthState>(
        listener: (context, state) {
          if (state is AuthPasswordResetSent) {
            _showSuccessDialog(context);
          } else if (state is AuthError) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text(state.failure.message)),
              );
          }
        },
        builder: (context, state) {
          final isLoading = state is AuthLoading;

          return SafeArea(
            child: SingleChildScrollView(
              padding: AppPaddings.screenList,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppPaddings.maxContentWidth,
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: AppPaddings.sm),
                        Text(
                          AppStrings.forgotPasswordTitle,
                          style: AppStyles.headline,
                        ),
                        const SizedBox(height: AppPaddings.xs),
                        Text(
                          AppStrings.forgotPasswordSubtitle,
                          style: AppStyles.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppPaddings.xl),
                        AppTextField(
                          controller: _emailController,
                          label: AppStrings.emailLabel,
                          hintText: AppStrings.emailHint,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.done,
                          validator: AppValidators.validateEmail,
                          enabled: !isLoading,
                          onFieldSubmitted: (_) {
                            if (_hasEmailInput) _handleSubmit();
                          },
                        ),
                        const SizedBox(height: AppPaddings.lg),
                        AppButton(
                          label: AppStrings.resetPasswordButton,
                          isLoading: isLoading,
                          onPressed: _hasEmailInput ? _handleSubmit : null,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
