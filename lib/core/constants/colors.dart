import 'package:flutter/material.dart';

/// KİK App renk paleti.
/// Tasarım siyah, beyaz ve gri tonlar üzerine kuruludur (açık/koyu mod v2).
abstract final class AppColors {
  // Temel monokrom palet
  static const Color black = Color(0xFF000000);
  static const Color white = Color(0xFFFFFFFF);
  static const Color charcoal = Color(0xFF111111);

  // Gri skalası (koyudan açığa)
  static const Color gray900 = Color(0xFF171717);
  static const Color gray800 = Color(0xFF262626);
  static const Color gray700 = Color(0xFF404040);
  static const Color gray600 = Color(0xFF525252);
  static const Color gray500 = Color(0xFF737373);
  static const Color gray400 = Color(0xFFA3A3A3);
  static const Color gray300 = Color(0xFFD4D4D4);
  static const Color gray200 = Color(0xFFE5E5E5);
  static const Color gray100 = Color(0xFFF5F5F5);
  static const Color gray50 = Color(0xFFFAFAFA);

  // Semantik yüzey ve marka renkleri
  static const Color primary = charcoal;
  static const Color onPrimary = white;
  static const Color secondary = gray700;
  static const Color onSecondary = white;

  static const Color background = white;
  static const Color surface = white;
  static const Color surfaceCanvas = Color(0xFFF9F9F9);
  static const Color surfaceLow = Color(0xFFF4F3F3);
  static const Color surfaceVariant = gray100;
  static const Color surfaceElevated = gray50;

  // Metin renkleri (Stitch Monochrome Minimalist tokenları)
  static const Color textPrimary = charcoal;
  static const Color textSecondary = Color(0xFF6B6B6B);
  static const Color textMuted = gray500;
  static const Color textDisabled = gray400;
  static const Color textInverse = white;

  // Çizgi, kenarlık ve girdi alanları
  static const Color border = Color(0xFFE0E0E0);
  static const Color borderStrong = gray400;
  static const Color borderFocused = charcoal;
  static const Color divider = Color(0xFFE0E0E0);
  static const Color inputFill = white;
  static const Color inputFillDisabled = gray100;

  // Avatar ve rozetler
  static const Color avatarBackground = gray200;
  static const Color avatarText = gray800;
  static const Color badgeDot = charcoal;
  static const Color badgeBackground = charcoal;
  static const Color badgeText = white;

  // Durum renkleri (monokrom ağırlıklı, okunabilir kontrast)
  static const Color error = Color(0xFFB91C1C);
  static const Color errorSurface = Color(0xFFFEF2F2);
  static const Color success = Color(0xFF15803D);
  static const Color successSurface = Color(0xFFF0FDF4);
  static const Color warning = Color(0xFFA16207);
  static const Color warningSurface = Color(0xFFFEFCE8);

  // Başvuru durum rozetleri
  static const Color statusPendingBackground = gray100;
  static const Color statusPendingForeground = gray700;
  static const Color statusApprovedBackground = gray900;
  static const Color statusApprovedForeground = white;
  static const Color statusRejectedBackground = gray200;
  static const Color statusRejectedForeground = gray600;

  // Katman / gölge
  static const Color transparent = Color(0x00000000);
  static const Color overlay = Color(0x80000000);
  static const Color shadow = Color(0x14000000);
}
