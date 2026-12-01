import 'package:flutter/material.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../data/models/job_application.dart';

/// Başvurularım listesi kartı (Ekran 10 — Stitch "Başvurularım" tasarımı).
///
/// İlan başlığını, günlük iş etiketini (varsa), başvuru tarihini ve sağ altta
/// Beklemede / Onaylandı / Reddedildi durum rozetini gösterir.
class ApplicationCard extends StatelessWidget {
  const ApplicationCard({
    super.key,
    required this.application,
    required this.onTap,
  });

  final JobApplication application;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dateText = application.createdAt != null
        ? AppDateFormatter.formatRelative(application.createdAt!)
        : '';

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
              if (application.isDaily) ...[
                Container(
                  padding: AppPaddings.chip,
                  decoration: AppStyles.filledTagDecoration,
                  child: Text(
                    AppStrings.dailyJobTag,
                    style: AppStyles.labelSmall.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: AppPaddings.xs),
              ],
              Text(
                application.jobTitle,
                style: AppStyles.titleSmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (application.employerMessage != null &&
                  application.employerMessage!.isNotEmpty) ...[
                const SizedBox(height: AppPaddings.xxs),
                Text(
                  application.employerMessage!,
                  style: AppStyles.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: AppPaddings.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    dateText,
                    style: AppStyles.caption,
                  ),
                  StatusBadge.fromApplicationStatus(application.status),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
