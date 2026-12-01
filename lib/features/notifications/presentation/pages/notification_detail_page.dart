import 'package:flutter/material.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/profile_card.dart';
import '../../data/models/app_notification.dart';

/// Bildirim detay ekranı (Ekran 24 — Stitch "Bildirim Detayı" tasarımı).
///
/// Bildirimin başlığı, alt başlığı, gönderim zamanı ve varsa iş veren mesajını
/// tek görünümde sunar.
class NotificationDetailPage extends StatelessWidget {
  const NotificationDetailPage({
    super.key,
    required this.notification,
  });

  final AppNotification notification;

  @override
  Widget build(BuildContext context) {
    final formattedDate = notification.createdAt != null
        ? AppDateFormatter.formatDateTime(notification.createdAt!)
        : '';

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.notificationDetailTitle),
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
                    Row(
                      children: [
                        Container(
                          width: AppPaddings.avatarSm,
                          height: AppPaddings.avatarSm,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceLow,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.border,
                              width: AppPaddings.borderWidth,
                            ),
                          ),
                          child: const Icon(
                            Icons.notifications_none,
                            size: AppPaddings.iconSm,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: AppPaddings.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                notification.title,
                                style: AppStyles.titleSmall,
                              ),
                              if (formattedDate.isNotEmpty) ...[
                                const SizedBox(height: AppPaddings.xxs),
                                Text(
                                  formattedDate,
                                  style: AppStyles.caption,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (notification.subtitle.isNotEmpty) ...[
                      const SizedBox(height: AppPaddings.md),
                      const Divider(),
                      const SizedBox(height: AppPaddings.md),
                      Text(
                        notification.subtitle,
                        style: AppStyles.bodyMedium,
                      ),
                    ],
                  ],
                ),
              ),
              if (notification.message.isNotEmpty) ...[
                const SizedBox(height: AppPaddings.lg),
                ProfileCard(
                  title: AppStrings.employerMessageSection,
                  child: Text(
                    notification.message,
                    style: AppStyles.bodyMedium.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
