import 'package:flutter/material.dart';

import '../constants/colors.dart';
import '../constants/paddings.dart';
import '../constants/styles.dart';
import 'app_button.dart';

/// Boş durum ekranları ortak bileşeni (Ekran 30).
///
/// İlanlar, Günlük İşler, Başvurularım, Bildirimler ve Kampanyalar gibi listelerde
/// veri olmadığında kullanıcıya net açıklama ve varsa yönlendirme butonu sunar.
class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: AppPaddings.allXl,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: AppPaddings.avatarLg,
              height: AppPaddings.avatarLg,
              decoration: BoxDecoration(
                color: AppColors.surfaceLow,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.border,
                  width: AppPaddings.borderWidth,
                ),
              ),
              child: Icon(
                icon,
                size: AppPaddings.iconLg,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppPaddings.lg),
            Text(
              title,
              style: AppStyles.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppPaddings.xs),
            Text(
              subtitle,
              style: AppStyles.bodySmall,
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppPaddings.xl),
              AppButton(
                label: actionLabel!,
                onPressed: onAction,
                isExpanded: false,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
