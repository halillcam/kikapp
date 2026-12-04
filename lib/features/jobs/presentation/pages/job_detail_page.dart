import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/profile_card.dart';
import '../../../applications/cubit/applications_cubit.dart';
import '../../../applications/cubit/applications_state.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../cv/cubit/cv_cubit.dart';
import '../../../cv/cubit/cv_state.dart';
import '../../../cv/presentation/pages/cv_form_page.dart';
import '../../../reports/data/models/report_job_type.dart';
import '../../../reports/presentation/widgets/report_job_bottom_sheet.dart';
import '../../data/models/job_posting.dart';
import '../widgets/normal_apply_dialog.dart';

/// İş ilanı detay ekranı (Ekran 8 — Stitch "İlan Detay" tasarımı).
///
/// İlanın tüm detaylarını, çalışma şeklini, maaş aralığını ve uzun açıklamasını
/// gösterir. Sağ üst menüde "Şikayet Et", altta ise "İlana Başvur" / "Başvurdunuz"
/// durumu yer alır.
class JobDetailPage extends StatefulWidget {
  const JobDetailPage({
    super.key,
    required this.job,
    required this.currentUser,
    required this.professionLabel,
    this.subProfessionLabel,
  });

  final JobPosting job;
  final AppUser currentUser;
  final String professionLabel;
  final String? subProfessionLabel;

  @override
  State<JobDetailPage> createState() => _JobDetailPageState();
}

class _JobDetailPageState extends State<JobDetailPage> {
  Future<void> _handleReport() async {
    final reported = await ReportJobBottomSheet.show(
      context,
      jobId: widget.job.id,
      jobType: ReportJobType.normal,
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
    final cvCubit = context.read<CvCubit>();
    final applicationsCubit = context.read<ApplicationsCubit>();

    if (cvCubit.state is CvInitial) {
      await cvCubit.loadCv(
        widget.currentUser.uid,
        initialFullName: widget.currentUser.fullName,
        initialPhone: widget.currentUser.phone,
        initialEmail: widget.currentUser.email,
      );
    }
    if (!mounted) return;

    final cvState = cvCubit.state;
    final hasCv = cvState is CvLoaded && cvState.hasExistingCv;
    if (!hasCv) {
      final goToCv = await CvRequiredDialog.show(context);
      if (goToCv && mounted) {
        await Navigator.of(context).push(
          MaterialPageRoute<bool>(
            builder: (_) => CvFormPage(
              uid: widget.currentUser.uid,
              initialFullName: widget.currentUser.fullName,
              initialPhone: widget.currentUser.phone,
              initialEmail: widget.currentUser.email,
            ),
          ),
        );
      }
      return;
    }

    final confirmed = await NormalJobApplyDialog.show(
      context,
      jobTitle: widget.job.title,
    );
    if (!confirmed || !mounted) return;

    final applied = await applicationsCubit.applyToNormalJob(
      jobId: widget.job.id,
      applicantUid: widget.currentUser.uid,
      employerUid: widget.job.ownerUid,
      jobTitle: widget.job.title,
      shareConsentAccepted: true,
      fallbackApplicantName: widget.currentUser.fullName,
    );

    if (!mounted) return;
    if (applied) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text(AppStrings.applicationSubmittedSuccess)),
        );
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
        title: Text(AppStrings.jobDetailTitle),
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
                        if (job.subtitle.isNotEmpty) ...[
                          const SizedBox(height: AppPaddings.xs),
                          Text(
                            job.subtitle,
                            style: AppStyles.bodyMedium.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                        const SizedBox(height: AppPaddings.md),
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
                                job.jobType.displayName,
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
                              if (job.salaryRange.isNotEmpty) ...[
                                ProfileInfoRow(
                                  label: AppStrings.salaryRangeSection,
                                  value: job.salaryRange,
                                ),
                                const Padding(
                                  padding: EdgeInsets.symmetric(
                                    vertical: AppPaddings.sm,
                                  ),
                                  child: Divider(),
                                ),
                              ],
                              ProfileInfoRow(
                                label: AppStrings.workTypeSection,
                                value: job.jobType.displayName,
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(
                                  vertical: AppPaddings.sm,
                                ),
                                child: Divider(),
                              ),
                              ProfileInfoRow(
                                label: AppStrings.professionCategorySection,
                                value: categoryLabel,
                              ),
                              if (job.requiresSkills &&
                                  job.requiredSkills.isNotEmpty) ...[
                                const Padding(
                                  padding: EdgeInsets.symmetric(
                                    vertical: AppPaddings.sm,
                                  ),
                                  child: Divider(),
                                ),
                                ProfileInfoRow(
                                  label: AppStrings.jobRequiredSkillsSection,
                                  value: job.requiredSkills,
                                ),
                              ],
                              if (job.createdAt != null) ...[
                                const Padding(
                                  padding: EdgeInsets.symmetric(
                                    vertical: AppPaddings.sm,
                                  ),
                                  child: Divider(),
                                ),
                                ProfileInfoRow(
                                  label: AppStrings.applicationDateLabel,
                                  value: AppDateFormatter.formatDateLong(
                                    job.createdAt!,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: AppPaddings.lg),
                        ProfileCard(
                          title: AppStrings.jobDescriptionSection,
                          child: Text(
                            job.description,
                            style: AppStyles.bodyMedium,
                          ),
                        ),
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
                          label: AppStrings.applyButton,
                          isLoading: appState.isSubmitting,
                          onPressed: job.isOpen ? _handleApply : null,
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
