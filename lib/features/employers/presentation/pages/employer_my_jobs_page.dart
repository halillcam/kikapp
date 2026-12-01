import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../../core/widgets/segmented_tab_bar.dart';
import '../../../applications/cubit/applications_cubit.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../daily_jobs/cubit/daily_jobs_cubit.dart';
import '../../../daily_jobs/cubit/daily_jobs_state.dart';
import '../../../daily_jobs/data/models/daily_job.dart';
import '../../../jobs/cubit/jobs_cubit.dart';
import '../../../jobs/cubit/jobs_state.dart';
import '../../../jobs/data/models/job_posting.dart';
import '../../../jobs/data/models/job_status.dart';
import '../../../jobs/data/models/job_type.dart';
import '../../../professions/cubit/professions_cubit.dart';
import '../../../professions/cubit/professions_state.dart';
import '../../../professions/data/models/profession_catalog.dart';
import '../widgets/employer_job_card.dart';
import '../widgets/subscription_plans_sheet.dart';
import 'employer_job_form_page.dart';
import 'job_applicants_page.dart';

/// İş veren "İlanlarım" sekmesi (Ekran 23 — Stitch "İlanlarım" tasarımı).
///
/// 3 sekmeli yapı (`Günlük İşler`, `Part time`, `Full time`) ile ilanları
/// türe göre ayırır; her kartta `count()` başvuran sayısı, üç nokta menüsü
/// ("Düzenle", "İlanı Kapat" / "Yeniden Yayınla") ve karta tıklayınca
/// [JobApplicantsPage] ekranı açılır.
class EmployerMyJobsPage extends StatefulWidget {
  const EmployerMyJobsPage({
    super.key,
    required this.user,
  });

  final AppUser user;

  @override
  State<EmployerMyJobsPage> createState() => _EmployerMyJobsPageState();
}

class _EmployerMyJobsPageState extends State<EmployerMyJobsPage> {
  // 0: Günlük İşler, 1: Part time, 2: Full time (Teknik Doküman madde 23)
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  void _loadInitialData() {
    final profState = context.read<ProfessionsCubit>().state;
    if (profState is ProfessionsInitial) {
      context.read<ProfessionsCubit>().loadCatalog();
    }
    _loadTabData(_selectedTab);
  }

  void _loadTabData(int tabIndex, {bool refresh = false}) {
    final uid = widget.user.uid;
    switch (tabIndex) {
      case 0:
        context
            .read<DailyJobsCubit>()
            .loadEmployerDailyJobs(ownerUid: uid, refresh: refresh);
      case 1:
        context.read<JobsCubit>().loadEmployerJobs(
              ownerUid: uid,
              jobType: JobType.partTime,
              refresh: refresh,
            );
      case 2:
        context.read<JobsCubit>().loadEmployerJobs(
              ownerUid: uid,
              jobType: JobType.fullTime,
              refresh: refresh,
            );
    }
  }

  void _selectTab(int index) {
    if (_selectedTab == index) return;
    setState(() => _selectedTab = index);
    _loadTabData(index);
  }

  EmployerFormJobKind _currentFormKind() {
    return switch (_selectedTab) {
      0 => EmployerFormJobKind.daily,
      1 => EmployerFormJobKind.partTime,
      _ => EmployerFormJobKind.fullTime,
    };
  }

  Future<void> _handleCreateJob() async {
    if (!widget.user.hasActiveSubscription) {
      final outcome = await SubscriptionPlansSheet.show(
        context,
        user: widget.user,
      );
      if (outcome == EmployerSubscriptionOutcome.openCreateJob && mounted) {
        await _openJobForm(initialKind: _currentFormKind());
      }
      return;
    }

    await _openJobForm(initialKind: _currentFormKind());
  }

  Future<void> _openJobForm({
    EmployerFormJobKind initialKind = EmployerFormJobKind.fullTime,
    JobPosting? existingNormalJob,
    DailyJob? existingDailyJob,
  }) async {
    final createdKind = await Navigator.of(context).push<EmployerFormJobKind>(
      MaterialPageRoute<EmployerFormJobKind>(
        builder: (_) => EmployerJobFormPage(
          user: widget.user,
          initialKind: initialKind,
          existingNormalJob: existingNormalJob,
          existingDailyJob: existingDailyJob,
        ),
      ),
    );
    if (!mounted || createdKind == null) return;

    final nextTab = switch (createdKind) {
      EmployerFormJobKind.daily => 0,
      EmployerFormJobKind.partTime => 1,
      EmployerFormJobKind.fullTime => 2,
    };
    if (_selectedTab != nextTab) {
      setState(() => _selectedTab = nextTab);
    }
    _loadTabData(nextTab, refresh: true);
  }

