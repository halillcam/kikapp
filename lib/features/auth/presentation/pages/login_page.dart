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
import '../../data/models/user_role.dart';
import '../widgets/social_auth_section.dart';
import 'forgot_password_page.dart';
import 'register_page.dart';

/// Giriş ekranı (Ekran 2 — Stitch "Giriş Yap" tasarımı).
///
/// İş arayan, iş veren ve kampanyacı rolleri aynı giriş ekranından
/// e-posta + şifre ile giriş yapar; iş arayan ve iş veren Google/Apple ile
/// de devam edebilir.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleSignIn() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<AuthCubit>().signInWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.appName, style: AppStyles.titleLarge),
        centerTitle: true,
        automaticallyImplyLeading: false,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(AppPaddings.dividerThickness),
          child: Divider(),
        ),
      ),
      body: BlocConsumer<AuthCubit, AuthState>(
        listener: (context, state) {
          if (state is AuthError) {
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
                          AppStrings.loginHeading,
                          style: AppStyles.headline,
                        ),
                        const SizedBox(height: AppPaddings.xxs),
                        Text(
                          AppStrings.loginSubtitle,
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
                          textInputAction: TextInputAction.next,
                          validator: AppValidators.validateEmail,
                          enabled: !isLoading,
                        ),
                        const SizedBox(height: AppPaddings.md),
                        AppTextField(
                          controller: _passwordController,
                          label: AppStrings.passwordLabel,
                          hintText: AppStrings.passwordHint,
                          obscureText: true,
                          textInputAction: TextInputAction.done,
                          validator: (value) => AppValidators.validateRequired(
                            value,
                            fieldName: AppStrings.passwordLabel,
                          ),
                          enabled: !isLoading,
                          onFieldSubmitted: (_) => _handleSignIn(),
                        ),
                        const SizedBox(height: AppPaddings.xs),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: isLoading
                                ? null
                                : () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) =>
                                            const ForgotPasswordPage(),
                                      ),
                                    );
                                  },
                            child: Text(
                              AppStrings.forgotPasswordTitle,
                              style: AppStyles.labelLarge,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppPaddings.md),
                        AppButton(
                          label: AppStrings.loginTitle,
                          isLoading: isLoading,
                          onPressed: _handleSignIn,
                        ),
                        const SizedBox(height: AppPaddings.lg),
                        SocialAuthSection(
                          isLoading: isLoading,
                          onGooglePressed: () =>
                              context.read<AuthCubit>().signInWithGoogle(
                                    selectedRole: UserRole.jobSeeker,
                                  ),
                          onApplePressed: () =>
                              context.read<AuthCubit>().signInWithApple(
                                    selectedRole: UserRole.jobSeeker,
                                  ),
                        ),
                        const SizedBox(height: AppPaddings.lg),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              AppStrings.dontHaveAccount,
                              style: AppStyles.bodySmall,
                            ),
                            TextButton(
                              onPressed: isLoading
                                  ? null
                                  : () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) => const RegisterPage(),
                                        ),
                                      );
                                    },
                              child: Text(
                                AppStrings.registerTitle,
                                style: AppStyles.link,
                              ),
                            ),
                          ],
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
