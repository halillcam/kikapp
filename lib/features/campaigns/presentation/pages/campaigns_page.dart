import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/widgets/campaign_card.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../cubit/campaigns_cubit.dart';
import '../../cubit/campaigns_state.dart';

/// Kampanyalar listesi ekranı (Ekran 31 — Stitch "Kampanyalar" tasarımı).
///
/// Hem iş arayan hem iş veren alt menüsünde yer alır. v1 kapsamında detay
/// ekranı ve QR yoktur; üstte ödeme sırasında uygulamayı gösterme bilgi bandı
/// ve altında bitişi yaklaşana göre sıralı kampanya kartları listelenir.
class CampaignsPage extends StatefulWidget {
  const CampaignsPage({super.key});

  @override
  State<CampaignsPage> createState() => _CampaignsPageState();
}

class _CampaignsPageState extends State<CampaignsPage> {
  @override
  void initState() {
    super.initState();
    context.read<CampaignsCubit>().loadActiveCampaigns();
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AppStrings.campaignsTitle, style: AppStyles.headline),
        const SizedBox(height: AppPaddings.xxs),
        Text(
          AppStrings.campaignsSubtitle,
          style: AppStyles.bodySmall,
        ),
        const SizedBox(height: AppPaddings.md),
        Container(
          width: double.infinity,
          padding: AppPaddings.card,
          decoration: AppStyles.infoBannerDecoration,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.qr_code_scanner_outlined,
                size: AppPaddings.iconMd,
                color: AppColors.textPrimary,
              ),
              const SizedBox(width: AppPaddings.sm),
              Expanded(
                child: Text(
                  AppStrings.campaignsInfoBanner,
                  style: AppStyles.bodyMedium.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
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
      body: BlocBuilder<CampaignsCubit, CampaignsState>(
        builder: (context, state) {
          if (state.isLoadingActive && !state.hasLoadedActive) {
            return const LoadingView();
          }

          if (state.failure != null && state.activeCampaigns.isEmpty) {
            return ErrorView(
              message: state.failure!.message,
              onRetry: () => context
                  .read<CampaignsCubit>()
                  .loadActiveCampaigns(refresh: true),
            );
          }

          if (state.activeCampaigns.isEmpty) {
            return RefreshIndicator(
              onRefresh: () => context
                  .read<CampaignsCubit>()
                  .loadActiveCampaigns(refresh: true),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: AppPaddings.screenList,
                children: [
                  _buildHeader(),
                  const SizedBox(height: AppPaddings.xl),
                  const EmptyStateView(
                    icon: Icons.card_giftcard_outlined,
                    title: AppStrings.emptyCampaignsTitle,
                    subtitle: AppStrings.emptyCampaignsSubtitle,
                  ),
                ],
              ),
            );
          }

          final totalItems =
              1 + state.activeCampaigns.length + (state.isLoadingMoreActive ? 1 : 0);

          return NotificationListener<ScrollNotification>(
            onNotification: (scrollInfo) {
              if (scrollInfo.metrics.pixels >=
                      scrollInfo.metrics.maxScrollExtent - 160 &&
                  state.activeHasMore &&
                  !state.isLoadingMoreActive) {
                context.read<CampaignsCubit>().loadMoreActiveCampaigns();
              }
              return false;
            },
            child: RefreshIndicator(
              onRefresh: () => context
                  .read<CampaignsCubit>()
                  .loadActiveCampaigns(refresh: true),
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: AppPaddings.screenList,
                itemCount: totalItems,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppPaddings.sm),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppPaddings.xs),
                      child: _buildHeader(),
                    );
                  }

                  final campaignIndex = index - 1;
                  if (campaignIndex >= state.activeCampaigns.length) {
                    return const LoadingView(isCompact: true);
                  }

                  return CampaignCard(
                    campaign: state.activeCampaigns[campaignIndex],
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
