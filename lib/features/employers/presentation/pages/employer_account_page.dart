import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/subscription_plans.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/account_security_card.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/initials_avatar.dart';
import '../../../../core/widgets/profile_card.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../profile/cubit/profile_cubit.dart';
import '../../../profile/cubit/profile_state.dart';
import '../../../profile/presentation/pages/update_user_info_page.dart';
import '../../../settings/presentation/pages/settings_page.dart';
import '../widgets/subscription_plans_sheet.dart';

/// İş Veren Hesap ekranı (Ekran 26).
///
/// Baş harfli avatar, firma bilgileri kartı (Madde 17 iş veren düzenleme
/// akışına yönlendirir), aktif/pasif abonelik kartı, hesap güvenliği kartı
/// ve sağ üstte Ayarlar (iş veren için gizlilik bölümü hariç) ikonunu içerir.
class EmployerAccountPage extends StatefulWidget {
  const EmployerAccountPage({
    super.key,
    required this.user,
    this.onOpenCreateJob,
  });

  final AppUser user;
  final VoidCallback? onOpenCreateJob;

  @override
  State<EmployerAccountPage> createState() => _EmployerAccountPageState();
}

class _EmployerAccountPageState extends State<EmployerAccountPage> {
  @override
  void initState() {
    super.initState();
    final profileState = context.read<ProfileCubit>().state;
    if (profileState is ProfileInitial) {
      context.read<ProfileCubit>().loadProfile(widget.user.uid);
    }
  }

  Future<void> _openUpdateCompanyInfo() async {
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => UpdateUserInfoPage(user: widget.user),
      ),
    );
  }

  Future<void> _openSubscriptionPlans() async {
    final outcome = await SubscriptionPlansSheet.show(
      context,
      user: widget.user,
    );
    if (outcome == EmployerSubscriptionOutcome.openCreateJob && mounted) {
      widget.onOpenCreateJob?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final companyTitle = (user.companyTitle ?? '').trim();
    final contactInfo = (user.contactInfo ?? '').trim();
    final headerTitle = companyTitle.isNotEmpty
        ? companyTitle
        : (user.hasFullName ? user.fullName : AppStrings.notAdded);
    final activePlan = SubscriptionPlans.findById(user.subscriptionPlan);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.navAccount),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => SettingsPage(uid: user.uid),
                ),
              );
            },
            tooltip: AppStrings.settingsTitle,
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(AppPaddings.dividerThickness),
          child: Divider(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppPaddings.screenList,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ProfileCard(
                child: Column(
                  children: [
                    InitialsAvatar(
                      name: headerTitle,
                      size: AppPaddings.avatarLg,
                    ),
                    const SizedBox(height: AppPaddings.sm),
                    Text(
                      headerTitle,
                      style: AppStyles.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    if (user.email.isNotEmpty) ...[
                      const SizedBox(height: AppPaddings.xxs),
                      Text(
                        user.email,
                        style: AppStyles.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: AppPaddings.sm),
                    const StatusBadge(
                      label: AppStrings.roleEmployer,
                      tone: StatusBadgeTone.neutral,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppPaddings.lg),
              ProfileCard(
                title: AppStrings.companyInfoCardTitle,
                actionLabel: AppStrings.update,
                onAction: _openUpdateCompanyInfo,
                child: Column(
                  children: [
                    ProfileInfoRow(
                      label: AppStrings.companyTitleLabel,
                      value: companyTitle.isNotEmpty
                          ? companyTitle
                          : AppStrings.notAdded,
                      isMutedValue: companyTitle.isEmpty,
                    ),
                    const SizedBox(height: AppPaddings.sm),
                    ProfileInfoRow(
                      label: AppStrings.authorizedPersonLabel,
                      value:
                          user.hasFullName ? user.fullName : AppStrings.notAdded,
                      isMutedValue: !user.hasFullName,
                    ),
                    const SizedBox(height: AppPaddings.sm),
                    ProfileInfoRow(
                      label: AppStrings.contactInfoLabel,
                      value: contactInfo.isNotEmpty
                          ? contactInfo
                          : AppStrings.notAdded,
                      isMutedValue: contactInfo.isEmpty,
                    ),
                    const SizedBox(height: AppPaddings.sm),
                    ProfileInfoRow(
                      label: AppStrings.emailLabel,
                      value: user.email,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppPaddings.lg),
              ProfileCard(
                title: AppStrings.subscriptionCardTitle,
                child: user.hasActiveSubscription
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  activePlan?.name ??
                                      (user.subscriptionPlan ??
                                          AppStrings.subscriptionCardTitle),
                                  style: AppStyles.titleMedium,
                                ),
                              ),
                              const StatusBadge(
                                label: AppStrings.subscriptionActiveBadge,
                                tone: StatusBadgeTone.solidDark,
                                icon: Icons.check,
                              ),
                            ],
                          ),
                          if (activePlan != null) ...[
                            const SizedBox(height: AppPaddings.xs),
                            Text(
                              AppStrings.subscriptionMonthlyLimitLabel(
                                activePlan.monthlyJobLimit,
                              ),
                              style: AppStyles.bodySmall,
                            ),
                          ],
                          if (user.subscriptionEnd != null) ...[
                            const SizedBox(height: AppPaddings.xs),
                            Text(
                              '${AppStrings.subscriptionRenewalPrefix} ${AppDateFormatter.formatDate(user.subscriptionEnd!)}',
                              style: AppStyles.labelMedium.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                          const SizedBox(height: AppPaddings.md),
                          AppButton(
                            label: AppStrings.managePlanButton,
                            variant: AppButtonVariant.secondary,
                            isCompact: true,
                            onPressed: _openSubscriptionPlans,
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            AppStrings.noActiveSubscription,
                            style: AppStyles.titleSmall,
                          ),
                          const SizedBox(height: AppPaddings.xxs),
                          Text(
                            AppStrings.subscriptionRequiredForJobs,
                            style: AppStyles.bodySmall,
                          ),
                          const SizedBox(height: AppPaddings.md),
                          AppButton(
                            label: AppStrings.viewPlansButton,
                            isCompact: true,
                            onPressed: _openSubscriptionPlans,
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: AppPaddings.lg),
              AccountSecurityCard(email: user.email),
            ],
          ),
        ),
      ),
    );
  }
}
