import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'colors.dart';
import 'fonts.dart';
import 'paddings.dart';

/// KİK App merkezi metin ve dekorasyon stilleri.
abstract final class AppStyles {
  static TextStyle _base({
    required double fontSize,
    required FontWeight fontWeight,
    Color color = AppColors.textPrimary,
    double height = AppFonts.lineHeightNormal,
    double? letterSpacing,
  }) {
    return GoogleFonts.inter(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  // Başlık stilleri
  static TextStyle get display => _base(
        fontSize: AppFonts.display,
        fontWeight: AppFonts.bold,
        height: AppFonts.lineHeightTight,
        letterSpacing: -0.5,
      );

  static TextStyle get headline => _base(
        fontSize: AppFonts.headline,
        fontWeight: AppFonts.bold,
        height: AppFonts.lineHeightTight,
        letterSpacing: -0.3,
      );

  static TextStyle get titleLarge => _base(
        fontSize: AppFonts.titleLarge,
        fontWeight: AppFonts.semiBold,
        height: AppFonts.lineHeightTight,
      );

  static TextStyle get titleMedium => _base(
        fontSize: AppFonts.titleMedium,
        fontWeight: AppFonts.semiBold,
      );

  static TextStyle get titleSmall => _base(
        fontSize: AppFonts.titleSmall,
        fontWeight: AppFonts.semiBold,
      );

  // Gövde metin stilleri
  static TextStyle get bodyLarge => _base(
        fontSize: AppFonts.bodyLarge,
        fontWeight: AppFonts.regular,
      );

  static TextStyle get bodyMedium => _base(
        fontSize: AppFonts.bodyMedium,
        fontWeight: AppFonts.regular,
      );

  static TextStyle get bodySmall => _base(
        fontSize: AppFonts.bodySmall,
        fontWeight: AppFonts.regular,
        color: AppColors.textSecondary,
      );

  // Etiket ve yardımcı stiller
  static TextStyle get labelLarge => _base(
        fontSize: AppFonts.labelLarge,
        fontWeight: AppFonts.semiBold,
      );

  static TextStyle get labelMedium => _base(
        fontSize: AppFonts.labelMedium,
        fontWeight: AppFonts.medium,
        color: AppColors.textSecondary,
      );

  static TextStyle get labelSmall => _base(
        fontSize: AppFonts.labelSmall,
        fontWeight: AppFonts.medium,
        color: AppColors.textMuted,
      );

  static TextStyle get caption => _base(
        fontSize: AppFonts.labelMedium,
        fontWeight: AppFonts.regular,
        color: AppColors.textMuted,
      );

  // Buton ve özel stiller
  static TextStyle get button => _base(
        fontSize: AppFonts.titleSmall,
        fontWeight: AppFonts.semiBold,
        color: AppColors.onPrimary,
      );

  static TextStyle get buttonOutlined => _base(
        fontSize: AppFonts.titleSmall,
        fontWeight: AppFonts.semiBold,
        color: AppColors.textPrimary,
      );

  static TextStyle get buttonSmall => _base(
        fontSize: AppFonts.labelLarge,
        fontWeight: AppFonts.semiBold,
      );

  static TextStyle get badge => _base(
        fontSize: AppFonts.labelSmall,
        fontWeight: AppFonts.semiBold,
        color: AppColors.badgeText,
      );

  static TextStyle get error => _base(
        fontSize: AppFonts.labelMedium,
        fontWeight: AppFonts.medium,
        color: AppColors.error,
      );

  static TextStyle get link => _base(
        fontSize: AppFonts.bodyMedium,
        fontWeight: AppFonts.semiBold,
        color: AppColors.textPrimary,
      ).copyWith(decoration: TextDecoration.underline);

  static TextStyle get sectionLabel => _base(
        fontSize: AppFonts.labelSmall,
        fontWeight: AppFonts.semiBold,
        color: AppColors.textSecondary,
        letterSpacing: 0.8,
      );

  // Kart ve kutu dekorasyonları (Stitch flat minimalism: sıfır gölge, 1px kenarlık)
  static BoxDecoration get cardDecoration => BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppPaddings.borderRadiusLg,
        border: Border.all(
          color: AppColors.border,
          width: AppPaddings.borderWidth,
        ),
      );

  static BoxDecoration get elevatedCardDecoration => cardDecoration;

  static BoxDecoration get subtleSurfaceDecoration => const BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: AppPaddings.borderRadiusMd,
      );

  static BoxDecoration get infoBannerDecoration => BoxDecoration(
        color: AppColors.surfaceLow,
        borderRadius: AppPaddings.borderRadiusMd,
        border: Border.all(
          color: AppColors.border,
          width: AppPaddings.borderWidth,
        ),
      );

  static BoxDecoration get segmentedTrackDecoration => const BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: AppPaddings.borderRadiusMd,
      );

  static BoxDecoration get segmentedActiveDecoration => const BoxDecoration(
        color: AppColors.primary,
        borderRadius: AppPaddings.borderRadiusSm,
      );

  static BoxDecoration get outlinedTagDecoration => BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppPaddings.borderRadiusXs,
        border: Border.all(
          color: AppColors.border,
          width: AppPaddings.borderWidth,
        ),
      );

  static BoxDecoration get filledTagDecoration => const BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: AppPaddings.borderRadiusXs,
      );

  static BoxDecoration get pillDecoration => BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppPaddings.borderRadiusFull,
        border: Border.all(
          color: AppColors.border,
          width: AppPaddings.borderWidth,
        ),
      );

  static BoxDecoration get selectedPillDecoration => const BoxDecoration(
        color: AppColors.primary,
        borderRadius: AppPaddings.borderRadiusFull,
      );
}
