import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/auth/cubit/auth_cubit.dart';
import '../../features/auth/cubit/auth_state.dart';
import '../../features/auth/data/models/app_user.dart';
import '../../features/campaigns/cubit/campaigns_cubit.dart';
import '../../features/campaigns/presentation/pages/campaigns_page.dart';
import '../../features/employers/presentation/pages/employer_account_page.dart';
import '../../features/employers/presentation/pages/employer_job_form_page.dart';
import '../../features/employers/presentation/pages/employer_my_jobs_page.dart';
import '../../features/employers/presentation/pages/registered_job_seekers_page.dart';
import '../../features/employers/presentation/widgets/subscription_plans_sheet.dart';
import '../../features/notifications/cubit/notifications_cubit.dart';
import '../../features/notifications/presentation/pages/notifications_page.dart';
import '../constants/strings.dart';
import '../widgets/app_bottom_nav_bar.dart';

/// İş Veren 5 sekmeli ana kabuk ekranı (`IndexedStack`).
///
/// Sekmeler: `İlanlarım`, `İş Arayanlar`, `Kampanyalar` (yeni kampanya nokta
/// rozeti), `Bildirimler` (okunmamış sayısı rozeti) ve `Hesap`.
/// Abonesiz girişte ilk karede abonelik planları popup'ını (`Ekran 18`) açar.
class EmployerShell extends StatefulWidget {
  const EmployerShell({
    super.key,
    required this.user,
  });

  final AppUser user;

  @override
  State<EmployerShell> createState() => _EmployerShellState();
}

class _EmployerShellState extends State<EmployerShell> {
  static const int _myJobsTabIndex = 0;
  static const int _campaignsTabIndex = 2;

  int _currentIndex = _myJobsTabIndex;
  bool _didPromptInitialSubscription = false;

  @override
  void initState() {
    super.initState();
    context
        .read<CampaignsCubit>()
        .checkHasNewCampaigns(widget.user.campaignsSeenAt);
    context.read<NotificationsCubit>().refreshUnreadCount(widget.user.uid);

    if (!widget.user.hasActiveSubscription) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _promptInitialSubscriptionIfNeeded();
      });
    }
  }

  Future<void> _promptInitialSubscriptionIfNeeded() async {
    if (!mounted ||
        _didPromptInitialSubscription ||
        widget.user.hasActiveSubscription) {
      return;
    }
    _didPromptInitialSubscription = true;

    final outcome = await SubscriptionPlansSheet.show(
      context,
      user: widget.user,
    );
    if (!mounted || outcome != EmployerSubscriptionOutcome.openCreateJob) {
      return;
    }

    await _openCreateJobFlow();
  }

  Future<void> _openCreateJobFlow() async {
    if (!mounted) return;
    _selectTab(_myJobsTabIndex);
    final authState = context.read<AuthCubit>().state;
    final activeUser =
        authState is AuthAuthenticatedEmployer ? authState.user : widget.user;
    await Navigator.of(context).push(
      MaterialPageRoute<EmployerFormJobKind>(
        builder: (_) => EmployerJobFormPage(user: activeUser),
      ),
    );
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
          EmployerMyJobsPage(user: widget.user),
          RegisteredJobSeekersPage(
            user: widget.user,
            onOpenCreateJob: _openCreateJobFlow,
          ),
          const CampaignsPage(),
          NotificationsPage(uid: widget.user.uid),
          EmployerAccountPage(
            user: widget.user,
            onOpenCreateJob: _openCreateJobFlow,
          ),
        ],
      ),
      bottomNavigationBar: AppBottomNavBar(
        currentIndex: _currentIndex,
        onSelect: _selectTab,
        tabs: [
          const AppBottomNavTab(
            label: AppStrings.navMyJobs,
            icon: Icons.work_outline,
            activeIcon: Icons.work,
          ),
          const AppBottomNavTab(
            label: AppStrings.navJobSeekers,
            icon: Icons.people_outline,
            activeIcon: Icons.people,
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
            label: AppStrings.navAccount,
            icon: Icons.person_outline,
            activeIcon: Icons.person,
          ),
        ],
      ),
    );
  }
}
