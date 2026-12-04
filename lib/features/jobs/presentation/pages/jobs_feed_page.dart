import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/services/jobs_local_cache.dart';
import '../../../../core/widgets/daily_job_card.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/job_card.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../../core/widgets/segmented_tab_bar.dart';
import '../../../applications/cubit/applications_cubit.dart';
import '../../../auth/cubit/auth_cubit.dart';
import '../../../auth/cubit/auth_state.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../daily_jobs/cubit/daily_jobs_cubit.dart';
import '../../../daily_jobs/cubit/daily_jobs_state.dart';
import '../../../daily_jobs/presentation/pages/daily_job_detail_page.dart';
import '../../../professions/cubit/professions_cubit.dart';
import '../../../professions/cubit/professions_state.dart';
import '../../../professions/data/models/profession_catalog.dart';
import '../../../professions/presentation/pages/profession_selection_page.dart';
import '../../cubit/jobs_cubit.dart';
import '../../cubit/jobs_state.dart';
import '../../data/models/job_posting.dart';
import 'job_detail_page.dart';

/// İş Arayan "İlanlar" sekmesi (Ekran 7 Normal İlanlar + Ekran 12 Günlük İşler).
///
/// Üstte `İş İlanları` / `Günlük İşler` segment sekmeleri, altında seçili
/// meslek/alt kategori özeti + "Düzenle" bağlantısı ve sayfalamalı + pull-to-refresh
/// ilan listesi yer alır. `IndexedStack` ile iki alt liste state'ini korur.
class JobsFeedPage extends StatefulWidget {
  const JobsFeedPage({
    super.key,
    required this.currentUser,
  });

  final AppUser currentUser;

  @override
  State<JobsFeedPage> createState() => _JobsFeedPageState();
}

class _JobsFeedPageState extends State<JobsFeedPage> {
  int _selectedSegment = 0;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void didUpdateWidget(covariant JobsFeedPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldKeys =
        JobsLocalCache.normalizeKeys(oldWidget.currentUser.interestKeys);
    final newKeys =
        JobsLocalCache.normalizeKeys(widget.currentUser.interestKeys);
    if (!JobPosting.areTagsEqual(oldKeys, newKeys)) {
      context.read<JobsCubit>().loadFeed(
            interestKeys: newKeys,
            refresh: true,
          );
      context.read<DailyJobsCubit>().loadFeed(
            interestKeys: newKeys,
            refresh: true,
          );
    }
  }

  void _loadInitialData() {
    final keys = widget.currentUser.interestKeys;
    context.read<JobsCubit>().loadFeed(interestKeys: keys);
    context.read<DailyJobsCubit>().loadFeed(interestKeys: keys);
    context.read<ApplicationsCubit>().loadAppliedJobIds(widget.currentUser.uid);

    final profState = context.read<ProfessionsCubit>().state;
    if (profState is ProfessionsInitial) {
      context.read<ProfessionsCubit>().loadCatalog(
            initialProfessions: widget.currentUser.professions,
            initialSubProfessions: widget.currentUser.subProfessions,
          );
    }
  }

  ProfessionCatalog _resolveCatalog(ProfessionsState state) {
    if (state is ProfessionsLoaded) return state.catalog;
    return ProfessionCatalog.fromFallback();
  }

