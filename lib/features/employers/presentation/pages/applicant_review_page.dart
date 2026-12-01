import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/initials_avatar.dart';
import '../../../../core/widgets/profile_card.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../applications/cubit/applications_cubit.dart';
import '../../../applications/cubit/applications_state.dart';
import '../../../applications/data/models/application_status.dart';
import '../../../applications/data/models/job_application.dart';
import '../../../cv/data/models/work_experience.dart';
import '../../../professions/cubit/professions_cubit.dart';
import '../../../professions/cubit/professions_state.dart';
import '../../../professions/data/models/profession_catalog.dart';
import '../widgets/application_response_sheet.dart';

/// Aday inceleme ve CV / iletişim bilgisi detay ekranı (Ekran 22 devamı).
///
/// Normal ilan başvurularında `cvSnapshot` (kişisel bilgiler ve son 3 iş
/// deneyimi), günlük iş başvurularında ise `applicantSnapshot` (ad soyad,
/// telefon ve meslekler) gösterir. Bekleyen başvurularda alt aksiyon
/// çubuğundan Onayla / Reddet modalını açar.
class ApplicantReviewPage extends StatelessWidget {
  const ApplicantReviewPage({
    super.key,
    required this.application,
  });

  final JobApplication application;

  ProfessionCatalog _resolveCatalog(ProfessionsState state) {
    if (state is ProfessionsLoaded) return state.catalog;
    return ProfessionCatalog.fromFallback();
  }

  String _resolveDisplayName(JobApplication app) {
    if (app.applicantName.trim().isNotEmpty) {
      return app.applicantName.trim();
    }
    final cvName = app.parsedCvSnapshot?.fullName ?? '';
    if (cvName.isNotEmpty) return cvName;
    final snapName = app.applicantSnapshot?.fullName ?? '';
    if (snapName.isNotEmpty) return snapName;
    return AppStrings.notAdded;
  }

  Future<void> _respond(
    BuildContext context, {
    required JobApplication currentApp,
    required ApplicationStatus targetStatus,
  }) async {
    final completed = await ApplicationResponseSheet.show(
      context,
      application: currentApp,
      targetStatus: targetStatus,
    );
    if (!completed || !context.mounted) return;
    Navigator.of(context).pop(targetStatus);
  }

