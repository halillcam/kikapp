import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_calendar_picker.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../../core/widgets/profile_card.dart';
import '../../../professions/cubit/professions_cubit.dart';
import '../../../professions/cubit/professions_state.dart';
import '../../../professions/data/models/profession_catalog.dart';
import '../../cubit/cv_cubit.dart';
import '../../cubit/cv_state.dart';
import '../../data/models/user_cv.dart';
import '../../data/models/work_experience.dart';
import '../widgets/cv_success_dialog.dart';
import '../widgets/work_experience_form_card.dart';

/// CV oluşturma (Ekran 6) ve CV güncelleme (Ekran 16) ortak ekranı.
///
/// Elle kişisel bilgiler ve `+` butonuyla dinamik olarak en fazla 3 iş
/// deneyimi girilir. Deneyim tarihleri özel Türkçe takvimden seçilir; program
/// bilgisi alanı mesleğin `requiresSkills` değerine göre koşullu gösterilir.
class CvFormPage extends StatefulWidget {
  const CvFormPage({
    super.key,
    required this.uid,
    this.initialFullName,
    this.initialPhone,
    this.initialEmail,
  });

  final String uid;
  final String? initialFullName;
  final String? initialPhone;
  final String? initialEmail;

  @override
  State<CvFormPage> createState() => _CvFormPageState();
}

class _CvFormPageState extends State<CvFormPage> {
  static final DateTime _minExperienceDate = DateTime(1960, 1, 1);

  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final List<_ExperienceDraft> _experienceDrafts = [];

  bool _isFormPopulated = false;
  bool _wasUpdateFlow = false;

  @override
  void initState() {
    super.initState();
    context.read<CvCubit>().loadCv(
          widget.uid,
          initialFullName: widget.initialFullName,
          initialPhone: widget.initialPhone,
          initialEmail: widget.initialEmail,
        );
    final professionsState = context.read<ProfessionsCubit>().state;
    if (professionsState is ProfessionsInitial) {
      context.read<ProfessionsCubit>().loadCatalog();
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    for (final draft in _experienceDrafts) {
      draft.dispose();
    }
    super.dispose();
  }

  void _populateFromCv(UserCv cv) {
    if (_isFormPopulated) return;
    _isFormPopulated = true;
    _firstNameController.text = cv.ad;
    _lastNameController.text = cv.soyad;
    _phoneController.text = cv.telefon;
    _emailController.text = cv.mail;

    for (final draft in _experienceDrafts) {
      draft.dispose();
    }
    _experienceDrafts.clear();

    for (final exp in cv.son3Is) {
      _experienceDrafts.add(
        _ExperienceDraft(
          professionId: exp.profession.isEmpty ? null : exp.profession,
          subProfessionId: exp.subProfession,
          company: exp.company,
          startDate: exp.startDate,
          endDate: exp.isCurrent ? null : exp.endDate,
          isCurrent: exp.isCurrent,
          legacyDuration: exp.startDate == null ? exp.duration : '',
          skills: exp.skills,
        ),
      );
    }
  }

  void _addExperienceDraft() {
    if (_experienceDrafts.length >= UserCv.maxWorkExperiences) return;
    setState(() {
      _experienceDrafts.add(_ExperienceDraft());
    });
  }

  void _removeExperienceDraft(int index) {
    if (index < 0 || index >= _experienceDrafts.length) return;
    setState(() {
      final removed = _experienceDrafts.removeAt(index);
      removed.dispose();
    });
  }

  Future<void> _pickStartDate(int index) async {
    final draft = _experienceDrafts[index];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final picked = await AppCalendarPicker.show(
      context,
      firstDate: _minExperienceDate,
      lastDate: today,
      initialDate: draft.startDate ?? today,
      title: AppStrings.cvStartDateLabel,
    );
    if (picked == null || !mounted) return;

    setState(() {
      draft.setStartDate(picked);
      // Bitiş tarihi başlangıçtan önceyse temizle
      if (draft.endDate != null && draft.endDate!.isBefore(picked)) {
        draft.setEndDate(null);
      }
    });
  }

  Future<void> _pickEndDate(int index) async {
    final draft = _experienceDrafts[index];
    if (draft.isCurrent) return;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final firstDate = draft.startDate ?? _minExperienceDate;

    final picked = await AppCalendarPicker.show(
      context,
      firstDate: firstDate,
      lastDate: today,
      initialDate: draft.endDate ?? draft.startDate ?? today,
      title: AppStrings.cvEndDateLabel,
    );
    if (picked == null || !mounted) return;

    setState(() {
      draft.setEndDate(picked);
    });
  }

  UserCv _buildCvFromForm(ProfessionCatalog catalog) {
    final experiences = _experienceDrafts.map((draft) {
      final profession = draft.professionId != null
          ? catalog.findProfession(draft.professionId!)
          : null;
      final requiresSkills = profession?.requiresSkills ?? false;
      final resolvedEndDate = draft.isCurrent ? null : draft.endDate;
      final derivedDuration = WorkExperience.buildDurationText(
        startDate: draft.startDate,
        endDate: resolvedEndDate,
        isCurrent: draft.isCurrent,
        fallbackDuration: draft.legacyDuration,
      );

      return WorkExperience(
        profession: draft.professionId ?? '',
        subProfession: draft.subProfessionId,
        company: draft.companyController.text.trim(),
        duration: derivedDuration,
        skills: requiresSkills ? draft.skillsController.text.trim() : '',
        startDate: draft.startDate,
        endDate: resolvedEndDate,
        isCurrent: draft.isCurrent,
      );
    }).toList(growable: false);

    return UserCv(
      uid: widget.uid,
      ad: _firstNameController.text.trim(),
      soyad: _lastNameController.text.trim(),
      telefon: _phoneController.text.trim(),
      mail: _emailController.text.trim(),
      son3Is: experiences,
    );
  }

  Future<void> _handleSave(CvLoaded loaded, ProfessionCatalog catalog) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    _wasUpdateFlow = loaded.hasExistingCv;
    if (loaded.hasExistingCv) {
      final confirmed = await _showUpdateConfirmDialog();
      if (!confirmed || !mounted) return;
    }

    final cvToSave = _buildCvFromForm(catalog);
    await context.read<CvCubit>().saveCv(overrideCv: cvToSave);
  }

