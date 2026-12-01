import 'package:flutter/material.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/profile_card.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../data/models/job_application.dart';

/// Başvuru detay ekranı (Ekran 11 — Stitch ekran 15-17 tasarımı).
///
/// Başvurulan işin özetini, durum rozetini (Beklemede / Onaylandı / Reddedildi)
/// ve iş verenin gönderdiği geri bildirim mesajını gösterir.
class ApplicationDetailPage extends StatelessWidget {
  const ApplicationDetailPage({
    super.key,
    required this.application,
  });

  final JobApplication application;

  @override
  Widget build(BuildContext context) {
    final createdText = application.createdAt != null
        ? AppDateFormatter.formatDateTime(application.createdAt!)
        : AppStrings.notAdded;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.applicationDetailTitle),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(AppPaddings.dividerThickness),
          child: Divider(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppPaddings.screenList,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ProfileCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StatusBadge.fromApplicationStatus(application.status),
                    const SizedBox(height: AppPaddings.sm),
                    Text(
                      application.jobTitle,
                      style: AppStyles.titleLarge,
                    ),
                    const SizedBox(height: AppPaddings.md),
                    const Divider(),
                    const SizedBox(height: AppPaddings.md),
                    ProfileInfoRow(
                      label: AppStrings.applicationTypeLabel,
                      value: application.isDaily
                          ? AppStrings.applicationTypeDaily
                          : AppStrings.applicationTypeNormal,
                    ),
                    const SizedBox(height: AppPaddings.sm),
                    ProfileInfoRow(
                      label: AppStrings.applicationDateLabel,
                      value: createdText,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppPaddings.lg),
              if (application.isPending)
                Container(
                  padding: AppPaddings.card,
                  decoration: AppStyles.infoBannerDecoration,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.schedule_outlined,
                        size: AppPaddings.iconMd,
                        color: AppColors.textPrimary,
                      ),
                      const SizedBox(width: AppPaddings.sm),
                      Expanded(
                        child: Text(
                          AppStrings.applicationPendingInfo,
                          style: AppStyles.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                ProfileCard(
                  title: AppStrings.employerMessageSection,
                  child: Text(
                    (application.employerMessage != null &&
                            application.employerMessage!.trim().isNotEmpty)
                        ? application.employerMessage!
                        : AppStrings.applicationNoMessageFallback,
                    style: AppStyles.bodyMedium.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
