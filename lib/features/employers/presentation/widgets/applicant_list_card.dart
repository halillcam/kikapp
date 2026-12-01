import 'package:flutter/material.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/initials_avatar.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../applications/data/models/job_application.dart';
import '../../../professions/data/models/profession_catalog.dart';

/// İş verenin "İlana Başvuranlar" (Ekran 22) listesindeki monokrom aday kartı.
///
/// Başvuranın baş harfli avatarını, adını, temel özet bilgisini (son iş veya
/// meslekler), başvuru tarihini ve `Beklemede / Onaylandı / Reddedildi`
/// durum rozetini gösterir.
class ApplicantListCard extends StatelessWidget {
  const ApplicantListCard({
    super.key,
    required this.application,
    this.catalog,
    this.onTap,
  });

  final JobApplication application;
  final ProfessionCatalog? catalog;
  final VoidCallback? onTap;

  String _resolveDisplayName() {
    if (application.applicantName.trim().isNotEmpty) {
      return application.applicantName.trim();
    }
    final cvName = application.parsedCvSnapshot?.fullName ?? '';
    if (cvName.isNotEmpty) return cvName;
    final snapName = application.applicantSnapshot?.fullName ?? '';
    if (snapName.isNotEmpty) return snapName;
    return AppStrings.notAdded;
  }

  String _resolveSummary() {
    if (application.isNormal) {
      final cv = application.parsedCvSnapshot;
      if (cv != null) {
        if (cv.son3Is.isNotEmpty) {
          final latest = cv.son3Is.first;
          final prof = catalog?.findProfession(latest.profession)?.name ??
              latest.profession;
          return [
            latest.company,
            if (prof.isNotEmpty) prof,
            if (latest.duration.isNotEmpty) latest.duration,
          ].where((e) => e.trim().isNotEmpty).join(' • ');
        }
        if (cv.telefon.isNotEmpty) return cv.telefon;
      }
      return AppStrings.applicationTypeNormal;
    }

    final snap = application.applicantSnapshot;
    if (snap != null) {
      final profNames = snap.professions
          .map((id) => catalog?.findProfession(id)?.name ?? id)
          .where((e) => e.trim().isNotEmpty)
          .join(', ');
      if (profNames.isNotEmpty && snap.phone.isNotEmpty) {
        return '$profNames • ${snap.phone}';
      }
      if (profNames.isNotEmpty) return profNames;
      if (snap.phone.isNotEmpty) return snap.phone;
    }
    return AppStrings.applicationTypeDaily;
  }

  @override
  Widget build(BuildContext context) {
    final displayName = _resolveDisplayName();
    final summary = _resolveSummary();

    return Material(
      color: AppColors.surface,
      borderRadius: AppPaddings.borderRadiusLg,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppPaddings.borderRadiusLg,
        child: Container(
          width: double.infinity,
          padding: AppPaddings.card,
          decoration: AppStyles.cardDecoration,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              InitialsAvatar(
                name: displayName,
                size: AppPaddings.avatarSm,
              ),
              const SizedBox(width: AppPaddings.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            displayName,
                            style: AppStyles.titleSmall.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppPaddings.xs),
                        StatusBadge.fromApplicationStatus(application.status),
                      ],
                    ),
                    const SizedBox(height: AppPaddings.xxs),
                    Text(
                      summary,
                      style: AppStyles.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (application.createdAt != null) ...[
                      const SizedBox(height: AppPaddings.xxs),
                      Text(
                        AppDateFormatter.formatRelative(application.createdAt!),
                        style: AppStyles.labelSmall,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppPaddings.xs),
              const Icon(
                Icons.chevron_right,
                size: AppPaddings.iconMd,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
