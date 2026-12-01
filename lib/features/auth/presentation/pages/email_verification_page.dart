import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../../cubit/auth_cubit.dart';
import '../../cubit/auth_state.dart';

/// E-posta doğrulama ekranı (Ekran 4 — Stitch tasarımı).
///
/// Doğrulama yapılmadan uygulama içine geçişe izin vermez. 60 saniyelik tekrar
/// gönderim sayacı, spam klasörü hatırlatması ve farklı hesapla çıkış aksiyonu
/// sunar.
class EmailVerificationPage extends StatelessWidget {
  const EmailVerificationPage({
    super.key,
    required this.verificationState,
  });

  final AuthNeedsEmailVerification verificationState;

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
      body: BlocListener<AuthCubit, AuthState>(
        listener: (context, state) {
          if (state is AuthError) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text(state.failure.message)),
              );
          }
        },
        child: SafeArea(
          child: SingleChildScrollView(
            padding: AppPaddings.screenList,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppPaddings.maxContentWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: AppPaddings.xl),
                    Center(
                      child: Container(
                        width: AppPaddings.avatarLg,
                        height: AppPaddings.avatarLg,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceLow,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.border,
                            width: AppPaddings.borderWidth,
                          ),
                        ),
                        child: const Icon(
                          Icons.mail_outline,
                          size: AppPaddings.iconLg,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppPaddings.lg),
                    Text(
                      AppStrings.verifyEmailHeading,
                      style: AppStyles.headline,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppPaddings.sm),
                    Text(
                      AppStrings.verifyEmailSentTo(
                        verificationState.user.email,
                      ),
                      style: AppStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppPaddings.lg),
                    Container(
                      padding: AppPaddings.card,
                      decoration: AppStyles.infoBannerDecoration,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.info_outline,
                            size: AppPaddings.iconSm,
                            color: AppColors.textPrimary,
                          ),
                          const SizedBox(width: AppPaddings.sm),
                          Expanded(
                            child: Text(
                              AppStrings.emailVerificationSpamNote,
                              style: AppStyles.bodySmall.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (verificationState.isEmailNotVerifiedYet) ...[
                      const SizedBox(height: AppPaddings.sm),
                      Container(
                        padding: AppPaddings.cardCompact,
                        decoration: BoxDecoration(
                          color: AppColors.errorSurface,
                          borderRadius: AppPaddings.borderRadiusMd,
                          border: Border.all(
                            color: AppColors.error,
                            width: AppPaddings.borderWidth,
                          ),
                        ),
                        child: Text(
                          AppStrings.emailNotVerifiedYetMessage,
                          style: AppStyles.error,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppPaddings.xl),
                    AppButton(
                      label: AppStrings.checkVerificationStatus,
                      onPressed: () =>
                          context.read<AuthCubit>().checkEmailVerification(),
                    ),
                    const SizedBox(height: AppPaddings.sm),
                    AppButton(
                      label: verificationState.canResend
                          ? AppStrings.resendVerificationEmail
                          : AppStrings.resendVerificationCountdown(
                              verificationState.cooldownSeconds,
                            ),
                      variant: AppButtonVariant.secondary,
                      onPressed: verificationState.canResend
                          ? () =>
                              context.read<AuthCubit>().resendVerificationEmail()
                          : null,
                    ),
                    const SizedBox(height: AppPaddings.lg),
                    AppButton(
                      label: AppStrings.signInWithDifferentAccount,
                      variant: AppButtonVariant.ghost,
                      onPressed: () => context.read<AuthCubit>().signOut(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
