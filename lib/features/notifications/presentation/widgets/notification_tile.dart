import 'package:flutter/material.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../data/models/app_notification.dart';

/// Bildirim listesi tekil satır bileşeni (Ekran 24 — Stitch tasarımı).
///
/// Okunmamış bildirimleri siyah nokta göstergesi ve kalın başlık ile ayırır.
class NotificationTile extends StatelessWidget {
  const NotificationTile({
    super.key,
    required this.notification,
    required this.onTap,
  });

  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isUnread = notification.isUnread;
    final relativeTime = notification.createdAt != null
        ? AppDateFormatter.formatRelative(notification.createdAt!)
        : '';

    return Material(
      color: isUnread ? AppColors.surfaceElevated : AppColors.surface,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppPaddings.lg,
            vertical: AppPaddings.md,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: AppPaddings.xxs + 2),
                child: Container(
                  width: AppPaddings.badgeDotSize,
                  height: AppPaddings.badgeDotSize,
                  decoration: BoxDecoration(
                    color:
                        isUnread ? AppColors.badgeDot : AppColors.transparent,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              const SizedBox(width: AppPaddings.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: AppStyles.bodyMedium.copyWith(
                              fontWeight: isUnread
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (relativeTime.isNotEmpty) ...[
                          const SizedBox(width: AppPaddings.xs),
                          Text(
                            relativeTime,
                            style: AppStyles.labelSmall,
                          ),
                        ],
                      ],
                    ),
                    if (notification.subtitle.isNotEmpty) ...[
                      const SizedBox(height: AppPaddings.xxs),
                      Text(
                        notification.subtitle,
                        style: AppStyles.bodySmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppPaddings.xs),
              const Icon(
                Icons.chevron_right,
                size: AppPaddings.iconSm,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
