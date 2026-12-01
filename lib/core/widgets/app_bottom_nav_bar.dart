import 'package:flutter/material.dart';

import '../constants/colors.dart';
import '../constants/paddings.dart';
import '../constants/styles.dart';

/// Tek bir alt menü sekmesi tanımı ([AppBottomNavBar] için).
class AppBottomNavTab {
  const AppBottomNavTab({
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.showDotBadge = false,
    this.badgeCount = 0,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool showDotBadge;
  final int badgeCount;
}

/// İş Arayan ve İş Veren kabuk ekranlarında ortak kullanılan 5 sekmeli
/// Stitch monokrom alt gezinme çubuğu.
class AppBottomNavBar extends StatelessWidget {
  const AppBottomNavBar({
    super.key,
    required this.tabs,
    required this.currentIndex,
    required this.onSelect,
  });

  final List<AppBottomNavTab> tabs;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(
            color: AppColors.border,
            width: AppPaddings.borderWidth,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: AppPaddings.bottomNavHeight,
          child: Row(
            children: List.generate(tabs.length, (index) {
              final tab = tabs[index];
              return _NavTabItem(
                tab: tab,
                isSelected: currentIndex == index,
                onTap: () => onSelect(index),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavTabItem extends StatelessWidget {
  const _NavTabItem({
    required this.tab,
    required this.isSelected,
    required this.onTap,
  });

  final AppBottomNavTab tab;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? AppColors.primary : AppColors.textMuted;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  isSelected ? tab.activeIcon : tab.icon,
                  size: AppPaddings.iconMd,
                  color: color,
                ),
                if (tab.badgeCount > 0)
                  Positioned(
                    right: -8,
                    top: -6,
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: AppPaddings.badgeCountSize,
                        minHeight: AppPaddings.badgeCountSize,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppPaddings.xxs,
                      ),
                      decoration: const BoxDecoration(
                        color: AppColors.badgeBackground,
                        borderRadius: AppPaddings.borderRadiusFull,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        tab.badgeCount > 99 ? '99+' : '${tab.badgeCount}',
                        style: AppStyles.badge.copyWith(fontSize: 10),
                      ),
                    ),
                  )
                else if (tab.showDotBadge)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: AppPaddings.badgeDotSize,
                      height: AppPaddings.badgeDotSize,
                      decoration: const BoxDecoration(
                        color: AppColors.badgeDot,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppPaddings.xxs),
            Text(
              tab.label,
              style: AppStyles.labelSmall.copyWith(
                color: color,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
