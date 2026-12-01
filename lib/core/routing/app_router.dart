import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/auth/cubit/auth_cubit.dart';
import '../../features/auth/cubit/auth_state.dart';
import '../../features/auth/presentation/pages/email_verification_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/professions/presentation/pages/profession_selection_page.dart';
import '../widgets/loading_view.dart';
import 'job_seeker_shell.dart';
import 'role_placeholder_page.dart';

/// `AuthCubit` durumuna göre uygulama kök ekranını otomatik yönlendiren router.
///
/// Desteklenen akışlar:
/// - `unauthenticated` / `passwordResetSent` -> [LoginPage]
/// - `needsEmailVerification` -> [EmailVerificationPage]
/// - `needsProfessionSetup` -> [ProfessionSelectionPage] (onboarding)
/// - `jobSeeker` -> [JobSeekerShell] (5 sekmeli `IndexedStack`)
/// - `employer` -> [RolePlaceholderPage.employer] (Faz 5'te dolacak)
/// - `campaignPartner` -> [RolePlaceholderPage.campaignPartner] (Faz 5'te dolacak)
///
/// Giriş/kayıt sırasında yayılan geçici [AuthLoading] ve [AuthError] durumlarında
/// son kararlı ekranı koruyarak form girdilerinin sıfırlanmasını önler.
class AppRouter extends StatefulWidget {
  const AppRouter({super.key});

  @override
  State<AppRouter> createState() => _AppRouterState();
}

class _AppRouterState extends State<AppRouter> {
  AuthState? _lastStableState;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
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
      AuthAuthenticatedEmployer() => RolePlaceholderPage.employer(
          key: ValueKey('employer_shell_${state.user.uid}'),
          user: state.user,
        ),
      AuthAuthenticatedCampaignPartner() => RolePlaceholderPage.campaignPartner(
          key: ValueKey('campaign_partner_shell_${state.user.uid}'),
          user: state.user,
        ),
      AuthError() => const LoginPage(),
    };
  }
}
