import 'package:flutter/material.dart';

import '../../features/daily_jobs/data/models/daily_job.dart';
import '../constants/colors.dart';
import '../constants/paddings.dart';
import '../constants/strings.dart';
import '../constants/styles.dart';

/// Günlük iş ilanı liste kartı (Ekran 12 — Stitch "Günlük İşler" tasarımı).
///
/// Başlık, günlük bütçe, konum, saat aralığı, meslek › alt kategori,
/// gereksinimler özeti ve "Bu ilana başvurdunuz" bilgisini gösterir.
class DailyJobCard extends StatelessWidget {
  const DailyJobCard({
    super.key,
    required this.job,
    required this.professionLabel,
    this.subProfessionLabel,
    this.hasApplied = false,
    this.onTap,
  });

  final DailyJob job;
  final String professionLabel;
  final String? subProfessionLabel;
  final bool hasApplied;
  final VoidCallback? onTap;

  /// Günlük bütçeyi Türkçe para biçiminde (`₺1.500 / gün`) döndürür.
  static String formatBudget(double amount) {
    final isWhole = amount == amount.roundToDouble();
    final raw = isWhole ? amount.round().toString() : amount.toStringAsFixed(2);
    final parts = raw.split('.');
    final intPart = parts.first.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    );
    final formatted = parts.length > 1 ? '$intPart,${parts[1]}' : intPart;
    return '₺$formatted ${AppStrings.dailyBudgetPerDaySuffix}';
  }

  @override
  Widget build(BuildContext context) {
    final categoryText = subProfessionLabel != null &&
            subProfessionLabel!.trim().isNotEmpty
        ? '$professionLabel › ${subProfessionLabel!.trim()}'
        : professionLabel;

    return Material(
      color: AppColors.surface,
      borderRadius: AppPaddings.borderRadiusLg,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppPaddings.borderRadiusLg,
        splashColor: AppColors.surfaceLow,
        highlightColor: AppColors.surfaceElevated,
        child: Container(
          width: double.infinity,
          padding: AppPaddings.card,
          decoration: AppStyles.cardDecoration,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      job.title,
                      style: AppStyles.titleSmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppPaddings.sm),
                  Container(
                    padding: AppPaddings.chip,
                    decoration: AppStyles.filledTagDecoration,
                    child: Text(
                      formatBudget(job.dailyBudget),
                      style: AppStyles.labelMedium.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              if (job.location.isNotEmpty || job.timeRange.isNotEmpty) ...[
                const SizedBox(height: AppPaddings.sm),
                Wrap(
                  spacing: AppPaddings.md,
                  runSpacing: AppPaddings.xs,
                  children: [
                    if (job.location.isNotEmpty)
                      _MetaItem(
                        icon: Icons.location_on_outlined,
                        text: job.location,
                      ),
                    if (job.timeRange.isNotEmpty)
                      _MetaItem(
                        icon: Icons.schedule_outlined,
                        text: job.timeRange,
                      ),
                  ],
                ),
              ],
              const SizedBox(height: AppPaddings.sm),
              Wrap(
                spacing: AppPaddings.xs,
                runSpacing: AppPaddings.xs,
                children: [
                  Container(
                    padding: AppPaddings.chip,
                    decoration: AppStyles.outlinedTagDecoration,
                    child: Text(
                      categoryText,
                      style: AppStyles.labelMedium.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (job.requiresSkills)
                    Container(
                      padding: AppPaddings.chip,
                      decoration: AppStyles.outlinedTagDecoration,
                      child: Text(
                        AppStrings.jobRequiresSkillsBadge,
                        style: AppStyles.labelMedium.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                ],
              ),
              if (job.requirements.isNotEmpty) ...[
                const SizedBox(height: AppPaddings.sm),
                Text(
                  '${AppStrings.requirementsTitle}: ${job.requirements.join(', ')}',
                  style: AppStyles.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              if (hasApplied) ...[
                const SizedBox(height: AppPaddings.sm),
                const Divider(),
                const SizedBox(height: AppPaddings.xs),
                Row(
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      size: AppPaddings.iconSm,
                      color: AppColors.textPrimary,
                    ),
                    const SizedBox(width: AppPaddings.xs),
                    Text(
                      AppStrings.alreadyAppliedBadge,
                      style: AppStyles.labelMedium.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: AppPaddings.iconXs + 2,
          color: AppColors.textSecondary,
        ),
        const SizedBox(width: AppPaddings.xxs),
        Text(
          text,
          style: AppStyles.bodySmall,
        ),
      ],
    );
  }
}
