import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/applications/presentation/pages/my_applications_page.dart';
import '../../features/auth/data/models/app_user.dart';
import '../../features/campaigns/cubit/campaigns_cubit.dart';
import '../../features/campaigns/presentation/pages/campaigns_page.dart';
import '../../features/daily_jobs/cubit/daily_jobs_cubit.dart';
import '../../features/jobs/cubit/jobs_cubit.dart';
import '../../features/jobs/data/models/job_posting.dart';
import '../../features/jobs/presentation/pages/jobs_feed_page.dart';
import '../../features/notifications/cubit/notifications_cubit.dart';
import '../../features/notifications/presentation/pages/notifications_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../constants/strings.dart';
import '../services/jobs_local_cache.dart';
import '../widgets/app_bottom_nav_bar.dart';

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

    if (index == _jobsTabIndex) {
      final expectedKeys = JobsLocalCache.normalizeKeys(
        widget.user.interestKeys,
      );
      final jobsCubit = context.read<JobsCubit>();
      final dailyCubit = context.read<DailyJobsCubit>();
      if (!JobPosting.areTagsEqual(
        jobsCubit.state.feedInterestKeys,
        expectedKeys,
      )) {
        jobsCubit.loadFeed(interestKeys: expectedKeys);
      }
      final currentDailyKeys = dailyCubit.state.feedInterestKeys ?? const [];
      if (!JobPosting.areTagsEqual(currentDailyKeys, expectedKeys)) {
        dailyCubit.loadFeed(interestKeys: expectedKeys);
      }
    }

    if (index == _campaignsTabIndex) {
      final hasNew = context.read<CampaignsCubit>().state.hasNewCampaignsBadge;
      if (hasNew) {
        context.read<CampaignsCubit>().markCampaignsSeen(widget.user.uid);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasNewCampaigns = context.select<CampaignsCubit, bool>(
      (cubit) => cubit.state.hasNewCampaignsBadge,
    );
    final unreadCount = context.select<NotificationsCubit, int>(
      (cubit) => cubit.state.unreadCount,
    );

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
      bottomNavigationBar: AppBottomNavBar(
        currentIndex: _currentIndex,
        onSelect: _selectTab,
        tabs: [
          const AppBottomNavTab(
            label: AppStrings.navJobs,
            icon: Icons.work_outline,
            activeIcon: Icons.work,
          ),
          const AppBottomNavTab(
            label: AppStrings.navMyApplications,
            icon: Icons.description_outlined,
            activeIcon: Icons.description,
          ),
          AppBottomNavTab(
            label: AppStrings.navCampaigns,
            icon: Icons.card_giftcard_outlined,
            activeIcon: Icons.card_giftcard,
            showDotBadge: hasNewCampaigns,
          ),
          AppBottomNavTab(
            label: AppStrings.navNotifications,
            icon: Icons.notifications_outlined,
            activeIcon: Icons.notifications,
            badgeCount: unreadCount,
          ),
          const AppBottomNavTab(
            label: AppStrings.navProfile,
            icon: Icons.person_outline,
            activeIcon: Icons.person,
          ),
        ],
      ),
    );
  }
}
