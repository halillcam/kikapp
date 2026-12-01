import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/profile_card.dart';
import '../../../auth/cubit/auth_cubit.dart';
import '../../../auth/data/models/app_user.dart';
import '../../cubit/profile_cubit.dart';
import '../../cubit/profile_state.dart';

/// Kullanıcı bilgilerini güncelleme ekranı (Ekran 17 — Stitch ekran 28-29 tasarımı).
///
/// Ad soyad ve telefon güncellendiğinde `users/{uid}` ve varsa `cvs/{uid}`
/// atomik batch ile senkronize edilir. E-posta değişikliği `verifyBeforeUpdateEmail`
/// ile yeni adrese doğrulama bağlantısı gönderir ve onaylanmadan değişmez.
class UpdateUserInfoPage extends StatefulWidget {
  const UpdateUserInfoPage({
    super.key,
    required this.user,
    this.focusPhone = false,
    this.focusFullName = false,
  });

  final AppUser user;
  final bool focusPhone;
  final bool focusFullName;

  @override
  State<UpdateUserInfoPage> createState() => _UpdateUserInfoPageState();
}

class _UpdateUserInfoPageState extends State<UpdateUserInfoPage> {
  final _infoFormKey = GlobalKey<FormState>();
  final _emailFormKey = GlobalKey<FormState>();

  late final TextEditingController _fullNameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _companyTitleController;
  late final TextEditingController _contactInfoController;
  late final TextEditingController _emailController;
  final _fullNameFocusNode = FocusNode();
  final _phoneFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _fullNameController = TextEditingController(text: widget.user.fullName);
    _phoneController = TextEditingController(text: widget.user.phone ?? '');
    _companyTitleController = TextEditingController(
      text: widget.user.companyTitle ?? '',
    );
    _contactInfoController = TextEditingController(
      text: widget.user.contactInfo ?? '',
    );
    _emailController = TextEditingController(text: widget.user.email);

