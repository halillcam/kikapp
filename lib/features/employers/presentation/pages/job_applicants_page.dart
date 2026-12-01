import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../applications/cubit/applications_cubit.dart';
import '../../../applications/cubit/applications_state.dart';
import '../../../applications/data/models/application_status.dart';
import '../../../applications/data/models/job_application.dart';
import '../../../professions/cubit/professions_cubit.dart';
import '../../../professions/cubit/professions_state.dart';
import '../../../professions/data/models/profession_catalog.dart';
import '../widgets/applicant_list_card.dart';
import 'applicant_review_page.dart';

/// İş verenin seçtiği ilana gelen başvuruları listelediği ekran (Ekran 22).
///
/// v1 kuralı gereği yanıtlanmamış (`Beklemede`) başvuru varken kullanıcının
/// bu ekrandan geri çıkması [PopScope] ile engellenir ve uyarı diyaloğu
/// gösterilir. Tüm bekleyen başvurular onaylandığında veya reddedildiğinde
/// geri çıkış serbest kalır.
class JobApplicantsPage extends StatefulWidget {
  const JobApplicantsPage({
    super.key,
    required this.employerUid,
    required this.jobId,
    required this.jobTitle,
    required this.jobCategorySummary,
    required this.isOpen,
  });

  final String employerUid;
  final String jobId;
  final String jobTitle;
  final String jobCategorySummary;
  final bool isOpen;

  @override
  State<JobApplicantsPage> createState() => _JobApplicantsPageState();
}

class _JobApplicantsPageState extends State<JobApplicantsPage> {
  @override
  void initState() {
    super.initState();
    context.read<ApplicationsCubit>().loadJobApplicants(
          employerUid: widget.employerUid,
          jobId: widget.jobId,
          refresh: true,
        );
    final profState = context.read<ProfessionsCubit>().state;
    if (profState is ProfessionsInitial) {
      context.read<ProfessionsCubit>().loadCatalog();
    }
  }

  ProfessionCatalog _resolveCatalog(ProfessionsState state) {
    if (state is ProfessionsLoaded) return state.catalog;
    return ProfessionCatalog.fromFallback();
  }

