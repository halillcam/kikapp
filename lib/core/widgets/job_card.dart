import 'package:flutter/material.dart';

import '../../features/jobs/data/models/job_posting.dart';
import '../constants/colors.dart';
import '../constants/paddings.dart';
import '../constants/strings.dart';
import '../constants/styles.dart';

/// Normal iş ilanı liste kartı (Ekran 7 — Stitch "Sana Uygun İşler" tasarımı).
///
/// İlan başlığı, kısa açıklama, maaş aralığı, meslek › alt kategori etiketi,
/// çalışma tipi (Part time / Full time) ve daha önce başvurulduysa
/// "Bu ilana başvurdunuz" bilgisini gösterir.
class JobCard extends StatelessWidget {
  const JobCard({
    super.key,
    required this.job,
    required this.professionLabel,
    this.subProfessionLabel,
    this.hasApplied = false,
    this.onTap,
  });

  final JobPosting job;
  final String professionLabel;
  final String? subProfessionLabel;
  final bool hasApplied;
  final VoidCallback? onTap;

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
              Text(
                job.title,
                style: AppStyles.titleSmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (job.subtitle.isNotEmpty) ...[
                const SizedBox(height: AppPaddings.xxs),
                Text(
                  job.subtitle,
                  style: AppStyles.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              if (job.salaryRange.isNotEmpty) ...[
                const SizedBox(height: AppPaddings.sm),
                Text(
                  job.salaryRange,
                  style: AppStyles.titleSmall.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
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
                  Container(
                    padding: AppPaddings.chip,
                    decoration: AppStyles.filledTagDecoration,
                    child: Text(
                      job.jobType.displayName,
                      style: AppStyles.labelMedium.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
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