  Future<bool> _showUpdateConfirmDialog() async {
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
                Text(
                  AppStrings.cvUpdateConfirmTitle,
                  style: AppStyles.titleMedium,
                ),
                const SizedBox(height: AppPaddings.xs),
                Text(
                  AppStrings.cvUpdateConfirmBody,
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
                        label: AppStrings.update,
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

  ProfessionCatalog _resolveCatalog(ProfessionsState state) {
    if (state is ProfessionsLoaded) {
      return state.catalog;
    }
    return ProfessionCatalog.fromFallback();
  }

  @override
  Widget build(BuildContext context) {
    final professionsState = context.watch<ProfessionsCubit>().state;
    final catalog = _resolveCatalog(professionsState);

    return BlocConsumer<CvCubit, CvState>(
      listener: (context, state) async {
        if (state is CvLoaded) {
          if (state.failure != null) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text(state.failure!.message)),
              );
          }

          if (state.showSuccessAnimation) {
            final cubit = context.read<CvCubit>();
            await CvSuccessDialog.show(context, isUpdate: _wasUpdateFlow);
            cubit.acknowledgeSuccessAnimation();
            if (context.mounted) {
              Navigator.of(context).pop(true);
            }
          }
        }
      },
      builder: (context, state) {
        final isUpdate = state is CvLoaded && state.hasExistingCv;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              isUpdate ? AppStrings.updateCvTitle : AppStrings.createCvTitle,
            ),
            bottom: const PreferredSize(
              preferredSize: Size.fromHeight(AppPaddings.dividerThickness),
              child: Divider(),
            ),
          ),
          body: _buildBody(context, state, catalog),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    CvState state,
    ProfessionCatalog catalog,
  ) {
    if (state is CvInitial || state is CvLoading) {
      return const LoadingView();
    }

    if (state is CvError) {
      return ErrorView(
        message: state.failure.message,
        onRetry: () {
          _isFormPopulated = false;
          context.read<CvCubit>().loadCv(
                widget.uid,
                initialFullName: widget.initialFullName,
                initialPhone: widget.initialPhone,
                initialEmail: widget.initialEmail,
              );
        },
      );
    }

    final loaded = state as CvLoaded;
    _populateFromCv(loaded.cv);

    final canAddMore = _experienceDrafts.length < UserCv.maxWorkExperiences;

    return SafeArea(
      child: Column(
        children: [
          Expanded(
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: AppPaddings.screenList,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      AppStrings.cvPersonalInfoSection,
                      style: AppStyles.sectionLabel,
                    ),
                    const SizedBox(height: AppPaddings.xs),
                    ProfileCard(
                      child: Column(
                        children: [
                          AppTextField(
                            controller: _firstNameController,
                            label: AppStrings.firstNameLabel,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                            validator: (value) => AppValidators.validateRequired(
                              value,
                              fieldName: AppStrings.firstNameLabel,
                            ),
                            enabled: !loaded.isSaving,
                          ),
                          const SizedBox(height: AppPaddings.md),
                          AppTextField(
                            controller: _lastNameController,
                            label: AppStrings.lastNameLabel,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                            validator: (value) => AppValidators.validateRequired(
                              value,
                              fieldName: AppStrings.lastNameLabel,
                            ),
                            enabled: !loaded.isSaving,
                          ),
                          const SizedBox(height: AppPaddings.md),
                          AppTextField(
                            controller: _phoneController,
                            label: AppStrings.phoneLabel,
                            hintText: AppStrings.phoneHint,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            validator: AppValidators.validateTurkishPhone,
                            enabled: !loaded.isSaving,
                          ),
                          const SizedBox(height: AppPaddings.md),
                          AppTextField(
                            controller: _emailController,
                            label: AppStrings.emailLabel,
                            hintText: AppStrings.emailHint,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.done,
                            validator: AppValidators.validateEmail,
                            enabled: !loaded.isSaving,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppPaddings.lg),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          AppStrings.cvExperiencesSection,
                          style: AppStyles.sectionLabel,
                        ),
                        Text(
                          '${_experienceDrafts.length}/${UserCv.maxWorkExperiences}',
                          style: AppStyles.labelMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppPaddings.xs),
                    if (_experienceDrafts.isEmpty)
                      Container(
                        padding: AppPaddings.card,
                        decoration: AppStyles.infoBannerDecoration,
                        child: Text(
                          AppStrings.cvNoExperienceHint,
                          style: AppStyles.bodySmall,
                        ),
                      )
                    else
                      ...List.generate(_experienceDrafts.length, (index) {
                        final draft = _experienceDrafts[index];
                        return Padding(
                          padding:
                              const EdgeInsets.only(bottom: AppPaddings.sm),
                          child: WorkExperienceFormCard(
                            index: index,
                            catalog: catalog,
                            selectedProfessionId: draft.professionId,
                            selectedSubProfessionId: draft.subProfessionId,
                            companyController: draft.companyController,
                            startDateController: draft.startDateController,
                            endDateController: draft.endDateController,
                            skillsController: draft.skillsController,
                            startDate: draft.startDate,
                            endDate: draft.endDate,
                            isCurrent: draft.isCurrent,
                            legacyDuration: draft.legacyDuration,
                            enabled: !loaded.isSaving,
                            onProfessionChanged: (value) {
                              setState(() {
                                draft.professionId = value;
                                draft.subProfessionId = null;
                                final prof = value != null
                                    ? catalog.findProfession(value)
                                    : null;
                                if (prof?.requiresSkills != true) {
                                  draft.skillsController.clear();
                                }
                              });
                            },
                            onSubProfessionChanged: (value) {
                              setState(() => draft.subProfessionId = value);
                            },
                            onPickStartDate: () => _pickStartDate(index),
                            onPickEndDate: () => _pickEndDate(index),
                            onIsCurrentChanged: (checked) {
                              setState(() => draft.setIsCurrent(checked));
                            },
                            onRemove: () => _removeExperienceDraft(index),
                          ),
                        );
                      }),
                    if (canAddMore) ...[
                      const SizedBox(height: AppPaddings.sm),
                      AppButton(
                        label: AppStrings.cvAddJobButton,
                        variant: AppButtonVariant.secondary,
                        leadingIcon: Icons.add,
                        onPressed: loaded.isSaving ? null : _addExperienceDraft,
                      ),
                    ],
                  ],
                ),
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
            child: AppButton(
              label: loaded.hasExistingCv ? AppStrings.update : AppStrings.save,
              isLoading: loaded.isSaving,
              onPressed: () => _handleSave(loaded, catalog),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExperienceDraft {
  _ExperienceDraft({
    this.professionId,
    this.subProfessionId,
    String company = '',
    this.startDate,
    this.endDate,
    this.isCurrent = false,
    this.legacyDuration = '',
    String skills = '',
  })  : companyController = TextEditingController(text: company),
        startDateController = TextEditingController(
          text: startDate != null ? AppDateFormatter.formatDate(startDate) : '',
        ),
        endDateController = TextEditingController(
          text: isCurrent
              ? AppStrings.cvOngoingShort
              : (endDate != null ? AppDateFormatter.formatDate(endDate) : ''),
        ),
        skillsController = TextEditingController(text: skills);

  String? professionId;
  String? subProfessionId;
  DateTime? startDate;
  DateTime? endDate;
  bool isCurrent;
  String legacyDuration;
  final TextEditingController companyController;
  final TextEditingController startDateController;
  final TextEditingController endDateController;
  final TextEditingController skillsController;

  void setStartDate(DateTime date) {
    startDate = date;
    legacyDuration = '';
    startDateController.text = AppDateFormatter.formatDate(date);
  }

  void setEndDate(DateTime? date) {
    endDate = date;
    endDateController.text =
        date != null ? AppDateFormatter.formatDate(date) : '';
  }

  void setIsCurrent(bool value) {
    isCurrent = value;
    if (value) {
      endDate = null;
      endDateController.text = AppStrings.cvOngoingShort;
    } else {
      endDateController.text =
          endDate != null ? AppDateFormatter.formatDate(endDate!) : '';
    }
  }

  void dispose() {
    companyController.dispose();
    startDateController.dispose();
    endDateController.dispose();
    skillsController.dispose();
  }
}
