import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/applications/cubit/applications_cubit.dart';
import '../../features/auth/cubit/auth_cubit.dart';
import '../../features/auth/cubit/auth_state.dart';
import '../../features/auth/presentation/pages/email_verification_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/campaigns/cubit/campaigns_cubit.dart';
import '../../features/campaigns/presentation/pages/my_campaigns_page.dart';
import '../../features/cv/cubit/cv_cubit.dart';
import '../../features/daily_jobs/cubit/daily_jobs_cubit.dart';
import '../../features/employers/cubit/employers_cubit.dart';
import '../../features/jobs/cubit/jobs_cubit.dart';
import '../../features/notifications/cubit/notifications_cubit.dart';
import '../../features/professions/presentation/pages/profession_selection_page.dart';
import '../../features/profile/cubit/profile_cubit.dart';
import '../../features/settings/cubit/settings_cubit.dart';
import '../widgets/loading_view.dart';
import 'employer_shell.dart';
import 'job_seeker_shell.dart';

/// `AuthCubit` durumuna göre uygulama kök ekranını otomatik yönlendiren router.
///
/// Desteklenen akışlar:
/// - `unauthenticated` / `passwordResetSent` -> [LoginPage]
/// - `needsEmailVerification` -> [EmailVerificationPage]
/// - `needsProfessionSetup` -> [ProfessionSelectionPage] (onboarding)
/// - `jobSeeker` -> [JobSeekerShell] (5 sekmeli `IndexedStack`)
/// - `employer` -> [EmployerShell] (5 sekmeli `IndexedStack`)
/// - `campaignPartner` -> [MyCampaignsPage] (alt menüsüz tek ekran)
///
/// Çıkış yapıldığında veya farklı bir kullanıcı hesabına geçildiğinde
/// kullanıcıya bağlı Cubit durumlarını sıfırlar. Giriş/kayıt sırasında yayılan
/// geçici [AuthLoading] ve [AuthError] durumlarında son kararlı ekranı koruyarak
/// form girdilerinin sıfırlanmasını önler.
class AppRouter extends StatefulWidget {
  const AppRouter({super.key});

  @override
  State<AppRouter> createState() => _AppRouterState();
}

class _AppRouterState extends State<AppRouter> {
  AuthState? _lastStableState;
  String? _lastAuthenticatedUid;

  String? _extractUid(AuthState state) {
    return switch (state) {
      AuthNeedsEmailVerification() => state.user.uid,
      AuthNeedsProfessionSetup() => state.user.uid,
      AuthAuthenticatedJobSeeker() => state.user.uid,
      AuthAuthenticatedEmployer() => state.user.uid,
      AuthAuthenticatedCampaignPartner() => state.user.uid,
      _ => null,
    };
  }

  void _resetUserScopedCubits(BuildContext context) {
    context.read<JobsCubit>().reset(clearLocalCache: true);
    context.read<DailyJobsCubit>().reset(clearLocalCache: true);
    context.read<ApplicationsCubit>().reset();
    context.read<NotificationsCubit>().reset();
    context.read<CampaignsCubit>().reset();
    context.read<EmployersCubit>().reset();
    context.read<ProfileCubit>().reset();
    context.read<CvCubit>().reset();
    context.read<SettingsCubit>().reset();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state is AuthUnauthenticated) {
          if (_lastAuthenticatedUid != null) {
            _lastAuthenticatedUid = null;
            _resetUserScopedCubits(context);
          }
          return;
        }

        final nextUid = _extractUid(state);
        if (nextUid != null) {
          if (_lastAuthenticatedUid != null &&
              _lastAuthenticatedUid != nextUid) {
            _resetUserScopedCubits(context);
          }
          _lastAuthenticatedUid = nextUid;
        }
      },
      builder: (context, state) {
        if (state is! AuthInitial &&
            state is! AuthLoading &&
            state is! AuthError) {
          _lastStableState = state;
        }
        return _resolveScreen(state);
      },
    );
  }

  Widget _resolveScreen(AuthState state) {
    if (state is AuthError) {
      final fallback = state.previousState ?? _lastStableState;
      if (fallback != null && fallback is! AuthError) {
        return _resolveScreen(fallback);
      }
      return const LoginPage();
    }

    if (state is AuthLoading && _lastStableState != null) {
      return _resolveScreen(_lastStableState!);
    }

    return switch (state) {
      AuthInitial() => const Scaffold(body: LoadingView()),
      AuthLoading() => const Scaffold(body: LoadingView()),
      AuthUnauthenticated() => const LoginPage(),
      AuthPasswordResetSent() => const LoginPage(),
      AuthNeedsEmailVerification() => EmailVerificationPage(
          verificationState: state,
        ),
      AuthNeedsProfessionSetup() => ProfessionSelectionPage(
          key: ValueKey('onboarding_professions_${state.user.uid}'),
          uid: state.user.uid,
          initialProfessions: state.user.professions,
          initialSubProfessions: state.user.subProfessions,
          isOnboarding: true,
        ),
      AuthAuthenticatedJobSeeker() => JobSeekerShell(
          key: ValueKey('job_seeker_shell_${state.user.uid}'),
          user: state.user,
        ),
      AuthAuthenticatedEmployer() => EmployerShell(
          key: ValueKey('employer_shell_${state.user.uid}'),
          user: state.user,
        ),
      AuthAuthenticatedCampaignPartner() => MyCampaignsPage(
          key: ValueKey('campaign_partner_shell_${state.user.uid}'),
          user: state.user,
        ),
      AuthError() => const LoginPage(),
    };
  }
}
