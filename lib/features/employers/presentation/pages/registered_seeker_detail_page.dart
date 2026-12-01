import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/widgets/initials_avatar.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../../core/widgets/profile_card.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../cv/data/models/user_cv.dart';
import '../../../cv/data/models/work_experience.dart';
import '../../../professions/cubit/professions_cubit.dart';
import '../../../professions/cubit/professions_state.dart';
import '../../../professions/data/models/profession_catalog.dart';
import '../../cubit/employers_cubit.dart';
import '../../cubit/employers_state.dart';

/// Kayıtlı iş arayan adayının profil ve CV detay ekranı (Ekran 21).
///
/// Açık rıza veren adayın ad soyad, telefon, e-posta ve seçtiği meslek
/// bilgilerini gösterir; `cvs/{uid}` dokümanından son 3 iş deneyimini yükler.
class RegisteredSeekerDetailPage extends StatefulWidget {
  const RegisteredSeekerDetailPage({
    super.key,
    required this.currentUser,
    required this.seeker,
  });

  final AppUser currentUser;
  final AppUser seeker;

  @override
  State<RegisteredSeekerDetailPage> createState() =>
      _RegisteredSeekerDetailPageState();
}

class _RegisteredSeekerDetailPageState extends State<RegisteredSeekerDetailPage> {
  @override
  void initState() {
    super.initState();
    context.read<EmployersCubit>().loadJobSeekerCv(
          currentUser: widget.currentUser,
          uid: widget.seeker.uid,
          seeker: widget.seeker,
        );
  }

  ProfessionCatalog _resolveCatalog(ProfessionsState state) {
    if (state is ProfessionsLoaded) return state.catalog;
    return ProfessionCatalog.fromFallback();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = _resolveCatalog(context.watch<ProfessionsCubit>().state);
    final seeker = widget.seeker;
    final displayName =
        seeker.hasFullName ? seeker.fullName : AppStrings.notAdded;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.candidateDetailTitle),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(AppPaddings.dividerThickness),
          child: Divider(),
        ),
      ),
      body: SafeArea(
        child: BlocBuilder<EmployersCubit, EmployersState>(
          builder: (context, state) {
            final loadedState = state is EmployersLoaded ? state : null;
            final UserCv? cv = loadedState?.selectedSeeker?.uid == seeker.uid
                ? loadedState?.selectedCv
                : null;
            final isLoadingCv = loadedState?.isLoadingCv ?? false;
            final cvNotFound = loadedState?.cvNotFound ?? false;

            final resolvedPhone = cv != null && cv.telefon.trim().isNotEmpty
                ? cv.telefon
                : (seeker.phone ?? '');
            final resolvedEmail = cv != null && cv.mail.trim().isNotEmpty
                ? cv.mail
                : seeker.email;

            return SingleChildScrollView(
              padding: AppPaddings.screenList,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ProfileCard(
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
                                  if (seeker.professions.isNotEmpty) ...[
                                    const SizedBox(height: AppPaddings.xxs),
                                    Text(
                                      seeker.professions
                                          .map((id) =>
                                              catalog.findProfession(id)?.name ??
                                              id)
                                          .join(' • '),
                                      style: AppStyles.bodySmall,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppPaddings.md),
                        const Divider(),
                        const SizedBox(height: AppPaddings.sm),
                        ProfileInfoRow(
                          label: AppStrings.phoneLabel,
                          value: resolvedPhone.trim().isNotEmpty
                              ? resolvedPhone
                              : AppStrings.notAdded,
                          isMutedValue: resolvedPhone.trim().isEmpty,
                        ),
                        const SizedBox(height: AppPaddings.sm),
                        ProfileInfoRow(
                          label: AppStrings.emailLabel,
                          value: resolvedEmail.trim().isNotEmpty
                              ? resolvedEmail
                              : AppStrings.notAdded,
                          isMutedValue: resolvedEmail.trim().isEmpty,
                        ),
                      ],
                    ),
                  ),
                  if (seeker.professions.isNotEmpty ||
                      seeker.subProfessions.isNotEmpty) ...[
                    const SizedBox(height: AppPaddings.lg),
                    ProfileCard(
                      title: AppStrings.applicantProfessionsSection,
                      child: Wrap(
                        spacing: AppPaddings.xs,
                        runSpacing: AppPaddings.xs,
                        children: [
                          ...seeker.professions.map(
                            (id) => StatusBadge(
                              label: catalog.findProfession(id)?.name ?? id,
                              tone: StatusBadgeTone.solidDark,
                            ),
                          ),
                          ...seeker.subProfessions.map(
                            (subId) => StatusBadge(
                              label:
                                  catalog.findSubProfession(subId)?.name ??
                                      subId,
                              tone: StatusBadgeTone.outlined,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: AppPaddings.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppStrings.applicantRecentJobsSection,
                        style: AppStyles.sectionLabel,
                      ),
                      if (cv != null)
                        Text(
                          AppStrings.experienceRecordCount(cv.son3Is.length),
                          style: AppStyles.labelSmall,
                        ),
                    ],
                  ),
                  const SizedBox(height: AppPaddings.xs),
                  if (isLoadingCv)
                    const LoadingView(isCompact: true)
                  else if (cv != null && cv.son3Is.isNotEmpty)
                    ...List.generate(cv.son3Is.length, (index) {
                      final exp = cv.son3Is[index];
                      return Padding(
                        padding: EdgeInsets.only(
                          bottom: index == cv.son3Is.length - 1
                              ? 0
                              : AppPaddings.sm,
                        ),
                        child: _SeekerExperienceCard(
                          experience: exp,
                          catalog: catalog,
                        ),
                      );
                    })
                  else if (cv != null && cv.son3Is.isEmpty)
                    Container(
                      padding: AppPaddings.card,
                      decoration: AppStyles.cardDecoration,
                      child: Text(
                        AppStrings.applicantNoExperienceHint,
                        style: AppStyles.bodySmall,
                      ),
                    )
                  else if (cvNotFound || loadedState?.failure == null)
                    Container(
                      padding: AppPaddings.card,
                      decoration: AppStyles.infoBannerDecoration,
                      child: Text(
                        AppStrings.candidateNoCvNote,
                        style: AppStyles.bodySmall.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: AppPaddings.card,
                      decoration: AppStyles.infoBannerDecoration,
                      child: Text(
                        loadedState!.failure!.message,
                        style: AppStyles.error,
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SeekerExperienceCard extends StatelessWidget {
  const _SeekerExperienceCard({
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
