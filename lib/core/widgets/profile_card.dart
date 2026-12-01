import 'package:flutter/material.dart';

import '../constants/colors.dart';
import '../constants/paddings.dart';
import '../constants/styles.dart';

/// Profil, Ayarlar ve Detay ekranlarında kullanılan Stitch düz çerçeveli kart bileşeni.
///
/// İsteğe bağlı üst başlık ve sağ üst aksiyon bağlantısı (örn. "Düzenle") içerir.
class ProfileCard extends StatelessWidget {
  const ProfileCard({
    super.key,
    required this.child,
    this.title,
    this.actionLabel,
    this.onAction,
    this.padding = AppPaddings.card,
  });

  final Widget child;
  final String? title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final cardBody = Container(
      width: double.infinity,
      padding: padding,
      decoration: AppStyles.cardDecoration,
      child: child,
    );

    if (title == null || title!.isEmpty) {
      return cardBody;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title!, style: AppStyles.titleSmall),
            if (actionLabel != null && onAction != null)
              InkWell(
                onTap: onAction,
                borderRadius: AppPaddings.borderRadiusXs,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppPaddings.xxs,
                    vertical: AppPaddings.xxs,
                  ),
                  child: Text(
                    actionLabel!,
                    style: AppStyles.link.copyWith(
                      fontSize: AppStyles.labelMedium.fontSize,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppPaddings.xs),
        cardBody,
      ],
    );
  }
}

/// [ProfileCard] içinde anahtar-değer satırı göstermek için yardımcı bileşen.
class ProfileInfoRow extends StatelessWidget {
  const ProfileInfoRow({
    super.key,
    required this.label,
    required this.value,
    this.isMutedValue = false,
    this.trailing,
  });

  final String label;
  final String value;
  final bool isMutedValue;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, style: AppStyles.labelMedium),
              const SizedBox(height: AppPaddings.xxs),
              Text(
                value,
                style: AppStyles.bodyMedium.copyWith(
                  color: isMutedValue
                      ? AppColors.textMuted
                      : AppColors.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: AppPaddings.sm),
          trailing!,
        ],
      ],
    );
  }
}