  Future<void> _showPendingExitWarning() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: AppPaddings.dialogInset,
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: AppPaddings.borderRadiusLg,
          side: const BorderSide(
            color: AppColors.border,
            width: AppPaddings.borderWidth,
          ),
        ),
        child: Padding(
          padding: AppPaddings.dialog,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: AppPaddings.avatarSm,
                  height: AppPaddings.avatarSm,
                  decoration: const BoxDecoration(
                    color: AppColors.surfaceVariant,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.pending_actions_outlined,
                    size: AppPaddings.iconMenu,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: AppPaddings.md),
              Text(
                AppStrings.pendingApplicantsExitTitle,
                style: AppStyles.titleMedium,
              ),
              const SizedBox(height: AppPaddings.xs),
              Text(
                AppStrings.pendingApplicantsExitBody,
                style: AppStyles.bodySmall,
              ),
              const SizedBox(height: AppPaddings.lg),
              AppButton(
                label: AppStrings.backToApplicantsButton,
                isCompact: true,
                onPressed: () => Navigator.of(dialogContext).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openApplicantReview(JobApplication application) async {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final decidedStatus = await Navigator.of(context).push<ApplicationStatus>(
      MaterialPageRoute<ApplicationStatus>(
        builder: (_) => ApplicantReviewPage(application: application),
      ),
    );
    if (!mounted || decidedStatus == null) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            decidedStatus == ApplicationStatus.approved
                ? AppStrings.applicationApprovedSuccess
                : AppStrings.applicationRejectedSuccess,
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final catalog = _resolveCatalog(context.watch<ProfessionsCubit>().state);

    return BlocBuilder<ApplicationsCubit, ApplicationsState>(
      builder: (context, state) {
        final applicants = state.jobApplicants
            .where((item) => item.jobId == widget.jobId)
            .toList(growable: false);
        final isInitialLoading = state.isLoadingApplicants && applicants.isEmpty;
        final isCurrentJobLoaded =
            !state.isLoadingApplicants && state.activeJobId == widget.jobId;
        final pendingCount =
            applicants.where((item) => item.isPending).length;
        final hasBlockingPending = isCurrentJobLoaded && pendingCount > 0;

        return PopScope(
          canPop: !hasBlockingPending,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && hasBlockingPending) {
              _showPendingExitWarning();
            }
          },
          child: Scaffold(
            appBar: AppBar(
              title: const Text(AppStrings.applicantsShortTitle),
              leading: IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back),
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              ),
              bottom: const PreferredSize(
                preferredSize: Size.fromHeight(AppPaddings.dividerThickness),
                child: Divider(),
              ),
            ),
            body: SafeArea(
              child: _buildBody(
                context,
                state: state,
                applicants: applicants,
                isInitialLoading: isInitialLoading,
                pendingCount: pendingCount,
                catalog: catalog,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context, {
    required ApplicationsState state,
    required List<JobApplication> applicants,
    required bool isInitialLoading,
    required int pendingCount,
    required ProfessionCatalog catalog,
  }) {
    if (isInitialLoading) {
      return const LoadingView();
    }

    if (state.failure != null && applicants.isEmpty) {
      return ErrorView(
        message: state.failure!.message,
        onRetry: () => context.read<ApplicationsCubit>().loadJobApplicants(
              employerUid: widget.employerUid,
              jobId: widget.jobId,
              refresh: true,
            ),
      );
    }

    if (applicants.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => context.read<ApplicationsCubit>().loadJobApplicants(
              employerUid: widget.employerUid,
              jobId: widget.jobId,
              refresh: true,
            ),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppPaddings.screenList,
          children: [
            _JobSummaryHeader(
              title: widget.jobTitle,
              categorySummary: widget.jobCategorySummary,
              isOpen: widget.isOpen,
              applicantCount: 0,
            ),
            const SizedBox(height: AppPaddings.xxl),
            const EmptyStateView(
              icon: Icons.people_outline,
              title: AppStrings.emptyApplicantsTitle,
              subtitle: AppStrings.emptyApplicantsSubtitle,
            ),
          ],
        ),
      );
    }

    final hasHeaderBanner = pendingCount > 0;
    final headerCount = hasHeaderBanner ? 3 : 2;
    final totalCount =
        headerCount + applicants.length + (state.isLoadingMoreApplicants ? 1 : 0);

    return NotificationListener<ScrollNotification>(
      onNotification: (scrollInfo) {
        if (scrollInfo.metrics.pixels >=
                scrollInfo.metrics.maxScrollExtent - 160 &&
            state.applicantsHasMore &&
            !state.isLoadingMoreApplicants) {
          context.read<ApplicationsCubit>().loadMoreJobApplicants(
                employerUid: widget.employerUid,
                jobId: widget.jobId,
              );
        }
        return false;
      },
      child: RefreshIndicator(
        onRefresh: () => context.read<ApplicationsCubit>().loadJobApplicants(
              employerUid: widget.employerUid,
              jobId: widget.jobId,
              refresh: true,
            ),
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppPaddings.screenList,
          itemCount: totalCount,
          separatorBuilder: (_, _) => const SizedBox(height: AppPaddings.sm),
          itemBuilder: (context, index) {
            if (index == 0) {
              return _JobSummaryHeader(
                title: widget.jobTitle,
                categorySummary: widget.jobCategorySummary,
                isOpen: widget.isOpen,
                applicantCount: applicants.length,
              );
            }

            if (hasHeaderBanner && index == 1) {
              return Container(
                padding: AppPaddings.cardCompact,
                decoration: AppStyles.infoBannerDecoration,
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline,
                      size: AppPaddings.iconSm,
                      color: AppColors.textPrimary,
                    ),
                    const SizedBox(width: AppPaddings.xs),
                    Expanded(
                      child: Text(
                        AppStrings.pendingApplicantsBanner(pendingCount),
                        style: AppStyles.labelMedium.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }

            if (index == headerCount - 1) {
              return Padding(
                padding: const EdgeInsets.only(top: AppPaddings.xs),
                child: Text(
                  AppStrings.applicantListSection,
                  style: AppStyles.sectionLabel,
                ),
              );
            }

            final applicantIndex = index - headerCount;
            if (applicantIndex >= applicants.length) {
              return const LoadingView(isCompact: true);
            }

            final application = applicants[applicantIndex];
            return ApplicantListCard(
              application: application,
              catalog: catalog,
              onTap: () => _openApplicantReview(application),
            );
          },
        ),
      ),
    );
  }
}

class _JobSummaryHeader extends StatelessWidget {
  const _JobSummaryHeader({
    required this.title,
    required this.categorySummary,
    required this.isOpen,
    required this.applicantCount,
  });

  final String title;
  final String categorySummary;
  final bool isOpen;
  final int applicantCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: AppPaddings.card,
      decoration: AppStyles.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusBadge(
                label: isOpen
                    ? AppStrings.jobStatusOpen
                    : AppStrings.jobStatusClosed,
                tone: isOpen
                    ? StatusBadgeTone.solidDark
                    : StatusBadgeTone.outlined,
              ),
              const SizedBox(width: AppPaddings.xs),
              Expanded(
                child: Text(
                  AppStrings.applicantCountText(applicantCount),
                  style: AppStyles.labelSmall,
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppPaddings.sm),
          Text(title, style: AppStyles.titleMedium),
          if (categorySummary.isNotEmpty) ...[
            const SizedBox(height: AppPaddings.xxs),
            Text(categorySummary, style: AppStyles.bodySmall),
          ],
        ],
      ),
    );
  }
}
