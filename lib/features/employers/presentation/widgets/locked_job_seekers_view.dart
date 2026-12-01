import 'package:flutter/material.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/widgets/app_button.dart';

/// Abone olmayan iş verenler için "Kayıtlı İş Arayanlar" (Ekran 29) kilitli görünümü.
///
/// Bu görünüm aktifken Firestore'dan gerçek aday verisi çekilmez; yalnızca
/// Stitch tasarımındaki statik iskelet kartlar ve abonelik çağrısı ("Paketleri Gör")
/// gösterilir.
class LockedJobSeekersView extends StatelessWidget {
  const LockedJobSeekersView({
    super.key,
    required this.onViewPlans,
  });

  final VoidCallback onViewPlans;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        IgnorePointer(
          child: Opacity(
            opacity: 0.45,
            child: ListView.separated(
              physics: const NeverScrollableScrollPhysics(),
              padding: AppPaddings.screenList,
              itemCount: 4,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: AppPaddings.sm),
              itemBuilder: (_, _) => const _SkeletonCandidateCard(),
            ),
          ),
        ),
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.background.withValues(alpha: 0.35),
                  AppColors.background.withValues(alpha: 0.92),
                  AppColors.background,
                ],
                stops: const [0.0, 0.38, 0.72],
              ),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppPaddings.maxContentWidth,
                ),
                child: Padding(
                  padding: AppPaddings.allLg,
                  child: Container(
                    width: double.infinity,
                    padding: AppPaddings.allLg,
                    decoration: AppStyles.cardDecoration,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: AppPaddings.avatarMd,
                          height: AppPaddings.avatarMd,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceVariant,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.border,
                              width: AppPaddings.borderWidth,
                            ),
                          ),
                          child: const Icon(
                            Icons.lock_outline,
                            size: AppPaddings.iconLg,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppPaddings.md),
                        Container(
                          padding: AppPaddings.badge,
                          decoration: AppStyles.filledTagDecoration,
                          child: Text(
                            AppStrings.lockedJobSeekersBadgeTitle,
                            style: AppStyles.labelSmall.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppPaddings.sm),
                        Text(
                          AppStrings.subscriptionLockedJobSeekersTitle,
                          style: AppStyles.titleMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppPaddings.xs),
                        Text(
                          AppStrings.subscriptionLockedJobSeekersSubtitle,
                          style: AppStyles.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppPaddings.lg),
                        AppButton(
                          label: AppStrings.viewPlansButton,
                          leadingIcon: Icons.workspace_premium_outlined,
                          onPressed: onViewPlans,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SkeletonCandidateCard extends StatelessWidget {
  const _SkeletonCandidateCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: AppPaddings.card,
      decoration: AppStyles.cardDecoration,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: AppPaddings.avatarSm,
            height: AppPaddings.avatarSm,
            decoration: const BoxDecoration(
              color: AppColors.gray200,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: AppPaddings.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 148,
                  height: AppPaddings.skeletonLineHeightLg,
                  decoration: const BoxDecoration(
                    color: AppColors.gray200,
                    borderRadius: AppPaddings.borderRadiusXs,
                  ),
                ),
                const SizedBox(height: AppPaddings.xs),
                Container(
                  width: double.infinity,
                  height: AppPaddings.skeletonLineHeight,
                  decoration: const BoxDecoration(
                    color: AppColors.gray100,
                    borderRadius: AppPaddings.borderRadiusXs,
                  ),
                ),
                const SizedBox(height: AppPaddings.sm),
                Row(
                  children: [
                    Container(
                      width: AppPaddings.skeletonChipWidth,
                      height: AppPaddings.skeletonChipHeight,
                      decoration: const BoxDecoration(
                        color: AppColors.gray100,
                        borderRadius: AppPaddings.borderRadiusFull,
                      ),
                    ),
                    const SizedBox(width: AppPaddings.xs),
                    Container(
                      width: AppPaddings.skeletonChipWidth + 16,
                      height: AppPaddings.skeletonChipHeight,
                      decoration: const BoxDecoration(
                        color: AppColors.gray100,
                        borderRadius: AppPaddings.borderRadiusFull,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