  @override
  Widget build(BuildContext context) {
    final catalog = _resolveCatalog(context.watch<ProfessionsCubit>().state);

    return BlocBuilder<ApplicationsCubit, ApplicationsState>(
      builder: (context, appsState) {
        final currentApp = appsState.jobApplicants.firstWhere(
          (item) => item.id == application.id,
          orElse: () => application,
        );
        final displayName = _resolveDisplayName(currentApp);

        return Scaffold(
          appBar: AppBar(
            title: const Text(AppStrings.applicantReviewTitle),
            bottom: const PreferredSize(
              preferredSize: Size.fromHeight(AppPaddings.dividerThickness),
              child: Divider(),
            ),
          ),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: AppPaddings.screenList,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _CandidateSummaryHeader(
                          application: currentApp,
                          displayName: displayName,
                        ),
                        const SizedBox(height: AppPaddings.lg),
                        if (currentApp.isNormal)
                          _NormalCvSnapshotSection(
                            application: currentApp,
                            catalog: catalog,
                          )
                        else
                          _DailySnapshotSection(
                            application: currentApp,
                            catalog: catalog,
                          ),
                        if (!currentApp.isPending) ...[
                          const SizedBox(height: AppPaddings.lg),
                          ProfileCard(
                            title: AppStrings.employerMessageSection,
                            child: Text(
                              (currentApp.employerMessage != null &&
                                      currentApp.employerMessage!
                                          .trim()
                                          .isNotEmpty)
                                  ? currentApp.employerMessage!
                                  : AppStrings.applicationNoMessageFallback,
                              style: AppStyles.bodyMedium.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (currentApp.isPending)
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
                    child: Row(
                      children: [
                        Expanded(
                          child: AppButton(
                            label: AppStrings.rejectButtonLabel,
                            variant: AppButtonVariant.secondary,
                            leadingIcon: Icons.close,
                            onPressed: () => _respond(
                              context,
                              currentApp: currentApp,
                              targetStatus: ApplicationStatus.rejected,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppPaddings.sm),
                        Expanded(
                          child: AppButton(
                            label: AppStrings.approveButtonLabel,
                            leadingIcon: Icons.check,
                            onPressed: () => _respond(
                              context,
                              currentApp: currentApp,
                              targetStatus: ApplicationStatus.approved,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CandidateSummaryHeader extends StatelessWidget {
  const _CandidateSummaryHeader({
    required this.application,
    required this.displayName,
  });

  final JobApplication application;
  final String displayName;

  @override
  Widget build(BuildContext context) {
    final dateText = application.createdAt != null
        ? AppDateFormatter.formatDateTime(application.createdAt!)
        : AppStrings.notAdded;

    return ProfileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InitialsAvatar(
                name: displayName,
                size: AppPaddings.avatarMd,
              ),
              const SizedBox(width: AppPaddings.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      style: AppStyles.titleMedium,
                    ),
                    const SizedBox(height: AppPaddings.xxs),
                    Text(
                      application.jobTitle,
                      style: AppStyles.bodySmall,
                    ),
                  ],
                ),
              ),
              StatusBadge.fromApplicationStatus(application.status),
            ],
          ),
          const SizedBox(height: AppPaddings.md),
          const Divider(),
          const SizedBox(height: AppPaddings.sm),
          ProfileInfoRow(
            label: AppStrings.applicationTypeLabel,
            value: application.isDaily
                ? AppStrings.applicationTypeDaily
                : AppStrings.applicationTypeNormal,
          ),
          const SizedBox(height: AppPaddings.xs),
          ProfileInfoRow(
            label: AppStrings.applicationDateLabel,
            value: dateText,
          ),
        ],
      ),
    );
  }
}

class _NormalCvSnapshotSection extends StatelessWidget {
  const _NormalCvSnapshotSection({
    required this.application,
    required this.catalog,
  });

  final JobApplication application;
  final ProfessionCatalog catalog;

  @override
  Widget build(BuildContext context) {
    final cv = application.parsedCvSnapshot;
    if (cv == null) {
      return Container(
        padding: AppPaddings.card,
        decoration: AppStyles.infoBannerDecoration,
        child: Text(
          AppStrings.applicantSnapshotMissingHint,
          style: AppStyles.bodySmall,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfileCard(
          title: AppStrings.personalInfoSection,
          child: Column(
            children: [
              ProfileInfoRow(
                label: AppStrings.fullNameLabel,
                value: cv.fullName.isNotEmpty ? cv.fullName : AppStrings.notAdded,
                isMutedValue: cv.fullName.isEmpty,
              ),
              const SizedBox(height: AppPaddings.sm),
              ProfileInfoRow(
                label: AppStrings.phoneLabel,
                value: cv.telefon.isNotEmpty ? cv.telefon : AppStrings.notAdded,
                isMutedValue: cv.telefon.isEmpty,
              ),
              const SizedBox(height: AppPaddings.sm),
              ProfileInfoRow(
                label: AppStrings.emailLabel,
                value: cv.mail.isNotEmpty ? cv.mail : AppStrings.notAdded,
                isMutedValue: cv.mail.isEmpty,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppPaddings.lg),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              AppStrings.applicantRecentJobsSection,
              style: AppStyles.sectionLabel,
            ),
            Text(
              AppStrings.experienceRecordCount(cv.son3Is.length),
              style: AppStyles.labelSmall,
            ),
          ],
        ),
        const SizedBox(height: AppPaddings.xs),
        if (cv.son3Is.isEmpty)
          Container(
            padding: AppPaddings.card,
            decoration: AppStyles.cardDecoration,
            child: Text(
              AppStrings.applicantNoExperienceHint,
              style: AppStyles.bodySmall,
            ),
          )
        else
          ...List.generate(cv.son3Is.length, (index) {
            final exp = cv.son3Is[index];
            return Padding(
              padding: EdgeInsets.only(
                bottom: index == cv.son3Is.length - 1 ? 0 : AppPaddings.sm,
              ),
              child: _ExperienceSnapshotCard(
                experience: exp,
                catalog: catalog,
              ),
            );
          }),
      ],
    );
  }
}

class _ExperienceSnapshotCard extends StatelessWidget {
  const _ExperienceSnapshotCard({
    required this.experience,
    required this.catalog,
  });

  final WorkExperience experience;
  final ProfessionCatalog catalog;

  @override
  Widget build(BuildContext context) {
    final profName = catalog.findProfession(experience.profession)?.name ??
        experience.profession;
    final subName = experience.subProfession == null
        ? null
        : catalog.findSubProfession(experience.subProfession!)?.name ??
            experience.subProfession;
    final categoryLine = [
      if (profName.isNotEmpty) profName,
      if (subName != null && subName.isNotEmpty) subName,
    ].join(' › ');

    return Container(
      width: double.infinity,
      padding: AppPaddings.card,
      decoration: AppStyles.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  experience.company.isNotEmpty
                      ? experience.company
                      : AppStrings.notAdded,
                  style: AppStyles.titleSmall,
                ),
              ),
              if (experience.duration.isNotEmpty)
                StatusBadge(
                  label: experience.duration,
                  tone: StatusBadgeTone.neutral,
                ),
            ],
          ),
          if (categoryLine.isNotEmpty) ...[
            const SizedBox(height: AppPaddings.xxs),
            Text(categoryLine, style: AppStyles.bodySmall),
          ],
          if (experience.skills.isNotEmpty) ...[
            const SizedBox(height: AppPaddings.xs),
            Text(
              '${AppStrings.cvSkillsLabel}: ${experience.skills}',
              style: AppStyles.bodySmall.copyWith(color: AppColors.textPrimary),
            ),
          ],
        ],
      ),
    );
  }
}

class _DailySnapshotSection extends StatelessWidget {
  const _DailySnapshotSection({
    required this.application,
    required this.catalog,
  });

  final JobApplication application;
  final ProfessionCatalog catalog;

  @override
  Widget build(BuildContext context) {
    final snap = application.applicantSnapshot;
    if (snap == null) {
      return Container(
        padding: AppPaddings.card,
        decoration: AppStyles.infoBannerDecoration,
        child: Text(
          AppStrings.applicantSnapshotMissingHint,
          style: AppStyles.bodySmall,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfileCard(
          title: AppStrings.personalInfoSection,
          child: Column(
            children: [
              ProfileInfoRow(
                label: AppStrings.fullNameLabel,
                value: snap.fullName.isNotEmpty
                    ? snap.fullName
                    : AppStrings.notAdded,
                isMutedValue: snap.fullName.isEmpty,
              ),
              const SizedBox(height: AppPaddings.sm),
              ProfileInfoRow(
                label: AppStrings.phoneLabel,
                value: snap.phone.isNotEmpty ? snap.phone : AppStrings.notAdded,
                isMutedValue: snap.phone.isEmpty,
              ),
            ],
          ),
        ),
        if (snap.professions.isNotEmpty) ...[
          const SizedBox(height: AppPaddings.lg),
          ProfileCard(
            title: AppStrings.applicantProfessionsSection,
            child: Wrap(
              spacing: AppPaddings.xs,
              runSpacing: AppPaddings.xs,
              children: snap.professions.map((id) {
                final name = catalog.findProfession(id)?.name ?? id;
                return StatusBadge(
                  label: name,
                  tone: StatusBadgeTone.outlined,
                );
              }).toList(growable: false),
            ),
          ),
        ],
      ],
    );
  }
}
