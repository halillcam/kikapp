import 'package:flutter/material.dart';

import '../../features/campaigns/data/models/campaign.dart';
import '../constants/colors.dart';
import '../constants/paddings.dart';
import '../constants/strings.dart';
import '../constants/styles.dart';
import '../utils/date_formatter.dart';
import 'status_badge.dart';

/// Kampanya liste kartı (Ekran 31 — Stitch "Kampanyalar" tasarımı).
///
/// v1 kapsamında detay ekranı ve QR yoktur; karta tıklama aksiyonu bulunmaz.
/// Ödeme sırasında görevlinin okuyabilmesi için son gün belirgin gösterilir.
class CampaignCard extends StatelessWidget {
  const CampaignCard({
    super.key,
    required this.campaign,
    this.trailingAction,
  });

  final Campaign campaign;

  /// Faz 5 Kampanyacı ekranında "Sil" aksiyonu eklemek için isteğe bağlı alan.
  final Widget? trailingAction;

  @override
  Widget build(BuildContext context) {
    final remaining = AppDateFormatter.remainingDays(campaign.endDate);

    return Container(
      width: double.infinity,
      padding: AppPaddings.card,
      decoration: AppStyles.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  campaign.companyName,
                  style: AppStyles.titleSmall.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppPaddings.xs),
              StatusBadge(
                label: '%${campaign.discountPercent}',
                tone: StatusBadgeTone.solidDark,
              ),
            ],
          ),
          const SizedBox(height: AppPaddings.xs),
          Text(
            campaign.formattedOffer,
            style: AppStyles.bodyLarge.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: AppPaddings.sm),
          const Divider(),
          const SizedBox(height: AppPaddings.sm),
          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: AppPaddings.iconXs + 2,
                color: AppColors.textPrimary,
              ),
              const SizedBox(width: AppPaddings.xs),
              Expanded(
                child: Text(
                  AppDateFormatter.formatCampaignEndDate(campaign.endDate),
                  style: AppStyles.labelMedium.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                AppStrings.campaignRemainingDaysText(remaining),
                style: AppStyles.bodySmall,
              ),
            ],
          ),
          if (trailingAction != null) ...[
            const SizedBox(height: AppPaddings.sm),
            trailingAction!,
          ],
        ],
      ),
    );
  }
}
