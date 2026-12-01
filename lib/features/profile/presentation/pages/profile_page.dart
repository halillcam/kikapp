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
import '../../../auth/data/models/app_user.dart';
import '../../../auth/presentation/pages/forgot_password_page.dart';
import '../../../cv/cubit/cv_cubit.dart';
import '../../../cv/cubit/cv_state.dart';
import '../../../cv/presentation/pages/cv_form_page.dart';
import '../../../professions/cubit/professions_cubit.dart';
import '../../../professions/cubit/professions_state.dart';
import '../../../professions/data/models/profession_catalog.dart';
import '../../../professions/presentation/pages/profession_selection_page.dart';
import '../../../settings/presentation/pages/settings_page.dart';
import '../widgets/change_password_dialog.dart';
import 'update_user_info_page.dart';

/// İş Arayan Profil ekranı (Ekran 15 — Stitch ekran 24, 35 & 65 tasarımı).
///
/// Baş harfli gri daire avatar, eksik ad soyad / telefon boş durumları
/// ("Telefon Ekle" / "Ad Soyad Ekle"), meslek & alt kategori düzenleme,
/// CV durumu kartı ("CV Gir" / "CV Güncelle") ve hesap güvenliği satırlarını sunar.
class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.user,
  });

  final AppUser user;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  @override
  void initState() {
    super.initState();
    final cvState = context.read<CvCubit>().state;
    if (cvState is CvInitial) {
      context.read<CvCubit>().loadCv(
            widget.user.uid,
            initialFullName: widget.user.fullName,
            initialPhone: widget.user.phone,
            initialEmail: widget.user.email,
          );
    }

    final profState = context.read<ProfessionsCubit>().state;
    if (profState is ProfessionsInitial) {
      context.read<ProfessionsCubit>().loadCatalog(
            initialProfessions: widget.user.professions,
            initialSubProfessions: widget.user.subProfessions,
          );
    }
  }

  ProfessionCatalog _resolveCatalog(ProfessionsState state) {
    if (state is ProfessionsLoaded) return state.catalog;
    return ProfessionCatalog.fromFallback();
  }

  Future<void> _openUpdateInfo({
    bool focusPhone = false,
    bool focusFullName = false,
  }) async {
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => UpdateUserInfoPage(
          user: widget.user,
          focusPhone: focusPhone,
          focusFullName: focusFullName,
        ),
      ),
    );
  }

  Future<void> _openProfessionEditor() async {
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => ProfessionSelectionPage(
          uid: widget.user.uid,
          initialProfessions: widget.user.professions,
          initialSubProfessions: widget.user.subProfessions,
          isOnboarding: false,
        ),
      ),
    );
  }

  Future<void> _openCvForm() async {
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => CvFormPage(
          uid: widget.user.uid,
          initialFullName: widget.user.fullName,
          initialPhone: widget.user.phone,
          initialEmail: widget.user.email,
        ),
      ),
    );
  }

  Future<void> _openChangePassword() async {
    final updated = await ChangePasswordDialog.show(context);
    if (updated && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text(AppStrings.passwordUpdatedSuccess)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final catalog = _resolveCatalog(context.watch<ProfessionsCubit>().state);
    final displayName =
        user.hasFullName ? user.fullName : AppStrings.notAdded;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.profileTitle),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => SettingsPage(uid: user.uid),
                ),
              );
            },
            tooltip: AppStrings.settingsTitle,
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(AppPaddings.dividerThickness),
          child: Divider(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppPaddings.screenList,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Üst kimlik özeti
              ProfileCard(
                child: Row(
                  children: [
                    InitialsAvatar(
                      name: user.hasFullName ? user.fullName : user.email,
                      size: AppPaddings.avatarMd,
                    ),
                    const SizedBox(width: AppPaddings.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            style: AppStyles.titleMedium.copyWith(
                              color: user.hasFullName
                                  ? AppColors.textPrimary
                                  : AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: AppPaddings.xxs),
                          Text(
                            user.email,
                            style: AppStyles.bodySmall,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppPaddings.lg),

              // Kişisel bilgiler + Telefon Ekle / Ad Soyad Ekle boş durumları
              ProfileCard(
                title: AppStrings.personalInfoSection,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ProfileInfoRow(
                      label: AppStrings.fullNameLabel,
                      value: user.hasFullName
                          ? user.fullName
                          : AppStrings.notAdded,
                      isMutedValue: !user.hasFullName,
                      trailing: !user.hasFullName
                          ? AppButton(
                              label: AppStrings.addFullNameButton,
                              variant: AppButtonVariant.secondary,
                              isExpanded: false,
                              isCompact: true,
                              onPressed: () =>
                                  _openUpdateInfo(focusFullName: true),
                            )
                          : null,
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppPaddings.sm),
                      child: Divider(),
                    ),
                    ProfileInfoRow(
                      label: AppStrings.phoneLabel,
                      value: user.hasPhone ? user.phone! : AppStrings.notAdded,
                      isMutedValue: !user.hasPhone,
                      trailing: !user.hasPhone
                          ? AppButton(
                              label: AppStrings.addPhoneButton,
                              variant: AppButtonVariant.secondary,
                              isExpanded: false,
                              isCompact: true,
                              onPressed: () =>
                                  _openUpdateInfo(focusPhone: true),
                            )
                          : null,
                    ),
                    if (!user.hasPhone) ...[
                      const SizedBox(height: AppPaddings.xs),
                      Text(
                        AppStrings.phoneRequiredForDailyJobsHint,
                        style: AppStyles.caption,
                      ),
                    ],
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppPaddings.sm),
                      child: Divider(),
                    ),
                    ProfileInfoRow(
                      label: AppStrings.emailLabel,
                      value: user.email,
                    ),
                    const SizedBox(height: AppPaddings.md),
                    AppButton(
                      label: AppStrings.updateUserInfoTitle,
                      variant: AppButtonVariant.secondary,
                      isCompact: true,
                      onPressed: () => _openUpdateInfo(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppPaddings.lg),

              // Mesleklerim kartı
              ProfileCard(
                title: AppStrings.myProfessionsSection,
                actionLabel: AppStrings.editAction,
                onAction: _openProfessionEditor,
                child: user.professions.isEmpty
                    ? Text(
                        AppStrings.noProfessionsSelectedHint,
                        style: AppStyles.bodySmall,
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: List.generate(user.professions.length, (i) {
                          final profId = user.professions[i];
                          final profName =
                              catalog.findProfession(profId)?.name ?? profId;
                          final subIds = user.subProfessions
                              .where((s) => s.startsWith('$profId.'))
                              .toList(growable: false);

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (i > 0)
                                const Padding(
                                  padding: EdgeInsets.symmetric(
                                    vertical: AppPaddings.sm,
                                  ),
                                  child: Divider(),
                                ),
                              Text(
                                profName,
                                style: AppStyles.bodyMedium.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (subIds.isNotEmpty) ...[
                                const SizedBox(height: AppPaddings.xs),
                                Wrap(
                                  spacing: AppPaddings.xs,
                                  runSpacing: AppPaddings.xs,
                                  children: subIds.map((subId) {
                                    final subName = catalog
                                            .findSubProfession(subId)
                                            ?.name ??
                                        subId;
                                    return Container(
                                      padding: AppPaddings.chip,
                                      decoration: AppStyles.pillDecoration,
                                      child: Text(
                                        subName,
                                        style: AppStyles.labelMedium.copyWith(
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    );
                                  }).toList(growable: false),
                                ),
                              ],
                            ],
                          );
                        }),
                      ),
              ),
              const SizedBox(height: AppPaddings.lg),

              // CV kartı
              BlocBuilder<CvCubit, CvState>(
                builder: (context, cvState) {
                  final hasExistingCv =
                      cvState is CvLoaded && cvState.hasExistingCv;
                  final updatedAt =
                      cvState is CvLoaded ? cvState.cv.updatedAt : null;

                  return ProfileCard(
                    title: AppStrings.cvSectionTitle,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          hasExistingCv
                              ? AppStrings.cvSavedStatus
                              : AppStrings.cvNotCreatedTitle,
                          style: AppStyles.titleSmall,
                        ),
                        const SizedBox(height: AppPaddings.xxs),
                        Text(
                          hasExistingCv
                              ? (updatedAt != null
                                  ? AppStrings.cvLastUpdated(
                                      AppDateFormatter.formatDateLong(
                                        updatedAt,
                                      ),
                                    )
                                  : AppStrings.cvSavedStatus)
                              : AppStrings.cvNotCreatedDescription,
                          style: AppStyles.bodySmall,
                        ),
                        const SizedBox(height: AppPaddings.md),
                        AppButton(
                          label: hasExistingCv
                              ? AppStrings.cvUpdateButton
                              : AppStrings.cvCreateButton,
                          variant: hasExistingCv
                              ? AppButtonVariant.secondary
                              : AppButtonVariant.primary,
                          isCompact: true,
                          onPressed: _openCvForm,
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: AppPaddings.lg),

              // Hesap Güvenliği kartı
              ProfileCard(
                title: AppStrings.accountSecurityCardTitle,
                padding: AppPaddings.zero,
                child: Column(
                  children: [
                    _SecurityActionRow(
                      icon: Icons.lock_outline,
                      label: AppStrings.changePassword,
                      onTap: _openChangePassword,
                    ),
                    const Divider(
                      indent: AppPaddings.md,
                      endIndent: AppPaddings.md,
                    ),
                    _SecurityActionRow(
                      icon: Icons.help_outline,
                      label: AppStrings.forgotPasswordTitle,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ForgotPasswordPage(
                              initialEmail: user.email,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SecurityActionRow extends StatelessWidget {
  const _SecurityActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppPaddings.borderRadiusLg,
      child: Padding(
        padding: AppPaddings.card,
        child: Row(
          children: [
            Icon(
              icon,
              size: AppPaddings.iconMd,
              color: AppColors.textPrimary,
            ),
            const SizedBox(width: AppPaddings.sm),
            Expanded(
              child: Text(label, style: AppStyles.bodyMedium),
            ),
            const Icon(
              Icons.chevron_right,
              size: AppPaddings.iconSm,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
