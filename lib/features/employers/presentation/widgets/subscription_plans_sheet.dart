import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/subscription_plans.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/cubit/auth_cubit.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../profile/cubit/profile_cubit.dart';
import '../../../profile/cubit/profile_state.dart';
import '../pages/employer_payment_page.dart';

/// Abonelik akışı sonucunda dönülen kullanıcı eylemi.
enum EmployerSubscriptionOutcome {
  subscribed,
  openCreateJob,
}

/// İş veren abonelik planları alt penceresi (Ekran 18 — Stitch "Paketini Seç" tasarımı).
///
/// Abonesiz girişte ve abonesiz "İlan Ver" / "Paketleri Gör" aksiyonlarında
/// açılır; [SubscriptionPlans.all] planlarını kartlar halinde sunar ve seçilen
/// planla [EmployerPaymentPage] ekranına yönlendirir.
class SubscriptionPlansSheet extends StatelessWidget {
  const SubscriptionPlansSheet({
    super.key,
    required this.user,
    required this.plans,
  });

  final AppUser user;
  final List<SubscriptionPlan> plans;

  /// Abonelik planları popup'ını açar; ödeme tamamlanırsa sonucu döner.
  static Future<EmployerSubscriptionOutcome?> show(
    BuildContext context, {
    required AppUser user,
  }) {
    final profileCubit = context.read<ProfileCubit>();
    final authCubit = context.read<AuthCubit>();
    final profileState = profileCubit.state;
    final plans = profileState is ProfileLoaded && profileState.plans.isNotEmpty
        ? profileState.plans
        : SubscriptionPlans.all;

    return showModalBottomSheet<EmployerSubscriptionOutcome>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: AppPaddings.bottomSheetRadius,
      ),
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider<ProfileCubit>.value(value: profileCubit),
          BlocProvider<AuthCubit>.value(value: authCubit),
        ],
        child: SubscriptionPlansSheet(user: user, plans: plans),
      ),
    );
  }

  Future<void> _selectPlan(BuildContext context, SubscriptionPlan plan) async {
    final profileCubit = context.read<ProfileCubit>();
    final authCubit = context.read<AuthCubit>();

    final outcome = await Navigator.of(context).push<EmployerSubscriptionOutcome>(
      MaterialPageRoute<EmployerSubscriptionOutcome>(
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider<ProfileCubit>.value(value: profileCubit),
            BlocProvider<AuthCubit>.value(value: authCubit),
          ],
          child: EmployerPaymentPage(user: user, plan: plan),
        ),
      ),
    );

    if (outcome != null && context.mounted) {
      Navigator.of(context).pop(outcome);
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.88;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppPaddings.lg,
                AppPaddings.sm,
                AppPaddings.sm,
                AppPaddings.sm,
              ),
              child: Column(
                children: [
                  Container(
                    width: AppPaddings.handleBarWidth,
                    height: AppPaddings.handleBarHeight,
                    decoration: const BoxDecoration(
                      color: AppColors.border,
                      borderRadius: AppPaddings.borderRadiusFull,
                    ),
                  ),
                  const SizedBox(height: AppPaddings.sm),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppStrings.selectPlanHeading,
                              style: AppStyles.headline,
                            ),
                            const SizedBox(height: AppPaddings.xxs),
                            Text(
                              AppStrings.subscriptionRequiredForJobs,
                              style: AppStyles.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        tooltip: AppStrings.close,
                        icon: const Icon(
                          Icons.close,
                          size: AppPaddings.iconMd,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: AppPaddings.screenList,
                itemCount: plans.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppPaddings.md),
                itemBuilder: (context, index) {
                  final plan = plans[index];
                  return _SubscriptionPlanCard(
                    plan: plan,
                    onSelect: () => _selectPlan(context, plan),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubscriptionPlanCard extends StatelessWidget {
  const _SubscriptionPlanCard({
    required this.plan,
    required this.onSelect,
  });

  final SubscriptionPlan plan;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppPaddings.card,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppPaddings.borderRadiusLg,
        border: Border.all(
          color: plan.isRecommended ? AppColors.primary : AppColors.border,
          width: plan.isRecommended
              ? AppPaddings.borderWidthSelected
              : AppPaddings.borderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(plan.name, style: AppStyles.titleMedium),
                    const SizedBox(height: AppPaddings.xxs),
                    Text(plan.tagline, style: AppStyles.bodySmall),
                  ],
                ),
              ),
              if (plan.isRecommended) ...[
                const SizedBox(width: AppPaddings.xs),
                const StatusBadge(
                  label: AppStrings.popularBadge,
                  tone: StatusBadgeTone.solidDark,
                ),
              ],
            ],
          ),
          const SizedBox(height: AppPaddings.md),
          Text(
            plan.priceText,
            style: AppStyles.headline,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppPaddings.sm),
            child: Divider(),
          ),
          ...plan.features.map(
            (feature) => Padding(
              padding: const EdgeInsets.only(bottom: AppPaddings.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: AppPaddings.xxs - 2),
                    child: Icon(
                      Icons.check,
                      size: AppPaddings.iconSm,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: AppPaddings.xs),
                  Expanded(
                    child: Text(feature, style: AppStyles.bodyMedium),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppPaddings.sm),
          AppButton(
            label: AppStrings.selectPlanButton,
            variant: plan.isRecommended
                ? AppButtonVariant.primary
                : AppButtonVariant.secondary,
            onPressed: onSelect,
          ),
        ],
      ),
    );
  }
}
