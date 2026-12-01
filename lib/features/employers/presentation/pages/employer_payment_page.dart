import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/subscription_plans.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/profile_card.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/cubit/auth_cubit.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../profile/cubit/profile_cubit.dart';
import '../../../profile/cubit/profile_state.dart';
import '../widgets/subscription_plans_sheet.dart';

/// İş veren abonelik ödeme ekranı (Ekran 19 — Stitch "Ödeme" & "Abonelik Başarılı").
///
/// v1 (MVP) kapsamında gerçek mağaza ödemesi yerine `ProfileCubit` üzerinden
/// `MockPaymentService` ile abonelik anında aktifleştirilir ve başarı görünümü
/// gösterilir.
class EmployerPaymentPage extends StatefulWidget {
  const EmployerPaymentPage({
    super.key,
    required this.user,
    required this.plan,
  });

  final AppUser user;
  final SubscriptionPlan plan;

  @override
  State<EmployerPaymentPage> createState() => _EmployerPaymentPageState();
}

class _EmployerPaymentPageState extends State<EmployerPaymentPage> {
  bool _isSuccess = false;

  @override
  void initState() {
    super.initState();
    final profileState = context.read<ProfileCubit>().state;
    if (profileState is ProfileInitial) {
      context.read<ProfileCubit>().loadProfile(widget.user.uid);
    }
  }

  Future<void> _handleSubscribe() async {
    final profileCubit = context.read<ProfileCubit>();
    final authCubit = context.read<AuthCubit>();

    final activated = await profileCubit.purchaseSubscription(
      uid: widget.user.uid,
      plan: widget.plan,
    );
    if (!activated || !mounted) return;

    final current = profileCubit.state;
    if (current is ProfileLoaded) {
      await authCubit.refreshUserProfile(updatedUser: current.user);
      profileCubit.clearTransientStatus();
    }

    if (mounted) {
      setState(() => _isSuccess = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isSuccess) {
      return _SubscriptionSuccessScreen(plan: widget.plan);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.paymentTitle),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(AppPaddings.dividerThickness),
          child: Divider(),
        ),
      ),
      body: BlocConsumer<ProfileCubit, ProfileState>(
        listener: (context, state) {
          if (state is ProfileLoaded && state.failure != null) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text(state.failure!.message)),
              );
            context.read<ProfileCubit>().clearTransientStatus();
          } else if (state is ProfileError) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text(state.failure.message)),
              );
          }
        },
        builder: (context, state) {
          final isSubmitting = state is ProfileLoaded && state.isUpdating;

          return SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: AppPaddings.screenList,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ProfileCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    AppStrings.selectedPlanLabel,
                                    style: AppStyles.bodySmall,
                                  ),
                                  StatusBadge(
                                    label: AppStrings.subscriptionDurationDays(
                                      widget.plan.durationDays,
                                    ),
                                    tone: StatusBadgeTone.neutral,
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppPaddings.xs),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      widget.plan.name,
                                      style: AppStyles.titleLarge,
                                    ),
                                  ),
                                  const SizedBox(width: AppPaddings.sm),
                                  Text(
                                    widget.plan.priceText,
                                    style: AppStyles.titleMedium,
                                  ),
                                ],
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(
                                  vertical: AppPaddings.md,
                                ),
                                child: Divider(),
                              ),
                              ...widget.plan.features.map(
                                (feature) => Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppPaddings.xs,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        Icons.check,
                                        size: AppPaddings.iconSm,
                                        color: AppColors.textPrimary,
                                      ),
                                      const SizedBox(width: AppPaddings.xs),
                                      Expanded(
                                        child: Text(
                                          feature,
                                          style: AppStyles.bodyMedium,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppPaddings.md),
                        ProfileCard(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                AppStrings.totalLabel,
                                style: AppStyles.bodyLarge.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              Text(
                                widget.plan.priceText,
                                style: AppStyles.titleMedium,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppPaddings.md),
                        Container(
                          padding: AppPaddings.card,
                          decoration: AppStyles.infoBannerDecoration,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.lock_outline,
                                size: AppPaddings.iconMenu,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: AppPaddings.sm),
                              Expanded(
                                child: Text(
                                  AppStrings.mockPaymentNotice,
                                  style: AppStyles.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: AppPaddings.screen,
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(
                      top: BorderSide(
                        color: AppColors.border,
                        width: AppPaddings.borderWidth,
                      ),
                    ),
                  ),
                  child: AppButton(
                    label: AppStrings.subscribeButton,
                    isLoading: isSubmitting,
                    onPressed: _handleSubscribe,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SubscriptionSuccessScreen extends StatelessWidget {
  const _SubscriptionSuccessScreen({required this.plan});

  final SubscriptionPlan plan;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(EmployerSubscriptionOutcome.subscribed);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text(AppStrings.appName),
          centerTitle: true,
          leading: IconButton(
            onPressed: () => Navigator.of(context)
                .pop(EmployerSubscriptionOutcome.subscribed),
            icon: const Icon(Icons.arrow_back),
          ),
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(AppPaddings.dividerThickness),
            child: Divider(),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: Padding(
                    padding: AppPaddings.allXl,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(begin: 0.4, end: 1.0),
                          duration: const Duration(milliseconds: 420),
                          curve: Curves.easeOutBack,
                          builder: (context, scale, child) {
                            return Transform.scale(
                              scale: scale,
                              child: Opacity(
                                opacity: scale.clamp(0.0, 1.0),
                                child: child,
                              ),
                            );
                          },
                          child: Container(
                            width: AppPaddings.avatarLg + AppPaddings.md,
                            height: AppPaddings.avatarLg + AppPaddings.md,
                            decoration: const BoxDecoration(
                              color: AppColors.surfaceLow,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Container(
                              width: AppPaddings.avatarLg,
                              height: AppPaddings.avatarLg,
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.check,
                                color: AppColors.onPrimary,
                                size: AppPaddings.iconXl,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppPaddings.lg),
                        Text(
                          AppStrings.subscriptionActiveTitle,
                          style: AppStyles.headline,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppPaddings.xs),
                        Text(
                          AppStrings.subscriptionActiveSubtitle,
                          style: AppStyles.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppPaddings.xl),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.only(top: AppPaddings.md),
                          decoration: const BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                color: AppColors.border,
                                width: AppPaddings.borderWidth,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                AppStrings.subscriptionPlanLabel,
                                style: AppStyles.labelMedium,
                              ),
                              Text(plan.name, style: AppStyles.titleSmall),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Container(
                padding: AppPaddings.screen,
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(
                    top: BorderSide(
                      color: AppColors.border,
                      width: AppPaddings.borderWidth,
                    ),
                  ),
                ),
                child: AppButton(
                  label: AppStrings.postJobButton,
                  onPressed: () => Navigator.of(context)
                      .pop(EmployerSubscriptionOutcome.openCreateJob),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
