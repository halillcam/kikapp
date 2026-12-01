import 'package:flutter/material.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/widgets/profile_card.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../data/models/campaign_quota.dart';

/// Kampanyacı aylık hak çubuğu kartı (`X / 3`) — Ekran 32.
///
/// Takvim ayı içinde kullanılan ve kalan kampanya hakkını ilerleme çubuğu ile
/// gösterir; hak dolduğunda silme işleminin hakkı iade etmeyeceğini ve ay
/// başında yenileneceğini vurgular.
class CampaignQuotaCard extends StatelessWidget {
  const CampaignQuotaCard({
    super.key,
    required this.quota,
  });

  final CampaignQuota quota;

  @override
  Widget build(BuildContext context) {
    final progress =
        (quota.count / CampaignQuota.maxMonthlyQuota).clamp(0.0, 1.0);

    return ProfileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  AppStrings.campaignMonthlyQuotaTitle,
                  style: AppStyles.titleSmall,
                ),
              ),
              StatusBadge(
                label: AppStrings.quotaRatio(
                  quota.count,
                  CampaignQuota.maxMonthlyQuota,
                ),
                tone: quota.isExhausted
                    ? StatusBadgeTone.solidDark
                    : StatusBadgeTone.neutral,
              ),
            ],
          ),
          const SizedBox(height: AppPaddings.sm),
          ClipRRect(
            borderRadius: AppPaddings.borderRadiusFull,
            child: LinearProgressIndicator(
              value: progress,
              minHeight: AppPaddings.progressBarHeight,
              backgroundColor: AppColors.gray200,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: AppPaddings.sm),
          Text(
            quota.isExhausted
                ? AppStrings.campaignQuotaExhausted
                : AppStrings.campaignQuotaRemaining(quota.remaining),
            style: quota.isExhausted
                ? AppStyles.labelMedium.copyWith(color: AppColors.textPrimary)
                : AppStyles.bodySmall,
          ),
          const SizedBox(height: AppPaddings.xxs),
          Text(
            AppStrings.campaignQuotaResetNote,
            style: AppStyles.labelSmall,
          ),
        ],
      ),
    );
  }
}
