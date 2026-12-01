import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/campaign_card.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/cubit/auth_cubit.dart';
import '../../../auth/data/models/app_user.dart';
import '../../cubit/campaigns_cubit.dart';
import '../../cubit/campaigns_state.dart';
import '../../data/models/campaign.dart';
import '../../data/models/campaign_quota.dart';
import '../widgets/campaign_quota_card.dart';
import '../widgets/delete_campaign_dialog.dart';
import 'create_campaign_page.dart';

/// Kampanyacı tek ekranlı kontrol paneli: "Kampanyalarım" (Ekran 32).
///
/// Alt menüsü bulunmaz; sağ üst çıkış ikonu, aylık hak çubuğu (`X / 3`),
/// aktif kampanya kartları (+ Sil aksiyonu) ve kota dolduğunda pasif hale
/// gelen "Kampanya Oluştur" butonunu sunar.
class MyCampaignsPage extends StatefulWidget {
  const MyCampaignsPage({
    super.key,
    required this.user,
  });

  final AppUser user;

  @override
  State<MyCampaignsPage> createState() => _MyCampaignsPageState();
}

class _MyCampaignsPageState extends State<MyCampaignsPage> {
  @override
  void initState() {
    super.initState();
    context
        .read<CampaignsCubit>()
        .loadPartnerDashboard(widget.user.uid, refresh: true);
  }

  @override
  void didUpdateWidget(covariant MyCampaignsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.uid != widget.user.uid) {
      context
          .read<CampaignsCubit>()
          .loadPartnerDashboard(widget.user.uid, refresh: true);
    }
  }

  Future<void> _handleLogout() async {
    final confirmed = await ConfirmDialog.show(
      context,
      icon: Icons.logout_outlined,
      title: AppStrings.logoutConfirmTitle,
      body: AppStrings.logoutConfirmBody,
      confirmLabel: AppStrings.logout,
      isDestructive: true,
    );
    if (confirmed && mounted) {
      await context.read<AuthCubit>().signOut();
    }
  }

  Future<void> _openCreateCampaign() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CreateCampaignPage(user: widget.user),
      ),
    );
    if (created == true && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text(AppStrings.campaignCreatedSuccess)),
        );
    }
  }

  Future<void> _handleDeleteCampaign(Campaign campaign) async {
    final confirmed = await DeleteCampaignDialog.show(
      context,
      campaign: campaign,
    );
    if (!confirmed || !mounted) return;

    final cubit = context.read<CampaignsCubit>();
    final ok = await cubit.deleteCampaign(campaign.id);
    if (!mounted) return;

    final message = ok
        ? AppStrings.campaignDeletedSuccess
        : (cubit.state.failure?.message ?? AppStrings.errorGeneric);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.navMyCampaigns),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            onPressed: _handleLogout,
            tooltip: AppStrings.logout,
            icon: const Icon(Icons.logout_outlined),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(AppPaddings.dividerThickness),
          child: Divider(),
        ),
      ),
      body: SafeArea(
        child: BlocBuilder<CampaignsCubit, CampaignsState>(
          builder: (context, state) {
            if (state.isLoadingPartner && !state.hasLoadedPartner) {
              return const LoadingView();
            }

            if (state.failure != null && !state.hasLoadedPartner) {
              return ErrorView(
                message: state.failure!.message,
                onRetry: () => context
                    .read<CampaignsCubit>()
                    .loadPartnerDashboard(widget.user.uid, refresh: true),
              );
            }

            final quota = state.quota ??
                CampaignQuota.empty(
                  AppDateFormatter.formatUtcMonthKey(DateTime.now()),
                );
            final canCreate = state.hasLoadedPartner
                ? state.canCreateCampaign
                : quota.canCreate;

            return RefreshIndicator(
              onRefresh: () => context
                  .read<CampaignsCubit>()
                  .loadPartnerDashboard(widget.user.uid, refresh: true),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: AppPaddings.screenList,
                children: [
                  CampaignQuotaCard(quota: quota),
                  const SizedBox(height: AppPaddings.md),
                  AppButton(
                    label: AppStrings.emptyMyCampaignsAction,
                    leadingIcon: Icons.add,
                    onPressed: canCreate && !state.isSubmitting
                        ? _openCreateCampaign
                        : null,
                  ),
                  const SizedBox(height: AppPaddings.lg),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          AppStrings.activeCampaignsSection,
                          style: AppStyles.titleSmall,
                        ),
                      ),
                      StatusBadge(
                        label: AppStrings.activeCampaignsCount(
                          state.partnerCampaigns.length,
                        ),
                        tone: StatusBadgeTone.neutral,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppPaddings.sm),
                  if (state.partnerCampaigns.isEmpty)
                    const EmptyStateView(
                      icon: Icons.campaign_outlined,
                      title: AppStrings.emptyMyCampaignsTitle,
                      subtitle: AppStrings.emptyMyCampaignsSubtitle,
                    )
                  else
                    ...List.generate(state.partnerCampaigns.length, (index) {
                      final campaign = state.partnerCampaigns[index];
                      return Padding(
                        padding: EdgeInsets.only(
                          bottom: index == state.partnerCampaigns.length - 1
                              ? 0
                              : AppPaddings.sm,
                        ),
                        child: CampaignCard(
                          campaign: campaign,
                          trailingAction: Align(
                            alignment: Alignment.centerRight,
                            child: AppButton(
                              label: AppStrings.delete,
                              variant: AppButtonVariant.destructive,
                              isExpanded: false,
                              isCompact: true,
                              leadingIcon: Icons.delete_outline,
                              onPressed: state.isSubmitting
                                  ? null
                                  : () => _handleDeleteCampaign(campaign),
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