  Future<void> _openProfessionEditor() async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ProfessionSelectionPage(
          uid: widget.currentUser.uid,
          initialProfessions: widget.currentUser.professions,
          initialSubProfessions: widget.currentUser.subProfessions,
          isOnboarding: false,
        ),
      ),
    );
    if (updated == true && mounted) {
      final authState = context.read<AuthCubit>().state;
      final latestKeys = authState is AuthAuthenticatedJobSeeker
          ? authState.user.interestKeys
          : widget.currentUser.interestKeys;
      context.read<JobsCubit>().loadFeed(
            interestKeys: latestKeys,
            refresh: true,
          );
      context.read<DailyJobsCubit>().loadFeed(
            interestKeys: latestKeys,
            refresh: true,
          );
    }
  }

  List<String> _buildFilterChipLabels(ProfessionCatalog catalog) {
    final chips = <String>[];
    for (final profId in widget.currentUser.professions) {
      final profName = catalog.findProfession(profId)?.name ?? profId;
      final matchingSubs = widget.currentUser.subProfessions
          .where((subId) => subId.startsWith('$profId.'))
          .toList(growable: false);
      if (matchingSubs.isEmpty) {
        chips.add(profName);
      } else {
        for (final subId in matchingSubs) {
          final subName = catalog.findSubProfession(subId)?.name ?? subId;
          chips.add('$profName › $subName');
        }
      }
    }
    return chips;
  }

  @override
  Widget build(BuildContext context) {
    final catalog = _resolveCatalog(context.watch<ProfessionsCubit>().state);
    final appliedIds = context.watch<ApplicationsCubit>().state.appliedJobIds;
    final filterChips = _buildFilterChipLabels(catalog);

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.jobsFeedHeading),
        automaticallyImplyLeading: false,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(AppPaddings.dividerThickness),
          child: Divider(),
        ),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppPaddings.lg,
                AppPaddings.md,
                AppPaddings.lg,
                AppPaddings.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SegmentedTabBar(
                    tabs: const [
                      AppStrings.jobsTopTabNormal,
                      AppStrings.jobsTopTabDaily,
                    ],
                    selectedIndex: _selectedSegment,
                    onChanged: (index) =>
                        setState(() => _selectedSegment = index),
                  ),
                  if (filterChips.isNotEmpty) ...[
                    const SizedBox(height: AppPaddings.sm),
                    Wrap(
                      spacing: AppPaddings.xs,
                      runSpacing: AppPaddings.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ...filterChips.map(
                          (chipLabel) => Container(
                            padding: AppPaddings.chip,
                            decoration: AppStyles.pillDecoration,
                            child: Text(
                              chipLabel,
                              style: AppStyles.labelMedium.copyWith(
                                color: AppStyles.titleSmall.color,
                              ),
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: _openProfessionEditor,
                          borderRadius: AppPaddings.borderRadiusXs,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppPaddings.xxs,
                              vertical: AppPaddings.xxs,
                            ),
                            child: Text(
                              AppStrings.editAction,
                              style: AppStyles.link.copyWith(
                                fontSize: AppStyles.labelMedium.fontSize,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: IndexedStack(
                index: _selectedSegment,
                children: [
                  _NormalJobsList(
                    currentUser: widget.currentUser,
                    catalog: catalog,
                    appliedIds: appliedIds,
                    onEditProfessions: _openProfessionEditor,
                  ),
                  _DailyJobsList(
                    currentUser: widget.currentUser,
                    catalog: catalog,
                    appliedIds: appliedIds,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NormalJobsList extends StatelessWidget {
  const _NormalJobsList({
    required this.currentUser,
    required this.catalog,
    required this.appliedIds,
    required this.onEditProfessions,
  });

  final AppUser currentUser;
  final ProfessionCatalog catalog;
  final Set<String> appliedIds;
  final VoidCallback onEditProfessions;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<JobsCubit, JobsState>(
      builder: (context, state) {
        if (state.isLoadingFeed && !state.hasLoadedFeed) {
          return const LoadingView();
        }

        if (state.failure != null && state.feedJobs.isEmpty) {
          return ErrorView(
            message: state.failure!.message,
            onRetry: () => context
                .read<JobsCubit>()
                .refreshFeed(interestKeys: currentUser.interestKeys),
          );
        }

        if (state.feedJobs.isEmpty) {
          return RefreshIndicator(
            onRefresh: () => context
                .read<JobsCubit>()
                .refreshFeed(interestKeys: currentUser.interestKeys),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: AppPaddings.xxl),
                EmptyStateView(
                  icon: Icons.work_outline,
                  title: AppStrings.emptyJobsTitle,
                  subtitle: AppStrings.emptyJobsSubtitle,
                  actionLabel: AppStrings.emptyJobsAction,
                  onAction: onEditProfessions,
                ),
              ],
            ),
          );
        }

        final itemCount =
            state.feedJobs.length + (state.isLoadingMoreFeed ? 1 : 0);

        return NotificationListener<ScrollNotification>(
          onNotification: (scrollInfo) {
            if (scrollInfo.metrics.pixels >=
                    scrollInfo.metrics.maxScrollExtent - 160 &&
                state.feedHasMore &&
                !state.isLoadingMoreFeed) {
              context.read<JobsCubit>().loadMoreFeed();
            }
            return false;
          },
          child: RefreshIndicator(
            onRefresh: () => context
                .read<JobsCubit>()
                .refreshFeed(interestKeys: currentUser.interestKeys),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppPaddings.screenList,
              itemCount: itemCount,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: AppPaddings.sm),
              itemBuilder: (context, index) {
                if (index >= state.feedJobs.length) {
                  return const LoadingView(isCompact: true);
                }

                final job = state.feedJobs[index];
                final profName =
                    catalog.findProfession(job.profession)?.name ??
                        job.profession;
                final subName =
                    catalog.findSubProfession(job.subProfession)?.name ??
                        job.subProfession;

                return JobCard(
                  job: job,
                  professionLabel: profName,
                  subProfessionLabel: subName,
                  hasApplied: appliedIds.contains(job.id),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => JobDetailPage(
                          job: job,
                          currentUser: currentUser,
                          professionLabel: profName,
                          subProfessionLabel: subName,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _DailyJobsList extends StatelessWidget {
  const _DailyJobsList({
    required this.currentUser,
    required this.catalog,
    required this.appliedIds,
  });

  final AppUser currentUser;
  final ProfessionCatalog catalog;
  final Set<String> appliedIds;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DailyJobsCubit, DailyJobsState>(
      builder: (context, state) {
        if (state.isLoadingFeed && !state.hasLoadedFeed) {
          return const LoadingView();
        }

        if (state.failure != null && state.feedJobs.isEmpty) {
          return ErrorView(
            message: state.failure!.message,
            onRetry: () => context
                .read<DailyJobsCubit>()
                .refreshFeed(interestKeys: currentUser.interestKeys),
          );
        }

        if (state.feedJobs.isEmpty) {
          return RefreshIndicator(
            onRefresh: () => context
                .read<DailyJobsCubit>()
                .refreshFeed(interestKeys: currentUser.interestKeys),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(height: AppPaddings.xxl),
                EmptyStateView(
                  icon: Icons.event_available_outlined,
                  title: AppStrings.emptyDailyJobsTitle,
                  subtitle: AppStrings.emptyDailyJobsSubtitle,
                ),
              ],
            ),
          );
        }

        final itemCount =
            state.feedJobs.length + (state.isLoadingMoreFeed ? 1 : 0);

        return NotificationListener<ScrollNotification>(
          onNotification: (scrollInfo) {
            if (scrollInfo.metrics.pixels >=
                    scrollInfo.metrics.maxScrollExtent - 160 &&
                state.feedHasMore &&
                !state.isLoadingMoreFeed) {
              context.read<DailyJobsCubit>().loadMoreFeed();
            }
            return false;
          },
          child: RefreshIndicator(
            onRefresh: () => context
                .read<DailyJobsCubit>()
                .refreshFeed(interestKeys: currentUser.interestKeys),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppPaddings.screenList,
              itemCount: itemCount,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: AppPaddings.sm),
              itemBuilder: (context, index) {
                if (index >= state.feedJobs.length) {
                  return const LoadingView(isCompact: true);
                }

                final job = state.feedJobs[index];
                final profName =
                    catalog.findProfession(job.profession)?.name ??
                        job.profession;
                final subName =
                    catalog.findSubProfession(job.subProfession)?.name ??
                        job.subProfession;

                return DailyJobCard(
                  job: job,
                  professionLabel: profName,
                  subProfessionLabel: subName,
                  hasApplied: appliedIds.contains(job.id),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => DailyJobDetailPage(
                          job: job,
                          currentUser: currentUser,
                          professionLabel: profName,
                          subProfessionLabel: subName,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }
}
