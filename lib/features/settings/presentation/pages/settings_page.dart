import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/consent_dialog.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../../core/widgets/profile_card.dart';
import '../../../auth/cubit/auth_cubit.dart';
import '../../cubit/settings_cubit.dart';
import '../../cubit/settings_state.dart';

/// Ayarlar ekranı (Ekran 25 — Stitch "Ayarlar" tasarımı).
///
/// Bildirim tercihi, iş arayan için KVKK açık rıza gizlilik anahtarı
/// (kapatırken onay diyaloğu, açarken açık rıza metni onayı) ve çıkış yap
/// aksiyonunu sunar.
class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.uid,
  });

  final String uid;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  @override
  void initState() {
    super.initState();
    context.read<SettingsCubit>().loadSettings(widget.uid);
  }

  Future<void> _handleConsentToggle(bool nextValue) async {
    final settingsCubit = context.read<SettingsCubit>();
    final authCubit = context.read<AuthCubit>();

    if (!nextValue) {
      final confirmed = await _showConfirmDialog(
        title: AppStrings.revokeConsentDialogTitle,
        body: AppStrings.revokeConsentDialogBody,
        confirmLabel: AppStrings.confirm,
      );
      if (!confirmed || !mounted) return;
      final ok = await settingsCubit.toggleListingConsent(false);
      if (ok && mounted) {
        await authCubit.refreshUserProfile();
      }
      return;
    }

    final accepted = await ConsentDialog.showListingConsentConfirm(context);
    if (!accepted || !mounted) return;
    final ok = await settingsCubit.toggleListingConsent(true);
    if (ok && mounted) {
      await authCubit.refreshUserProfile();
    }
  }

  Future<void> _handleSignOut() async {
    final confirmed = await _showConfirmDialog(
      title: AppStrings.logoutConfirmTitle,
      body: AppStrings.logoutConfirmBody,
      confirmLabel: AppStrings.logout,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    await context.read<AuthCubit>().signOut();
    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  Future<bool> _showConfirmDialog({
    required String title,
    required String body,
    required String confirmLabel,
    bool isDestructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppStyles.titleMedium),
                const SizedBox(height: AppPaddings.xs),
                Text(
                  body,
                  style: AppStyles.bodySmall,
                ),
                const SizedBox(height: AppPaddings.lg),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: AppStrings.cancel,
                        variant: AppButtonVariant.secondary,
                        isCompact: true,
                        onPressed: () => Navigator.of(dialogContext).pop(false),
                      ),
                    ),
                    const SizedBox(width: AppPaddings.sm),
                    Expanded(
                      child: AppButton(
                        label: confirmLabel,
                        variant: isDestructive
                            ? AppButtonVariant.destructive
                            : AppButtonVariant.primary,
                        isCompact: true,
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    return result == true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.settingsTitle),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(AppPaddings.dividerThickness),
          child: Divider(),
        ),
      ),
      body: BlocConsumer<SettingsCubit, SettingsState>(
        listener: (context, state) {
          if (state is SettingsLoaded && state.failure != null) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text(state.failure!.message)),
              );
          }
        },
        builder: (context, state) {
          if (state is SettingsInitial || state is SettingsLoading) {
            return const LoadingView();
          }

          if (state is SettingsError) {
            return ErrorView(
              message: state.failure.message,
              onRetry: () =>
                  context.read<SettingsCubit>().loadSettings(widget.uid),
            );
          }

          final loaded = state as SettingsLoaded;

          return SafeArea(
            child: SingleChildScrollView(
              padding: AppPaddings.screenList,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    AppStrings.settingsNotificationsSection,
                    style: AppStyles.sectionLabel,
                  ),
                  const SizedBox(height: AppPaddings.xs),
                  ProfileCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppStrings.notificationsSettingTitle,
                                style: AppStyles.titleSmall,
                              ),
                              const SizedBox(height: AppPaddings.xxs),
                              Text(
                                AppStrings.settingsNotificationsSubtitle,
                                style: AppStyles.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppPaddings.sm),
                        Switch(
                          value: loaded.notificationsEnabled,
                          onChanged: loaded.isUpdating
                              ? null
                              : (value) => context
                                  .read<SettingsCubit>()
                                  .toggleNotifications(value),
                        ),
                      ],
                    ),
                  ),
                  if (loaded.canManageListingConsent) ...[
                    const SizedBox(height: AppPaddings.lg),
                    Text(
                      AppStrings.settingsPrivacySection,
                      style: AppStyles.sectionLabel,
                    ),
                    const SizedBox(height: AppPaddings.xs),
                    ProfileCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      AppStrings.listingConsentSwitchTitle,
                                      style: AppStyles.titleSmall,
                                    ),
                                    const SizedBox(height: AppPaddings.xxs),
                                    Text(
                                      AppStrings.settingsPrivacySubtitle,
                                      style: AppStyles.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: AppPaddings.sm),
                              Switch(
                                value: loaded.isListingVisible,
                                onChanged: loaded.isUpdating
                                    ? null
                                    : _handleConsentToggle,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppPaddings.sm),
                          const Divider(),
                          const SizedBox(height: AppPaddings.xs),
                          InkWell(
                            onTap: () =>
                                ConsentDialog.showListingConsentInfo(context),
                            borderRadius: AppPaddings.borderRadiusXs,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: AppPaddings.xxs,
                              ),
                              child: Text(
                                AppStrings.readConsentTextLink,
                                style: AppStyles.link,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: AppPaddings.lg),
                  Text(
                    AppStrings.settingsAccountSection,
                    style: AppStyles.sectionLabel,
                  ),
                  const SizedBox(height: AppPaddings.xs),
                  ProfileCard(
                    padding: AppPaddings.zero,
                    child: InkWell(
                      onTap: loaded.isUpdating ? null : _handleSignOut,
                      borderRadius: AppPaddings.borderRadiusLg,
                      child: Padding(
                        padding: AppPaddings.card,
                        child: Row(
                          children: [
                            const Icon(
                              Icons.logout,
                              size: AppPaddings.iconMd,
                              color: AppColors.error,
                            ),
                            const SizedBox(width: AppPaddings.sm),
                            Expanded(
                              child: Text(
                                AppStrings.logout,
                                style: AppStyles.titleSmall.copyWith(
                                  color: AppColors.error,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right,
                              size: AppPaddings.iconSm,
                              color: AppColors.textMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppPaddings.xl),
                  Text(
                    AppStrings.appVersionLabel,
                    style: AppStyles.caption,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
