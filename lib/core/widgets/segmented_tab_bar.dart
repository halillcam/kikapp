import 'package:flutter/material.dart';

import '../constants/colors.dart';
import '../constants/paddings.dart';
import '../constants/styles.dart';

/// Stitch tasarımlarında kullanılan 2+ seçenekli yuvarlatılmış üst sekme kontrolü.
///
/// Kayıt ekranında (`İş Arayan` / `İş Veren`) ve İş İlanları ekranında
/// (`İş İlanları` / `Günlük İşler`) ortak olarak kullanılır.
class SegmentedTabBar extends StatelessWidget {
  const SegmentedTabBar({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onChanged,
  });

  final List<String> tabs;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppPaddings.segmentedTrack,
      decoration: AppStyles.segmentedTrackDecoration,
      child: Row(
        children: List.generate(tabs.length, (index) {
          final isSelected = index == selectedIndex;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: AppPaddings.segmentedItem,
                decoration: isSelected
                    ? AppStyles.segmentedActiveDecoration
                    : const BoxDecoration(),
                alignment: Alignment.center,
                child: Text(
                  tabs[index],
                  style: AppStyles.labelMedium.copyWith(
                    color: isSelected
                        ? AppColors.onPrimary
                        : AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
