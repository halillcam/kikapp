import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/daily_job_card.dart';
import '../../../../core/widgets/profile_card.dart';
import '../../../applications/cubit/applications_cubit.dart';
import '../../../applications/cubit/applications_state.dart';
import '../../../auth/cubit/auth_cubit.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../reports/data/models/report_job_type.dart';
import '../../../reports/presentation/widgets/report_job_bottom_sheet.dart';
import '../../cubit/daily_jobs_cubit.dart';
import '../../cubit/daily_jobs_state.dart';
import '../../data/models/daily_job.dart';
import '../widgets/daily_job_apply_dialog.dart';

/// Günlük iş detay ekranı (Ekran 13 — Stitch ekran 19-20 tasarımı).
///
/// Günlük bütçe, konum, saat aralığı ve gereksinim onay listesini gösterir.
/// Tüm gereksinim kutuları işaretlendiğinde "Başvur" butonu aktif olur.
class DailyJobDetailPage extends StatefulWidget {
  const DailyJobDetailPage({
    super.key,
    required this.job,
    required this.currentUser,
    required this.professionLabel,
    this.subProfessionLabel,
  });

  final DailyJob job;
  final AppUser currentUser;
  final String professionLabel;
  final String? subProfessionLabel;

  @override
  State<DailyJobDetailPage> createState() => _DailyJobDetailPageState();
}

class _DailyJobDetailPageState extends State<DailyJobDetailPage> {
  @override
  void initState() {
    super.initState();
    context.read<DailyJobsCubit>().selectDailyJob(widget.job);
  }