  Future<void> _handleToggleNormalStatus(JobPosting job) async {
    final targetStatus =
        job.isOpen ? JobStatus.closed : JobStatus.open;

    if (targetStatus == JobStatus.open && !widget.user.hasActiveSubscription) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text(AppStrings.subscriptionRequiredForReopen)),
        );
      await SubscriptionPlansSheet.show(context, user: widget.user);
      return;
    }

    final confirmed = await ConfirmDialog.show(
      context,
      icon: job.isOpen ? Icons.block_outlined : Icons.publish_outlined,
      title: job.isOpen
          ? AppStrings.closeJobConfirmTitle
          : AppStrings.reopenJobConfirmTitle,
      body: job.isOpen
          ? AppStrings.closeJobConfirmBody
          : AppStrings.reopenJobConfirmBody,
      confirmLabel: job.isOpen
          ? AppStrings.closeJobAction
          : AppStrings.reopenJobAction,
    );
    if (!confirmed || !mounted) return;

    final ok = await context.read<JobsCubit>().setJobStatus(job.id, targetStatus);
    if (ok && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              targetStatus == JobStatus.closed
                  ? AppStrings.jobClosedSuccess
                  : AppStrings.jobReopenedSuccess,
            ),
          ),
        );
    }
  }

  Future<void> _handleToggleDailyStatus(DailyJob job) async {
    final targetStatus =
        job.isOpen ? JobStatus.closed : JobStatus.open;

    if (targetStatus == JobStatus.open && !widget.user.hasActiveSubscription) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text(AppStrings.subscriptionRequiredForReopen)),
        );
      await SubscriptionPlansSheet.show(context, user: widget.user);
      return;
    }

    final confirmed = await ConfirmDialog.show(
      context,
      icon: job.isOpen ? Icons.block_outlined : Icons.publish_outlined,
      title: job.isOpen
          ? AppStrings.closeJobConfirmTitle
          : AppStrings.reopenJobConfirmTitle,
      body: job.isOpen
          ? AppStrings.closeJobConfirmBody
          : AppStrings.reopenJobConfirmBody,
      confirmLabel: job.isOpen
          ? AppStrings.closeJobAction
          : AppStrings.reopenJobAction,
    );
    if (!confirmed || !mounted) return;

    final ok = await context
        .read<DailyJobsCubit>()
        .setDailyJobStatus(job.id, targetStatus);
    if (ok && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              targetStatus == JobStatus.closed
                  ? AppStrings.jobClosedSuccess
                  : AppStrings.jobReopenedSuccess,
            ),
          ),
        );
    }
  }

  void _ensureCountsRequested(List<String> jobIds) {
    if (jobIds.isEmpty) return;
    final appsCubit = context.read<ApplicationsCubit>();
    final countsMap = appsCubit.state.applicantCountsByJobId;
    final missing = jobIds
        .where((id) => !countsMap.containsKey(id))
        .toList(growable: false);
    if (missing.isEmpty) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final cubit = context.read<ApplicationsCubit>();
      for (final id in missing) {
        cubit.loadApplicantCount(employerUid: widget.user.uid, jobId: id);
      }
    });
  }

  ProfessionCatalog _resolveCatalog(ProfessionsState state) {
    if (state is ProfessionsLoaded) return state.catalog;
    return ProfessionCatalog.fromFallback();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = _resolveCatalog(context.watch<ProfessionsCubit>().state);
    final countsByJobId = context.select<ApplicationsCubit, Map<String, int>>(
      (c) => c.state.applicantCountsByJobId,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.navMyJobs),
        automaticallyImplyLeading: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppPaddings.md),
            child: AppButton(
              label: AppStrings.postJobButton,
              leadingIcon: Icons.add,
              isExpanded: false,
              isCompact: true,
              onPressed: _handleCreateJob,
            ),
          ),
        ],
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
              child: SegmentedTabBar(
                tabs: const [
                  AppStrings.dailyJobsTab,
                  AppStrings.partTimeLabel,
                  AppStrings.fullTimeLabel,
                ],
                selectedIndex: _selectedTab,
                onChanged: _selectTab,
              ),
            ),
            Expanded(
              child: IndexedStack(
                index: _selectedTab,
                children: [
                  _EmployerDailyJobsTab(
                    ownerUid: widget.user.uid,
                    catalog: catalog,
                    countsByJobId: countsByJobId,
                    onRequestCounts: _ensureCountsRequested,
                    onRefresh: () => context
                        .read<DailyJobsCubit>()
                        .loadEmployerDailyJobs(
                          ownerUid: widget.user.uid,
                          refresh: true,
                        ),
                    onCreate: _handleCreateJob,
                    onOpenApplicants: (job, categoryLabel) =>
                        _openApplicantsPage(
                      jobId: job.id,
                      jobTitle: job.title,
                      categoryLabel: categoryLabel,
                      isOpen: job.isOpen,
                    ),
                    onEdit: (job) => _openJobForm(existingDailyJob: job),
                    onToggleStatus: _handleToggleDailyStatus,
                  ),
                  _EmployerNormalJobsTab(
                    ownerUid: widget.user.uid,
                    jobType: JobType.partTime,
                    catalog: catalog,
                    countsByJobId: countsByJobId,
                    onRequestCounts: _ensureCountsRequested,
                    onRefresh: () => context.read<JobsCubit>().loadEmployerJobs(
                          ownerUid: widget.user.uid,
                          jobType: JobType.partTime,
                          refresh: true,
                        ),
                    onCreate: _handleCreateJob,
                    onOpenApplicants: (job, categoryLabel) =>
                        _openApplicantsPage(
                      jobId: job.id,
                      jobTitle: job.title,
                      categoryLabel: categoryLabel,
                      isOpen: job.isOpen,
                    ),
                    onEdit: (job) => _openJobForm(existingNormalJob: job),
                    onToggleStatus: _handleToggleNormalStatus,
                  ),
                  _EmployerNormalJobsTab(
                    ownerUid: widget.user.uid,
                    jobType: JobType.fullTime,
                    catalog: catalog,
                    countsByJobId: countsByJobId,
                    onRequestCounts: _ensureCountsRequested,
                    onRefresh: () => context.read<JobsCubit>().loadEmployerJobs(
                          ownerUid: widget.user.uid,
                          jobType: JobType.fullTime,
                          refresh: true,
                        ),
                    onCreate: _handleCreateJob,
                    onOpenApplicants: (job, categoryLabel) =>
                        _openApplicantsPage(
                      jobId: job.id,
                      jobTitle: job.title,
                      categoryLabel: categoryLabel,
                      isOpen: job.isOpen,
                    ),
                    onEdit: (job) => _openJobForm(existingNormalJob: job),
                    onToggleStatus: _handleToggleNormalStatus,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openApplicantsPage({
    required String jobId,
    required String jobTitle,
    required String categoryLabel,
    required bool isOpen,
  }) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => JobApplicantsPage(
          employerUid: widget.user.uid,
          jobId: jobId,
          jobTitle: jobTitle,
          jobCategorySummary: categoryLabel,
          isOpen: isOpen,
        ),
      ),
    );
    if (mounted) {
      context.read<ApplicationsCubit>().loadApplicantCount(
            employerUid: widget.user.uid,
            jobId: jobId,
            forceRefresh: true,
          );
    }
  }
}

