import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/applications/presentation/pages/my_applications_page.dart';
import '../../features/auth/data/models/app_user.dart';
import '../../features/campaigns/cubit/campaigns_cubit.dart';
import '../../features/campaigns/cubit/campaigns_state.dart';
import '../../features/campaigns/presentation/pages/campaigns_page.dart';
import '../../features/jobs/presentation/pages/jobs_feed_page.dart';
import '../../features/notifications/cubit/notifications_cubit.dart';
import '../../features/notifications/cubit/notifications_state.dart';
import '../../features/notifications/presentation/pages/notifications_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../constants/colors.dart';
import '../constants/paddings.dart';
import '../constants/strings.dart';
import '../constants/styles.dart';

/// İş Arayan 5 sekmeli ana kabuk ekranı (`IndexedStack`).
///
/// Sekmeler: `İlanlar`, `Başvurularım`, `Kampanyalar` (yeni kampanya nokta
/// rozeti), `Bildirimler` (okunmamış sayısı rozeti) ve `Profil`.
/// `IndexedStack` + üst seviye `BlocProvider` sayesinde sekme geçişlerinde
/// Firestore'a tekrar okuma atılmaz.
class JobSeekerShell extends StatefulWidget {
  const JobSeekerShell({
    super.key,
    required this.user,
  });

  final AppUser user;

  @override
  State<JobSeekerShell> createState() => _JobSeekerShellState();
}

class _JobSeekerShellState extends State<JobSeekerShell> {
  static const int _jobsTabIndex = 0;
  static const int _campaignsTabIndex = 2;

  int _currentIndex = _jobsTabIndex;

  @override
  void initState() {
    super.initState();
    context
        .read<CampaignsCubit>()
        .checkHasNewCampaigns(widget.user.campaignsSeenAt);
    context.read<NotificationsCubit>().refreshUnreadCount(widget.user.uid);
  }

  void _selectTab(int index) {
    if (_currentIndex == index) return;
    setState(() => _currentIndex = index);

    if (index == _campaignsTabIndex) {
      final hasNew = context.read<CampaignsCubit>().state.hasNewCampaignsBadge;
      if (hasNew) {
        context.read<CampaignsCubit>().markCampaignsSeen(widget.user.uid);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          JobsFeedPage(currentUser: widget.user),
          MyApplicationsPage(
            uid: widget.user.uid,
            onGoToJobs: () => _selectTab(_jobsTabIndex),
          ),
          const CampaignsPage(),
          NotificationsPage(uid: widget.user.uid),
          ProfilePage(user: widget.user),
        ],
      ),
      bottomNavigationBar: Container(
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
              children: [
                _NavTabItem(
                  label: AppStrings.navJobs,
                  icon: Icons.work_outline,
                  activeIcon: Icons.work,
                  isSelected: _currentIndex == 0,
                  onTap: () => _selectTab(0),
                ),
                _NavTabItem(
                  label: AppStrings.navMyApplications,
                  icon: Icons.description_outlined,
                  activeIcon: Icons.description,
                  isSelected: _currentIndex == 1,
                  onTap: () => _selectTab(1),
                ),
                BlocSelector<CampaignsCubit, CampaignsState, bool>(
                  selector: (state) => state.hasNewCampaignsBadge,
                  builder: (context, hasNewCampaigns) {
                    return _NavTabItem(
                      label: AppStrings.navCampaigns,
                      icon: Icons.card_giftcard_outlined,
                      activeIcon: Icons.card_giftcard,
                      isSelected: _currentIndex == 2,
                      showDotBadge: hasNewCampaigns,
                      onTap: () => _selectTab(2),
                    );
                  },
                ),
                BlocSelector<NotificationsCubit, NotificationsState, int>(
                  selector: (state) => state.unreadCount,
                  builder: (context, unreadCount) {
                    return _NavTabItem(
                      label: AppStrings.navNotifications,
                      icon: Icons.notifications_outlined,
                      activeIcon: Icons.notifications,
                      isSelected: _currentIndex == 3,
                      badgeCount: unreadCount,
                      onTap: () => _selectTab(3),
                    );
                  },
                ),
                _NavTabItem(
                  label: AppStrings.navProfile,
                  icon: Icons.person_outline,
                  activeIcon: Icons.person,
                  isSelected: _currentIndex == 4,
                  onTap: () => _selectTab(4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTabItem extends StatelessWidget {
  const _NavTabItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.isSelected,
    required this.onTap,
    this.showDotBadge = false,
    this.badgeCount = 0,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool isSelected;
  final VoidCallback onTap;
  final bool showDotBadge;
  final int badgeCount;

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
                  isSelected ? activeIcon : icon,
                  size: AppPaddings.iconMd,
                  color: color,
                ),
                if (badgeCount > 0)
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
                        badgeCount > 99 ? '99+' : '$badgeCount',
                        style: AppStyles.badge.copyWith(fontSize: 10),
                      ),
                    ),
                  )
                else if (showDotBadge)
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
              label,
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