    context.read<ProfileCubit>().loadProfile(widget.user.uid);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.focusPhone && !widget.user.isEmployer) {
        _phoneFocusNode.requestFocus();
      } else if (widget.focusFullName) {
        _fullNameFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _companyTitleController.dispose();
    _contactInfoController.dispose();
    _emailController.dispose();
    _fullNameFocusNode.dispose();
    _phoneFocusNode.dispose();
    super.dispose();
  }

  Future<void> _handleUpdateInfo() async {
    if (!(_infoFormKey.currentState?.validate() ?? false)) return;

    final profileCubit = context.read<ProfileCubit>();
    final authCubit = context.read<AuthCubit>();

    final bool updated;
    if (widget.user.isEmployer) {
      updated = await profileCubit.updateEmployerInfo(
        uid: widget.user.uid,
        fullName: _fullNameController.text.trim(),
        companyTitle: _companyTitleController.text.trim(),
        contactInfo: _contactInfoController.text.trim(),
      );
    } else {
      final phoneText = _phoneController.text.trim();
      updated = await profileCubit.updateJobSeekerInfo(
        uid: widget.user.uid,
        fullName: _fullNameController.text.trim(),
        phone: phoneText.isEmpty ? null : phoneText,
      );
    }

    if (updated && mounted) {
      await authCubit.refreshUserProfile();
    }
  }

  Future<void> _handleRequestEmailChange() async {
    if (!(_emailFormKey.currentState?.validate() ?? false)) return;
    await context
        .read<ProfileCubit>()
        .requestEmailChange(_emailController.text.trim());
  }

  Future<void> _showEmailVerificationSentDialog() async {
    await showDialog<void>(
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
              children: [
                Container(
                  width: AppPaddings.avatarMd,
                  height: AppPaddings.avatarMd,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.mark_email_read_outlined,
                    color: AppColors.onPrimary,
                    size: AppPaddings.iconLg,
                  ),
                ),
                const SizedBox(height: AppPaddings.md),
                Text(
                  AppStrings.emailChangeSentDialogTitle,
                  style: AppStyles.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppPaddings.xs),
                Text(
                  AppStrings.emailChangeSentDialogBody,
                  style: AppStyles.bodySmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppPaddings.lg),
                AppButton(
                  label: AppStrings.okAction,
                  isCompact: true,
                  onPressed: () => Navigator.of(dialogContext).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.updateUserInfoTitle),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(AppPaddings.dividerThickness),
          child: Divider(),
        ),
      ),
      body: BlocConsumer<ProfileCubit, ProfileState>(
        listener: (context, state) async {
          if (state is ProfileLoaded) {
            if (state.failure != null) {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(content: Text(state.failure!.message)),
                );
              context.read<ProfileCubit>().clearTransientStatus();
            } else if (state.actionSuccess == ProfileActionSuccess.infoUpdated) {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  const SnackBar(
                    content: Text(AppStrings.userInfoUpdatedSuccess),
                  ),
                );
              context.read<ProfileCubit>().clearTransientStatus();
              Navigator.of(context).pop(true);
            } else if (state.actionSuccess ==
                ProfileActionSuccess.emailVerificationSent) {
              context.read<ProfileCubit>().clearTransientStatus();
              await _showEmailVerificationSentDialog();
            }
          } else if (state is ProfileError) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text(state.failure.message)),
              );
          }
        },
        builder: (context, state) {
          final isUpdating = state is ProfileLoaded && state.isUpdating;

          return SafeArea(
            child: SingleChildScrollView(
              padding: AppPaddings.screenList,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ProfileCard(
                    title: widget.user.isEmployer
                        ? AppStrings.companyInfoCardTitle
                        : AppStrings.personalInfoSection,
                    child: Form(
                      key: _infoFormKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppTextField(
                            controller: _fullNameController,
                            focusNode: _fullNameFocusNode,
                            label: AppStrings.fullNameLabel,
                            hintText: AppStrings.fullNameHint,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                            validator: AppValidators.validateFullName,
                            enabled: !isUpdating,
                          ),
                          const SizedBox(height: AppPaddings.md),
                          if (widget.user.isEmployer) ...[
                            AppTextField(
                              controller: _companyTitleController,
                              label: AppStrings.companyTitleLabel,
                              hintText: AppStrings.companyTitleHint,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              validator: (value) =>
                                  AppValidators.validateRequired(
                                value,
                                fieldName: AppStrings.companyTitleLabel,
                              ),
                              enabled: !isUpdating,
                            ),
                            const SizedBox(height: AppPaddings.md),
                            AppTextField(
                              controller: _contactInfoController,
                              label: AppStrings.contactInfoLabel,
                              hintText: AppStrings.contactInfoHint,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.done,
                              validator: (value) =>
                                  AppValidators.validateRequired(
                                value,
                                fieldName: AppStrings.contactInfoLabel,
                              ),
                              enabled: !isUpdating,
                            ),
                          ] else
                            AppTextField(
                              controller: _phoneController,
                              focusNode: _phoneFocusNode,
                              label: AppStrings.phoneLabel,
                              hintText: AppStrings.phoneOptionalHint,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.done,
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return null;
                                }
                                return AppValidators.validateTurkishPhone(
                                  value,
                                );
                              },
                              enabled: !isUpdating,
                            ),
                          const SizedBox(height: AppPaddings.lg),
                          AppButton(
                            label: AppStrings.saveChanges,
                            isLoading: isUpdating,
                            onPressed: _handleUpdateInfo,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppPaddings.lg),
                  ProfileCard(
                    title: AppStrings.emailChangeSectionTitle,
                    child: Form(
                      key: _emailFormKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            padding: AppPaddings.cardCompact,
                            decoration: AppStyles.infoBannerDecoration,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.info_outline,
                                  size: AppPaddings.iconSm,
                                  color: AppColors.textPrimary,
                                ),
                                const SizedBox(width: AppPaddings.xs),
                                Expanded(
                                  child: Text(
                                    AppStrings.emailChangeInfoNote,
                                    style: AppStyles.bodySmall.copyWith(
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppPaddings.md),
                          AppTextField(
                            controller: _emailController,
                            label: AppStrings.newEmailLabel,
                            hintText: AppStrings.emailHint,
                            keyboardType: TextInputType.emailAddress,
                            validator: AppValidators.validateEmail,
                            enabled: !isUpdating,
                          ),
                          const SizedBox(height: AppPaddings.md),
                          AppButton(
                            label: AppStrings.sendEmailVerificationButton,
                            variant: AppButtonVariant.secondary,
                            isLoading: isUpdating,
                            onPressed: _handleRequestEmailChange,
                          ),
                        ],
                      ),
                    ),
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
