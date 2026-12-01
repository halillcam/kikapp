import 'package:flutter/material.dart';

/// KİK App boşluk, padding, margin, boyut ve köşe yuvarlatma sabitleri.
/// Tüm ekran ve widget'larda sabit sayılar yerine bu değerler kullanılır.
abstract final class AppPaddings {
  // Temel boşluk skalası (4'lük grid)
  static const double xxs = 4.0;
  static const double xs = 8.0;
  static const double sm = 12.0;
  static const double md = 16.0;
  static const double lg = 20.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;
  static const double xxxl = 40.0;

  // Ortak EdgeInsets preset'leri
  static const EdgeInsets zero = EdgeInsets.zero;
  static const EdgeInsets allXxs = EdgeInsets.all(xxs);
  static const EdgeInsets allXs = EdgeInsets.all(xs);
  static const EdgeInsets allSm = EdgeInsets.all(sm);
  static const EdgeInsets allMd = EdgeInsets.all(md);
  static const EdgeInsets allLg = EdgeInsets.all(lg);
  static const EdgeInsets allXl = EdgeInsets.all(xl);

  // Stitch mobil kenar boşlukları (outer margin = 20px)
  static const EdgeInsets screen = EdgeInsets.symmetric(
    horizontal: lg,
    vertical: md,
  );
  static const EdgeInsets screenHorizontal = EdgeInsets.symmetric(
    horizontal: lg,
  );
  static const EdgeInsets screenVertical = EdgeInsets.symmetric(vertical: md);
  static const EdgeInsets screenList = EdgeInsets.fromLTRB(lg, md, lg, xxl);
  static const EdgeInsets card = EdgeInsets.all(md);
  static const EdgeInsets cardCompact = EdgeInsets.all(sm);
  static const EdgeInsets listItem = EdgeInsets.symmetric(
    horizontal: md,
    vertical: sm,
  );
  static const EdgeInsets input = EdgeInsets.symmetric(
    horizontal: md,
    vertical: sm + 2,
  );
  static const EdgeInsets button = EdgeInsets.symmetric(
    horizontal: lg,
    vertical: sm + 2,
  );
  static const EdgeInsets buttonSmall = EdgeInsets.symmetric(
    horizontal: md,
    vertical: xs,
  );
  static const EdgeInsets chip = EdgeInsets.symmetric(
    horizontal: sm,
    vertical: xxs + 2,
  );
  static const EdgeInsets badge = EdgeInsets.symmetric(
    horizontal: sm,
    vertical: xxs,
  );
  static const EdgeInsets segmentedTrack = EdgeInsets.all(xxs);
  static const EdgeInsets segmentedItem = EdgeInsets.symmetric(
    horizontal: md,
    vertical: xs + 2,
  );
  static const EdgeInsets dialog = EdgeInsets.all(xl);
  static const EdgeInsets dialogInset = EdgeInsets.symmetric(
    horizontal: lg,
    vertical: xl,
  );
  static const EdgeInsets bottomSheet = EdgeInsets.fromLTRB(lg, md, lg, xl);

  // Köşe yuvarlatma (radius) değerleri
  static const double radiusXs = 6.0;
  static const double radiusSm = 8.0;
  static const double radiusMd = 12.0;
  static const double radiusLg = 16.0;
  static const double radiusXl = 24.0;
  static const double radiusFull = 999.0;

  static const BorderRadius borderRadiusXs = BorderRadius.all(
    Radius.circular(radiusXs),
  );
  static const BorderRadius borderRadiusSm = BorderRadius.all(
    Radius.circular(radiusSm),
  );
  static const BorderRadius borderRadiusMd = BorderRadius.all(
    Radius.circular(radiusMd),
  );
  static const BorderRadius borderRadiusLg = BorderRadius.all(
    Radius.circular(radiusLg),
  );
  static const BorderRadius borderRadiusXl = BorderRadius.all(
    Radius.circular(radiusXl),
  );
  static const BorderRadius borderRadiusFull = BorderRadius.all(
    Radius.circular(radiusFull),
  );
  static const BorderRadius bottomSheetRadius = BorderRadius.vertical(
    top: Radius.circular(radiusXl),
  );

  // Ortak bileşen boyutları
  static const double buttonHeight = 52.0;
  static const double buttonHeightSmall = 40.0;
  static const double inputHeight = 52.0;
  static const double iconXs = 14.0;
  static const double iconSm = 18.0;
  static const double iconMd = 22.0;
  static const double iconLg = 28.0;
  static const double iconXl = 40.0;
  static const double avatarSm = 40.0;
  static const double avatarMd = 56.0;
  static const double avatarLg = 72.0;
  static const double badgeDotSize = 8.0;
  static const double badgeCountSize = 18.0;
  static const double bottomNavHeight = 64.0;
  static const double checkboxSize = 20.0;
  static const double handleBarWidth = 40.0;
  static const double handleBarHeight = 4.0;
  static const double maxContentWidth = 480.0;
  static const double borderWidth = 1.0;
  static const double borderWidthThick = 1.5;
  static const double borderWidthSelected = 2.0;
  static const double dividerThickness = 1.0;
  static const double progressBarHeight = 8.0;
  static const double skeletonLineHeight = 12.0;
  static const double skeletonLineHeightLg = 16.0;
  static const double skeletonChipWidth = 72.0;
  static const double skeletonChipHeight = 24.0;
  static const double iconMenu = 20.0;
}
