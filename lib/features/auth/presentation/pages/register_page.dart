import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/widgets/segmented_tab_bar.dart';
import '../../cubit/auth_cubit.dart';
import '../../cubit/auth_state.dart';
import '../../data/models/user_role.dart';
import '../widgets/register_employer_form.dart';
import '../widgets/register_job_seeker_form.dart';
import '../widgets/social_auth_section.dart';

/// Kayıt ekranı (Ekran 1 — Stitch "İş Arayan / İş Veren Kayıt" tasarımı).
///
/// Üstte 2 sekme (`İş Arayan` / `İş Veren`) sunar; seçilen sekmeye göre
/// kullanıcı rolü atanır, altta Google ve Apple ile devam etme seçenekleri
/// bulunur.
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  int _selectedTabIndex = 0;
  bool _jobSeekerConsentAccepted = false;

  UserRole get _selectedRole =>
      _selectedTabIndex == 0 ? UserRole.jobSeeker : UserRole.employer;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.appName, style: AppStyles.titleLarge),
        centerTitle: true,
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
          } else if (state is AuthNeedsEmailVerification ||
              state is AuthNeedsProfessionSetup ||
              state is AuthAuthenticated) {
            Navigator.of(context).popUntil((route) => route.isFirst);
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        AppStrings.registerHeading,
                        style: AppStyles.headline,
                      ),
                      const SizedBox(height: AppPaddings.xxs),
                      Text(
                        _selectedTabIndex == 0
                            ? AppStrings.registerSubtitle
                            : AppStrings.registerEmployerSubtitle,
                        style: AppStyles.bodyMedium.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppPaddings.lg),
                      SegmentedTabBar(
                        tabs: const [
                          AppStrings.roleJobSeeker,
                          AppStrings.roleEmployer,
                        ],
                        selectedIndex: _selectedTabIndex,
                        onChanged: (index) {
                          if (isLoading) return;
                          setState(() => _selectedTabIndex = index);
                        },
                      ),
                      const SizedBox(height: AppPaddings.lg),
                      if (_selectedTabIndex == 0)
                        RegisterJobSeekerForm(
                          consentAccepted: _jobSeekerConsentAccepted,
                          onConsentChanged: (accepted) => setState(
                            () => _jobSeekerConsentAccepted = accepted,
                          ),
                          isLoading: isLoading,
                          onSubmit: ({
                            required fullName,
                            required phone,
                            required email,
                            required password,
                            required consentAccepted,
                          }) {
                            context.read<AuthCubit>().registerJobSeeker(
                                  fullName: fullName,
                                  phone: phone,
                                  email: email,
                                  password: password,
                                  consentAccepted: consentAccepted,
                                );
                          },
                        )
                      else
                        RegisterEmployerForm(
                          isLoading: isLoading,
                          onSubmit: ({
                            required fullName,
                            required companyTitle,
                            required contactInfo,
                            required email,
                            required password,
                          }) {
                            context.read<AuthCubit>().registerEmployer(
                                  fullName: fullName,
                                  companyTitle: companyTitle,
                                  contactInfo: contactInfo,
                                  email: email,
                                  password: password,
                                );
                          },
                        ),
                      const SizedBox(height: AppPaddings.lg),
                      SocialAuthSection(
                        isLoading: isLoading,
                        onGooglePressed: () =>
                            context.read<AuthCubit>().signInWithGoogle(
                                  selectedRole: _selectedRole,
                                  consentAccepted: _selectedTabIndex == 0
                                      ? _jobSeekerConsentAccepted
                                      : false,
                                ),
                        onApplePressed: () =>
                            context.read<AuthCubit>().signInWithApple(
                                  selectedRole: _selectedRole,
                                  consentAccepted: _selectedTabIndex == 0
                                      ? _jobSeekerConsentAccepted
                                      : false,
                                ),
                      ),
                      const SizedBox(height: AppPaddings.lg),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            AppStrings.alreadyHaveAccount,
                            style: AppStyles.bodySmall,
                          ),
                          TextButton(
                            onPressed: isLoading
                                ? null
                                : () => Navigator.of(context).pop(),
                            child: Text(
                              AppStrings.loginTitle,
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
          );
        },
      ),
    );
  }
}
