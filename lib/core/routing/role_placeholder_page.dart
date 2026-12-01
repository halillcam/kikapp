import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/auth/cubit/auth_cubit.dart';
import '../../features/auth/data/models/app_user.dart';
import '../constants/paddings.dart';
import '../constants/strings.dart';
import '../constants/styles.dart';
import '../widgets/app_button.dart';
import '../widgets/initials_avatar.dart';
import '../widgets/profile_card.dart';

/// İş Veren ve Kampanyacı rolleri için Faz 5 öncesi yer tutucu ekran.
///
/// Faz 4 kapsamı yalnızca Auth, İş Arayan ve Ortak ekranları içerdiğinden,
/// İş Veren (18-23, 26-27, 29) ve Kampanyacı (32-34) ekranları Faz 5'te bu
/// yer tutucunun yerini alacaktır.
class RolePlaceholderPage extends StatelessWidget {
  const RolePlaceholderPage({
    super.key,
    required this.user,
    required this.title,
    required this.subtitle,
  });

  factory RolePlaceholderPage.employer({
    Key? key,
    required AppUser user,
  }) {
    return RolePlaceholderPage(
      key: key,
      user: user,
      title: AppStrings.employerPlaceholderTitle,
      subtitle: AppStrings.employerPlaceholderSubtitle,
    );
  }

  factory RolePlaceholderPage.campaignPartner({
    Key? key,
    required AppUser user,
  }) {
    return RolePlaceholderPage(
      key: key,
      user: user,
      title: AppStrings.campaignPartnerPlaceholderTitle,
      subtitle: AppStrings.campaignPartnerPlaceholderSubtitle,
    );
  }

  final AppUser user;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final displayTitle = user.companyTitle ??
        user.companyName ??
        (user.hasFullName ? user.fullName : user.email);

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        automaticallyImplyLeading: false,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(AppPaddings.dividerThickness),
          child: Divider(),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: AppPaddings.screen,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppPaddings.maxContentWidth,
              ),
              child: ProfileCard(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InitialsAvatar(
                      name: displayTitle,
                      size: AppPaddings.avatarLg,
                    ),
                    const SizedBox(height: AppPaddings.md),
                    Text(
                      displayTitle,
                      style: AppStyles.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppPaddings.xxs),
                    Text(
                      user.email,
                      style: AppStyles.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppPaddings.md),
                    const Divider(),
                    const SizedBox(height: AppPaddings.md),
                    Text(
                      subtitle,
                      style: AppStyles.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppPaddings.lg),
                    AppButton(
                      label: AppStrings.logout,
                      variant: AppButtonVariant.secondary,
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
