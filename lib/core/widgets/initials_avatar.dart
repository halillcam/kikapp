import 'package:flutter/material.dart';

import '../constants/colors.dart';
import '../constants/fonts.dart';
import '../constants/paddings.dart';
import '../constants/styles.dart';

/// Fotoğraf yükleme olmadan kullanıcı adının baş harflerini gösteren gri daire avatar.
///
/// Profil (Ekran 15), Hesap (Ekran 26) ve aday/başvuran satırlarında kullanılır.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({
    super.key,
    required this.name,
    this.size = AppPaddings.avatarMd,
    this.backgroundColor = AppColors.avatarBackground,
    this.foregroundColor = AppColors.avatarText,
  });

  final String name;
  final double size;
  final Color backgroundColor;
  final Color foregroundColor;

  /// Verilen ad/firma metninden en fazla 2 büyük baş harf üretir.
  static String extractInitials(String raw) {
    final parts = raw
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList(growable: false);
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      final word = parts.first;
      return word.length >= 2
          ? _toTurkishUpper(word.substring(0, 2))
          : _toTurkishUpper(word);
    }
    return _toTurkishUpper('${parts.first[0]}${parts.last[0]}');
  }

  static String _toTurkishUpper(String value) {
    return value
        .replaceAll('i', 'İ')
        .replaceAll('ı', 'I')
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final initials = extractInitials(name);
    final fontSize = size >= AppPaddings.avatarLg
        ? AppFonts.headline
        : size >= AppPaddings.avatarMd
            ? AppFonts.titleMedium
            : AppFonts.labelLarge;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: AppStyles.titleMedium.copyWith(
          fontSize: fontSize,
          fontWeight: AppFonts.semiBold,
          color: foregroundColor,
        ),
      ),
    );
  }
}