class _EmployerDailyJobsTab extends StatelessWidget {
  const _EmployerDailyJobsTab({
    required this.ownerUid,
    required this.catalog,
    required this.countsByJobId,
    required this.onRequestCounts,
    required this.onRefresh,
    required this.onCreate,
    required this.onOpenApplicants,
    required this.onEdit,
    required this.onToggleStatus,
  });

  final String ownerUid;
  final ProfessionCatalog catalog;
  final Map<String, int> countsByJobId;
  final ValueChanged<List<String>> onRequestCounts;
  final Future<void> Function() onRefresh;
  final VoidCallback onCreate;
  final void Function(DailyJob job, String categoryLabel) onOpenApplicants;
  final ValueChanged<DailyJob> onEdit;
  final ValueChanged<DailyJob> onToggleStatus;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DailyJobsCubit, DailyJobsState>(
      builder: (context, state) {
        if (state.isLoadingEmployer && !state.hasLoadedEmployer) {
          return const LoadingView();
        }

        if (state.failure != null && state.employerJobs.isEmpty) {
          return ErrorView(
            message: state.failure!.message,
            onRetry: onRefresh,
          );
        }

        if (state.employerJobs.isEmpty) {
          return RefreshIndicator(
            onRefresh: onRefresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: AppPaddings.xxl),
                EmptyStateView(
                  icon: Icons.work_outline,
                  title: AppStrings.emptyMyJobsTitle,
                  subtitle: AppStrings.emptyMyJobsSubtitle,
                  actionLabel: AppStrings.emptyMyJobsAction,
                  onAction: onCreate,
                ),
              ],
            ),
          );
        }

        onRequestCounts(
          state.employerJobs.map((j) => j.id).toList(growable: false),
        );

        final itemCount =
            state.employerJobs.length + (state.isLoadingMoreEmployer ? 1 : 0);

        return NotificationListener<ScrollNotification>(
          onNotification: (scrollInfo) {
            if (scrollInfo.metrics.pixels >=
                    scrollInfo.metrics.maxScrollExtent - 160 &&
                state.employerHasMore &&
                !state.isLoadingMoreEmployer) {
              context
                  .read<DailyJobsCubit>()
                  .loadMoreEmployerDailyJobs(ownerUid: ownerUid);
            }
            return false;
          },
          child: RefreshIndicator(
            onRefresh: onRefresh,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppPaddings.screenList,
              itemCount: itemCount,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: AppPaddings.sm),
              itemBuilder: (context, index) {
                if (index >= state.employerJobs.length) {
                  return const LoadingView(isCompact: true);
                }

                final job = state.employerJobs[index];
                final profName =
                    catalog.findProfession(job.profession)?.name ??
                        job.profession;
                final subName =
                    catalog.findSubProfession(job.subProfession)?.name ??
                        job.subProfession;
                final categoryLabel =
                    '$profName › $subName · ${AppStrings.dailyJobLabel}';

                return EmployerJobCard.daily(
                  job: job,
                  professionLabel: profName,
                  subProfessionLabel: subName,
                  applicantCount: countsByJobId[job.id],
                  onTap: () => onOpenApplicants(job, categoryLabel),
                  onEdit: () => onEdit(job),
                  onToggleStatus: () => onToggleStatus(job),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _EmployerNormalJobsTab extends StatelessWidget {
  const _EmployerNormalJobsTab({
    required this.ownerUid,
    required this.jobType,
    required this.catalog,
    required this.countsByJobId,
    required this.onRequestCounts,
    required this.onRefresh,
    required this.onCreate,
    required this.onOpenApplicants,
    required this.onEdit,
    required this.onToggleStatus,
  });

  final String ownerUid;
  final JobType jobType;
  final ProfessionCatalog catalog;
  final Map<String, int> countsByJobId;
  final ValueChanged<List<String>> onRequestCounts;
  final Future<void> Function() onRefresh;
  final VoidCallback onCreate;
  final void Function(JobPosting job, String categoryLabel) onOpenApplicants;
  final ValueChanged<JobPosting> onEdit;
  final ValueChanged<JobPosting> onToggleStatus;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<JobsCubit, JobsState>(
      builder: (context, state) {
        final bucket = state.bucketFor(jobType);

        if (bucket.isLoading && !bucket.hasLoaded) {
          return const LoadingView();
        }

        if (state.failure != null && bucket.items.isEmpty) {
          return ErrorView(
            message: state.failure!.message,
            onRetry: onRefresh,
          );
        }

        if (bucket.items.isEmpty) {
          return RefreshIndicator(
            onRefresh: onRefresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: AppPaddings.xxl),
                EmptyStateView(
                  icon: Icons.work_outline,
                  title: AppStrings.emptyMyJobsTitle,
                  subtitle: AppStrings.emptyMyJobsSubtitle,
                  actionLabel: AppStrings.emptyMyJobsAction,
                  onAction: onCreate,
                ),
              ],
            ),
          );
        }

        onRequestCounts(
          bucket.items.map((j) => j.id).toList(growable: false),
        );

        final itemCount =
            bucket.items.length + (bucket.isLoadingMore ? 1 : 0);

        return NotificationListener<ScrollNotification>(
          onNotification: (scrollInfo) {
            if (scrollInfo.metrics.pixels >=
                    scrollInfo.metrics.maxScrollExtent - 160 &&
                bucket.hasMore &&
                !bucket.isLoadingMore) {
              context.read<JobsCubit>().loadMoreEmployerJobs(
                    ownerUid: ownerUid,
                    jobType: jobType,
                  );
            }
            return false;
          },
          child: RefreshIndicator(
            onRefresh: onRefresh,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppPaddings.screenList,
              itemCount: itemCount,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: AppPaddings.sm),
              itemBuilder: (context, index) {
                if (index >= bucket.items.length) {
                  return const LoadingView(isCompact: true);
                }

                final job = bucket.items[index];
                final profName =
                    catalog.findProfession(job.profession)?.name ??
                        job.profession;
                final subName =
                    catalog.findSubProfession(job.subProfession)?.name ??
                        job.subProfession;
                final categoryLabel =
                    '$profName › $subName · ${job.jobType.displayName}';

                return EmployerJobCard.normal(
                  job: job,
                  professionLabel: profName,
                  subProfessionLabel: subName,
                  applicantCount: countsByJobId[job.id],
                  onTap: () => onOpenApplicants(job, categoryLabel),
                  onEdit: () => onEdit(job),
                  onToggleStatus: () => onToggleStatus(job),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
