import 'package:flutter/material.dart';

/// KİK App yazı tipi ailesi, boyut, ağırlık ve satır yüksekliği sabitleri.
abstract final class AppFonts {
  static const String primaryFamily = 'Inter';

  // Yazı boyutları
  static const double display = 28.0;
  static const double headline = 24.0;
  static const double titleLarge = 20.0;
  static const double titleMedium = 17.0;
  static const double titleSmall = 15.0;
  static const double bodyLarge = 16.0;
  static const double bodyMedium = 14.0;
  static const double bodySmall = 13.0;
  static const double labelLarge = 14.0;
  static const double labelMedium = 12.0;
  static const double labelSmall = 11.0;

  // Yazı ağırlıkları
  static const FontWeight regular = FontWeight.w400;
  static const FontWeight medium = FontWeight.w500;
  static const FontWeight semiBold = FontWeight.w600;
  static const FontWeight bold = FontWeight.w700;

  // Satır yükseklikleri
  static const double lineHeightTight = 1.2;
  static const double lineHeightNormal = 1.4;
  static const double lineHeightRelaxed = 1.6;
}
