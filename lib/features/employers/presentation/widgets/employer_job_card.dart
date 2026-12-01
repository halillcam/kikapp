import 'package:flutter/material.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/daily_job_card.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../daily_jobs/data/models/daily_job.dart';
import '../../../jobs/data/models/job_posting.dart';
import '../../../jobs/data/models/job_status.dart';

/// İş verenin "İlanlarım" (Ekran 23) ekranındaki monokrom ilan kartı.
///
/// Hem normal ilanları (`partTime` / `fullTime`) hem günlük işleri ortak
/// düzende gösterir; başvuran sayısını (`count()`), açık/kapalı durumunu ve
/// üç nokta menüsünü ("Düzenle", "İlanı Kapat" / "Yeniden Yayınla") sunar.
class EmployerJobCard extends StatelessWidget {
  const EmployerJobCard({
    super.key,
    required this.title,
    required this.professionLabel,
    this.subProfessionLabel,
    required this.status,
    this.metaText = '',
    this.createdAt,
    this.applicantCount,
    this.onTap,
    this.onEdit,
    this.onToggleStatus,
  });

  factory EmployerJobCard.normal({
    Key? key,
    required JobPosting job,
    required String professionLabel,
    String? subProfessionLabel,
    int? applicantCount,
    VoidCallback? onTap,
    VoidCallback? onEdit,
    VoidCallback? onToggleStatus,
  }) {
    final parts = <String>[
      if (job.subtitle.isNotEmpty) job.subtitle,
      if (job.salaryRange.isNotEmpty) job.salaryRange,
    ];
    return EmployerJobCard(
      key: key,
      title: job.title,
      professionLabel: professionLabel,
      subProfessionLabel: subProfessionLabel,
      status: job.status,
      metaText: parts.join(' • '),
      createdAt: job.createdAt,
      applicantCount: applicantCount,
      onTap: onTap,
      onEdit: onEdit,
      onToggleStatus: onToggleStatus,
    );
  }

  factory EmployerJobCard.daily({
    Key? key,
    required DailyJob job,
    required String professionLabel,
    String? subProfessionLabel,
    int? applicantCount,
    VoidCallback? onTap,
    VoidCallback? onEdit,
    VoidCallback? onToggleStatus,
  }) {
    final parts = <String>[
      if (job.location.isNotEmpty) job.location,
      if (job.timeRange.isNotEmpty) job.timeRange,
      DailyJobCard.formatBudget(job.dailyBudget),
    ];
    return EmployerJobCard(
      key: key,
      title: job.title,
      professionLabel: professionLabel,
      subProfessionLabel: subProfessionLabel,
      status: job.status,
      metaText: parts.join(' • '),
      createdAt: job.createdAt,
      applicantCount: applicantCount,
      onTap: onTap,
      onEdit: onEdit,
      onToggleStatus: onToggleStatus,
    );
  }

  final String title;
  final String professionLabel;
  final String? subProfessionLabel;
  final JobStatus status;
  final String metaText;
  final DateTime? createdAt;
  final int? applicantCount;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onToggleStatus;

  @override
  Widget build(BuildContext context) {
    final isOpen = status == JobStatus.open;
    final categoryText = subProfessionLabel != null &&
            subProfessionLabel!.trim().isNotEmpty
        ? '$professionLabel › ${subProfessionLabel!.trim()}'
        : professionLabel;

    return Material(
      color: isOpen ? AppColors.surface : AppColors.surfaceElevated,
      borderRadius: AppPaddings.borderRadiusLg,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppPaddings.borderRadiusLg,
        splashColor: AppColors.surfaceLow,
        highlightColor: AppColors.surfaceElevated,
        child: Container(
          width: double.infinity,
          padding: AppPaddings.card,
          decoration: AppStyles.cardDecoration.copyWith(
            color: isOpen ? AppColors.surface : AppColors.surfaceElevated,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: AppStyles.titleSmall.copyWith(
                        color: isOpen
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      Icons.more_vert,
                      size: AppPaddings.iconMenu,
                      color: isOpen
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                    ),
                    onSelected: (value) {
                      if (value == 'edit') {
                        onEdit?.call();
                      } else if (value == 'toggle') {
                        onToggleStatus?.call();
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem<String>(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(
                              Icons.edit_outlined,
                              size: AppPaddings.iconSm,
                              color: AppColors.textPrimary,
                            ),
                            SizedBox(width: AppPaddings.xs),
                            Text(AppStrings.editAction),
                          ],
                        ),
                      ),
                      PopupMenuItem<String>(
                        value: 'toggle',
                        child: Row(
                          children: [
                            Icon(
                              isOpen
                                  ? Icons.block_outlined
                                  : Icons.publish_outlined,
                              size: AppPaddings.iconSm,
                              color: AppColors.textPrimary,
                            ),
                            const SizedBox(width: AppPaddings.xs),
                            Text(
                              isOpen
                                  ? AppStrings.closeJobAction
                                  : AppStrings.reopenJobAction,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppPaddings.xs),
              Wrap(
                spacing: AppPaddings.xs,
                runSpacing: AppPaddings.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: AppPaddings.chip,
                    decoration: AppStyles.outlinedTagDecoration,
                    child: Text(
                      categoryText,
                      style: AppStyles.labelMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  StatusBadge(
                    label: isOpen
                        ? AppStrings.jobStatusOpen
                        : AppStrings.jobStatusClosed,
                    tone: isOpen
                        ? StatusBadgeTone.solidDark
                        : StatusBadgeTone.neutral,
                  ),
                ],
              ),
              if (metaText.isNotEmpty) ...[
                const SizedBox(height: AppPaddings.sm),
                Text(
                  metaText,
                  style: AppStyles.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: AppPaddings.sm),
              const Divider(),
              const SizedBox(height: AppPaddings.xs),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.group_outlined,
                        size: AppPaddings.iconSm,
                        color: isOpen
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: AppPaddings.xs),
                      Text(
                        applicantCount != null
                            ? AppStrings.applicantCountText(applicantCount!)
                            : '...',
                        style: AppStyles.labelMedium.copyWith(
                          color: isOpen
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  if (createdAt != null)
                    Text(
                      AppDateFormatter.formatRelative(createdAt!),
                      style: AppStyles.caption,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