  Future<void> _handleReport() async {
    final reported = await ReportJobBottomSheet.show(
      context,
      jobId: widget.job.id,
      jobType: ReportJobType.daily,
      reporterUid: widget.currentUser.uid,
    );
    if (reported == true && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text(AppStrings.reportSuccessMessage)),
        );
    }
  }

  Future<void> _handleApply() async {
    final applicationsCubit = context.read<ApplicationsCubit>();
    final authCubit = context.read<AuthCubit>();

    final check = applicationsCubit.checkDailyApplicantInfo(
      fullName: widget.currentUser.fullName,
      phone: widget.currentUser.phone,
    );

    final result = await DailyJobApplyDialog.show(
      context,
      jobTitle: widget.job.title,
      existingFullName: widget.currentUser.fullName,
      existingPhone: widget.currentUser.phone,
      applicantCheck: check,
    );
    if (result == null || !mounted) return;

    final applied = await applicationsCubit.applyToDailyJob(
      jobId: widget.job.id,
      applicantUid: widget.currentUser.uid,
      employerUid: widget.job.ownerUid,
      jobTitle: widget.job.title,
      fullName: result.fullName,
      phone: result.phone,
      professions: widget.currentUser.professions,
      shareConsentAccepted: true,
    );

    if (!mounted) return;
    if (applied) {
      if (!check.isComplete) {
        await authCubit.refreshUserProfile();
      }
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(AppStrings.applicationSubmittedSuccess),
            ),
          );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final job = widget.job;
    final categoryLabel = widget.subProfessionLabel != null &&
            widget.subProfessionLabel!.trim().isNotEmpty
        ? '${widget.professionLabel} › ${widget.subProfessionLabel!.trim()}'
        : widget.professionLabel;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.dailyJobDetailTitle),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'report') _handleReport();
            },
            itemBuilder: (_) => [
              const PopupMenuItem<String>(
                value: 'report',
                child: Row(
                  children: [
                    Icon(
                      Icons.flag_outlined,
                      size: AppPaddings.iconSm,
                      color: AppColors.textPrimary,
                    ),
                    SizedBox(width: AppPaddings.xs),
                    Text(AppStrings.reportJobMenuItem),
                  ],
                ),
              ),
            ],
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(AppPaddings.dividerThickness),
          child: Divider(),
        ),
      ),
      body: BlocConsumer<ApplicationsCubit, ApplicationsState>(
        listener: (context, state) {
          if (state.failure != null) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text(state.failure!.message)),
              );
            context.read<ApplicationsCubit>().clearTransientStatus();
          }
        },
        builder: (context, appState) {
          final hasApplied = appState.hasApplied(job.id);

          return BlocBuilder<DailyJobsCubit, DailyJobsState>(
            builder: (context, dailyState) {
              final canApply = dailyState.canApplyToSelectedJob;

              return SafeArea(
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: AppPaddings.screenList,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(job.title, style: AppStyles.headline),
                            const SizedBox(height: AppPaddings.sm),
                            Wrap(
                              spacing: AppPaddings.xs,
                              runSpacing: AppPaddings.xs,
                              children: [
                                Container(
                                  padding: AppPaddings.chip,
                                  decoration: AppStyles.outlinedTagDecoration,
                                  child: Text(
                                    categoryLabel,
                                    style: AppStyles.labelMedium.copyWith(
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: AppPaddings.chip,
                                  decoration: AppStyles.filledTagDecoration,
                                  child: Text(
                                    AppStrings.dailyJobTag,
                                    style: AppStyles.labelMedium.copyWith(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                if (job.requiresSkills)
                                  Container(
                                    padding: AppPaddings.chip,
                                    decoration: AppStyles.outlinedTagDecoration,
                                    child: Text(
                                      AppStrings.jobRequiresSkillsBadge,
                                      style: AppStyles.labelMedium.copyWith(
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: AppPaddings.lg),
                            ProfileCard(
                              child: Column(
                                children: [
                                  _DetailIconRow(
                                    icon: Icons.payments_outlined,
                                    label: AppStrings.dailyBudgetLabel,
                                    value: DailyJobCard.formatBudget(
                                      job.dailyBudget,
                                    ),
                                  ),
                                  if (job.location.isNotEmpty) ...[
                                    const Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: AppPaddings.sm,
                                      ),
                                      child: Divider(),
                                    ),
                                    _DetailIconRow(
                                      icon: Icons.location_on_outlined,
                                      label: AppStrings.locationLabel,
                                      value: job.location,
                                    ),
                                  ],
                                  if (job.timeRange.isNotEmpty) ...[
                                    const Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: AppPaddings.sm,
                                      ),
                                      child: Divider(),
                                    ),
                                    _DetailIconRow(
                                      icon: Icons.schedule_outlined,
                                      label: AppStrings.timeRangeLabel,
                                      value: job.timeRange,
                                    ),
                                  ],
                                  if (job.requiresSkills &&
                                      job.requiredSkills.isNotEmpty) ...[
                                    const Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: AppPaddings.sm,
                                      ),
                                      child: Divider(),
                                    ),
                                    _DetailIconRow(
                                      icon: Icons.code_outlined,
                                      label: AppStrings.jobRequiredSkillsSection,
                                      value: job.requiredSkills,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            if (job.requirements.isNotEmpty) ...[
                              const SizedBox(height: AppPaddings.lg),
                              ProfileCard(
                                title: AppStrings.requirementsTitle,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      AppStrings.requirementsCheckHint,
                                      style: AppStyles.bodySmall,
                                    ),
                                    const SizedBox(height: AppPaddings.sm),
                                    ...List.generate(
                                      job.requirements.length,
                                      (index) {
                                        final isChecked = dailyState
                                            .isRequirementChecked(index);
                                        final requirement =
                                            job.requirements[index];

                                        return Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: AppPaddings.xs,
                                          ),
                                          child: InkWell(
                                            onTap: hasApplied
                                                ? null
                                                : () => context
                                                    .read<DailyJobsCubit>()
                                                    .toggleRequirement(index),
                                            borderRadius:
                                                AppPaddings.borderRadiusMd,
                                            child: Container(
                                              padding: AppPaddings.listItem,
                                              decoration: BoxDecoration(
                                                color: isChecked
                                                    ? AppColors.surfaceLow
                                                    : AppColors.surface,
                                                borderRadius:
                                                    AppPaddings.borderRadiusMd,
                                                border: Border.all(
                                                  color: isChecked
                                                      ? AppColors.primary
                                                      : AppColors.border,
                                                  width: isChecked
                                                      ? AppPaddings
                                                          .borderWidthThick
                                                      : AppPaddings.borderWidth,
                                                ),
                                              ),
                                              child: Row(
                                                children: [
                                                  Container(
                                                    width: AppPaddings
                                                        .checkboxSize,
                                                    height: AppPaddings
                                                        .checkboxSize,
                                                    decoration: BoxDecoration(
                                                      color: isChecked
                                                          ? AppColors.primary
                                                          : AppColors.surface,
                                                      borderRadius: AppPaddings
                                                          .borderRadiusXs,
                                                      border: Border.all(
                                                        color: isChecked
                                                            ? AppColors.primary
                                                            : AppColors
                                                                .borderStrong,
                                                        width: AppPaddings
                                                            .borderWidthThick,
                                                      ),
                                                    ),
                                                    child: isChecked
                                                        ? const Icon(
                                                            Icons.check,
                                                            size: AppPaddings
                                                                .iconXs,
                                                            color: AppColors
                                                                .onPrimary,
                                                          )
                                                        : null,
                                                  ),
                                                  const SizedBox(
                                                    width: AppPaddings.sm,
                                                  ),
                                                  Expanded(
                                                    child: Text(
                                                      requirement,
                                                      style: AppStyles
                                                          .bodyMedium
                                                          .copyWith(
                                                        fontWeight: isChecked
                                                            ? FontWeight.w600
                                                            : FontWeight.w400,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    Container(
                      padding: AppPaddings.screen,
                      decoration: const BoxDecoration(
                        color: AppColors.surface,
                        border: Border(
                          top: BorderSide(
                            color: AppColors.border,
                            width: AppPaddings.borderWidth,
                          ),
                        ),
                      ),
                      child: hasApplied
                          ? Container(
                              height: AppPaddings.buttonHeight,
                              decoration: AppStyles.infoBannerDecoration,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.check_circle_outline,
                                    size: AppPaddings.iconSm,
                                    color: AppColors.textPrimary,
                                  ),
                                  const SizedBox(width: AppPaddings.xs),
                                  Text(
                                    AppStrings.alreadyAppliedButton,
                                    style: AppStyles.titleSmall,
                                  ),
                                ],
                              ),
                            )
                          : AppButton(
                              label: AppStrings.applyDailyJobButton,
                              isLoading: appState.isSubmitting,
                              onPressed: canApply ? _handleApply : null,
                            ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _DetailIconRow extends StatelessWidget {
  const _DetailIconRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          size: AppPaddings.iconMd,
          color: AppColors.textPrimary,
        ),
        const SizedBox(width: AppPaddings.sm),
        Expanded(
          child: ProfileInfoRow(
            label: label,
            value: value,
          ),
        ),
      ],
    );
  }
}
