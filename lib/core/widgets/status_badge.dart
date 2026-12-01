import 'package:flutter/material.dart';

import '../../features/applications/data/models/application_status.dart';
import '../constants/colors.dart';
import '../constants/paddings.dart';
import '../constants/strings.dart';
import '../constants/styles.dart';

/// [StatusBadge] görsel ton seçenekleri.
enum StatusBadgeTone {
  /// Gri dolgu (`Beklemede`, nötr etiketler).
  neutral,

  /// Siyah (`#111111`) dolgu, beyaz metin (`Onaylandı`, indirim rozeti).
  solidDark,

  /// Beyaz dolgu + 1px kenarlık (`Reddedildi`, kategori etiketi).
  outlined,
}

/// Başvuru durumu (`Beklemede` / `Onaylandı` / `Reddedildi`) veya genel etiketler
/// için Stitch uyumlu monokrom rozet bileşeni.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    this.tone = StatusBadgeTone.neutral,
    this.icon,
    this.isPill = true,
  });

  /// [ApplicationStatus] değerine göre otomatik renk, ikon ve metin üretir.
  factory StatusBadge.fromApplicationStatus(
    ApplicationStatus status, {
    Key? key,
  }) {
    return switch (status) {
      ApplicationStatus.pending => StatusBadge(
          key: key,
          label: AppStrings.applicationStatusPendingLabel,
          tone: StatusBadgeTone.neutral,
          icon: Icons.schedule_outlined,
        ),
      ApplicationStatus.approved => StatusBadge(
          key: key,
          label: AppStrings.applicationStatusApprovedLabel,
          tone: StatusBadgeTone.solidDark,
          icon: Icons.check,
        ),
      ApplicationStatus.rejected => StatusBadge(
          key: key,
          label: AppStrings.applicationStatusRejectedLabel,
          tone: StatusBadgeTone.outlined,
          icon: Icons.close,
        ),
    };
  }

  final String label;
  final StatusBadgeTone tone;
  final IconData? icon;
  final bool isPill;

  @override
  Widget build(BuildContext context) {
    final backgroundColor = switch (tone) {
      StatusBadgeTone.neutral => AppColors.statusPendingBackground,
      StatusBadgeTone.solidDark => AppColors.statusApprovedBackground,
      StatusBadgeTone.outlined => AppColors.surface,
    };

    final foregroundColor = switch (tone) {
      StatusBadgeTone.neutral => AppColors.statusPendingForeground,
      StatusBadgeTone.solidDark => AppColors.statusApprovedForeground,
      StatusBadgeTone.outlined => AppColors.statusRejectedForeground,
    };

    final border = tone == StatusBadgeTone.outlined
        ? Border.all(
            color: AppColors.border,
            width: AppPaddings.borderWidth,
          )
        : null;

    return Container(
      padding: AppPaddings.badge,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius:
            isPill ? AppPaddings.borderRadiusFull : AppPaddings.borderRadiusXs,
        border: border,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: AppPaddings.iconXs,
              color: foregroundColor,
            ),
            const SizedBox(width: AppPaddings.xxs),
          ],
          Text(
            label,
            style: AppStyles.labelMedium.copyWith(
              color: foregroundColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
