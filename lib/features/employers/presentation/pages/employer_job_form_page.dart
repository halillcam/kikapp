import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/segmented_tab_bar.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../daily_jobs/cubit/daily_jobs_cubit.dart';
import '../../../daily_jobs/cubit/daily_jobs_state.dart';
import '../../../daily_jobs/data/models/daily_job.dart';
import '../../../jobs/cubit/jobs_cubit.dart';
import '../../../jobs/cubit/jobs_state.dart';
import '../../../jobs/data/models/job_posting.dart';
import '../../../jobs/data/models/job_type.dart';
import '../../../professions/cubit/professions_cubit.dart';
import '../../../professions/cubit/professions_state.dart';
import '../../../professions/data/models/profession.dart';
import '../../../professions/data/models/profession_catalog.dart';

/// İş ilanı formunda seçilebilen ilan türü.
enum EmployerFormJobKind {
  partTime,
  fullTime,
  daily,
}

/// İş verenin yeni ilan girme (Ekran 20) ve mevcut ilanı düzenleme (Ekran 27) ekranı.
///
/// - Oluşturma modunda `Part time` / `Full time` (normal) ile `Günlük İş`
///   seçimine göre form alanları dinamik olarak değişir.
/// - Düzenleme modunda meslek, alt kategori ve ilan tipi kilit ikonuyla
///   salt okunur gösterilir ve yalnızca düzenlenebilir alanlar gönderilir.
class EmployerJobFormPage extends StatefulWidget {
  const EmployerJobFormPage({
    super.key,
    required this.user,
    this.initialKind = EmployerFormJobKind.fullTime,
    this.existingNormalJob,
    this.existingDailyJob,
  }) : assert(
          existingNormalJob == null || existingDailyJob == null,
          'Aynı anda yalnızca bir ilan düzenlenebilir.',
        );

  final AppUser user;
  final EmployerFormJobKind initialKind;
  final JobPosting? existingNormalJob;
  final DailyJob? existingDailyJob;

  bool get isEditMode =>
      existingNormalJob != null || existingDailyJob != null;

  @override
  State<EmployerJobFormPage> createState() => _EmployerJobFormPageState();
}

class _EmployerJobFormPageState extends State<EmployerJobFormPage> {
  final _formKey = GlobalKey<FormState>();

  late EmployerFormJobKind _selectedKind;
  String? _selectedProfessionId;
  String? _selectedSubProfessionId;
  bool _requiresSkills = false;

  late final TextEditingController _titleController;
  late final TextEditingController _subtitleController;
  late final TextEditingController _salaryMinController;
  late final TextEditingController _salaryMaxController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _requiredSkillsController;

  late final TextEditingController _locationController;
  late final TextEditingController _timeStartController;
  late final TextEditingController _timeEndController;
  late final TextEditingController _dailyBudgetController;
  final List<TextEditingController> _requirementControllers = [];

  @override
  void initState() {
    super.initState();

    final normal = widget.existingNormalJob;
    final daily = widget.existingDailyJob;

    if (normal != null) {
      _selectedKind = normal.jobType == JobType.partTime
          ? EmployerFormJobKind.partTime
          : EmployerFormJobKind.fullTime;
      _selectedProfessionId = normal.profession;
      _selectedSubProfessionId = normal.subProfession;
      _requiresSkills = normal.requiresSkills;
      _titleController = TextEditingController(text: normal.title);
      _subtitleController = TextEditingController(text: normal.subtitle);
      final salaryParts = _splitRange(normal.salaryRange);
      _salaryMinController = TextEditingController(text: salaryParts.$1);
      _salaryMaxController = TextEditingController(text: salaryParts.$2);
      _descriptionController = TextEditingController(text: normal.description);
      _requiredSkillsController = TextEditingController(
        text: normal.requiredSkills,
      );

      _locationController = TextEditingController();
      _timeStartController = TextEditingController();
      _timeEndController = TextEditingController();
      _dailyBudgetController = TextEditingController();
    } else if (daily != null) {
      _selectedKind = EmployerFormJobKind.daily;
      _selectedProfessionId = daily.profession;
      _selectedSubProfessionId = daily.subProfession;
      _requiresSkills = daily.requiresSkills;
      _titleController = TextEditingController(text: daily.title);
      _subtitleController = TextEditingController();
      _salaryMinController = TextEditingController();
      _salaryMaxController = TextEditingController();
      _descriptionController = TextEditingController();
      _requiredSkillsController = TextEditingController(
        text: daily.requiredSkills,
      );

      _locationController = TextEditingController(text: daily.location);
      final timeParts = _splitRange(daily.timeRange);
      _timeStartController = TextEditingController(text: timeParts.$1);
      _timeEndController = TextEditingController(text: timeParts.$2);
      final budgetStr = daily.dailyBudget == daily.dailyBudget.roundToDouble()
          ? daily.dailyBudget.round().toString()
          : daily.dailyBudget.toString();
      _dailyBudgetController = TextEditingController(text: budgetStr);
      for (final req in daily.requirements) {
        _requirementControllers.add(TextEditingController(text: req));
      }
    } else {
      _selectedKind = widget.initialKind;
      _titleController = TextEditingController();
      _subtitleController = TextEditingController();
      _salaryMinController = TextEditingController();
      _salaryMaxController = TextEditingController();
      _descriptionController = TextEditingController();
      _requiredSkillsController = TextEditingController();
      _locationController = TextEditingController();
      _timeStartController = TextEditingController();
      _timeEndController = TextEditingController();
      _dailyBudgetController = TextEditingController();
    }

    final profState = context.read<ProfessionsCubit>().state;
    if (profState is ProfessionsInitial) {
      context.read<ProfessionsCubit>().loadCatalog();
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _subtitleController.dispose();
    _salaryMinController.dispose();
    _salaryMaxController.dispose();
    _descriptionController.dispose();
    _requiredSkillsController.dispose();
    _locationController.dispose();
    _timeStartController.dispose();
    _timeEndController.dispose();
    _dailyBudgetController.dispose();
    for (final c in _requirementControllers) {
      c.dispose();
    }
    super.dispose();
  }

  (String, String) _splitRange(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return ('', '');
    final idx = trimmed.indexOf(' - ');
    if (idx == -1) return (trimmed, '');
    return (
      trimmed.substring(0, idx).trim(),
      trimmed.substring(idx + 3).trim(),
    );
  }

  String _joinRange(String start, String end) {
    final s = start.trim();
    final e = end.trim();
    if (s.isNotEmpty && e.isNotEmpty) return '$s - $e';
    if (s.isNotEmpty) return s;
    return e;
  }

  ProfessionCatalog _resolveCatalog(ProfessionsState state) {
    if (state is ProfessionsLoaded) return state.catalog;
    return ProfessionCatalog.fromFallback();
  }

  String _kindDisplayName(EmployerFormJobKind kind) {
    return switch (kind) {
      EmployerFormJobKind.partTime => AppStrings.partTimeLabel,
      EmployerFormJobKind.fullTime => AppStrings.fullTimeLabel,
      EmployerFormJobKind.daily => AppStrings.dailyJobLabel,
    };
  }

  void _addRequirement() {
    setState(() {
      _requirementControllers.add(TextEditingController());
    });
  }

  void _removeRequirement(int index) {
    if (index < 0 || index >= _requirementControllers.length) return;
    setState(() {
      final removed = _requirementControllers.removeAt(index);
      removed.dispose();
    });
  }

  Future<void> _handleSubmit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final jobsCubit = context.read<JobsCubit>();
    final dailyJobsCubit = context.read<DailyJobsCubit>();

    if (_selectedKind == EmployerFormJobKind.daily) {
      final budget = double.tryParse(
        _dailyBudgetController.text.trim().replaceAll(',', '.'),
      );
      final location = _locationController.text.trim();
      final timeRange = _joinRange(
        _timeStartController.text,
        _timeEndController.text,
      );
      final requirements = _requirementControllers
          .map((c) => c.text.trim())
          .where((text) => text.isNotEmpty)
          .toList(growable: false);

      final requiredSkills =
          _requiresSkills ? _requiredSkillsController.text.trim() : '';

      if (widget.existingDailyJob != null) {
        final updated = await dailyJobsCubit.updateDailyJob(
          currentJob: widget.existingDailyJob!,
          title: _titleController.text.trim(),
          dailyBudget: budget,
          location: location,
          timeRange: timeRange,
          requirements: requirements,
          requiresSkills: _requiresSkills,
          requiredSkills: requiredSkills,
        );
        if (updated != null && mounted) {
          _finishSuccess(AppStrings.jobUpdatedSuccess, EmployerFormJobKind.daily);
        }
        return;
      }

      final created = await dailyJobsCubit.createDailyJob(
        ownerUid: widget.user.uid,
        title: _titleController.text.trim(),
        profession: _selectedProfessionId ?? '',
        subProfession: _selectedSubProfessionId ?? '',
        dailyBudget: budget,
        location: location,
        timeRange: timeRange,
        requirements: requirements,
        requiresSkills: _requiresSkills,
        requiredSkills: requiredSkills,
      );
      if (created != null && mounted) {
        _finishSuccess(AppStrings.jobCreatedSuccess, EmployerFormJobKind.daily);
      }
      return;
    }

    // Normal iş ilanı (Part time | Full time)
    final salaryRange = _joinRange(
      _salaryMinController.text,
      _salaryMaxController.text,
    );
    final requiredSkills =
        _requiresSkills ? _requiredSkillsController.text.trim() : '';

    if (widget.existingNormalJob != null) {
      final updated = await jobsCubit.updateJob(
        currentJob: widget.existingNormalJob!,
        title: _titleController.text.trim(),
        subtitle: _subtitleController.text.trim(),
        description: _descriptionController.text.trim(),
        salaryRange: salaryRange,
        requiresSkills: _requiresSkills,
        requiredSkills: requiredSkills,
      );
      if (updated != null && mounted) {
        _finishSuccess(AppStrings.jobUpdatedSuccess, _selectedKind);
      }
      return;
    }

    final jobType = _selectedKind == EmployerFormJobKind.partTime
        ? JobType.partTime
        : JobType.fullTime;
    final created = await jobsCubit.createJob(
      ownerUid: widget.user.uid,
      title: _titleController.text.trim(),
      subtitle: _subtitleController.text.trim(),
      description: _descriptionController.text.trim(),
      salaryRange: salaryRange,
      profession: _selectedProfessionId ?? '',
      subProfession: _selectedSubProfessionId ?? '',
      jobType: jobType,
      requiresSkills: _requiresSkills,
      requiredSkills: requiredSkills,
    );
    if (created != null && mounted) {
      _finishSuccess(AppStrings.jobCreatedSuccess, _selectedKind);
    }
  }

  void _finishSuccess(String message, EmployerFormJobKind kind) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
    Navigator.of(context).pop(kind);
  }

  @override
  Widget build(BuildContext context) {
    final catalog = _resolveCatalog(context.watch<ProfessionsCubit>().state);
    final jobsSubmitting =
        context.select<JobsCubit, bool>((c) => c.state.isSubmitting);
    final dailySubmitting =
        context.select<DailyJobsCubit, bool>((c) => c.state.isSubmitting);
    final isSubmitting = jobsSubmitting || dailySubmitting;

    final selectedProfession = _selectedProfessionId != null
        ? catalog.findProfession(_selectedProfessionId!)
        : null;
    final subItems = selectedProfession?.subs ?? const [];

    return MultiBlocListener(
      listeners: [
        BlocListener<JobsCubit, JobsState>(
          listenWhen: (prev, next) =>
              next.failure != null && prev.failure != next.failure,
          listener: (context, state) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(state.failure!.message)));
            context.read<JobsCubit>().clearTransientStatus();
          },
        ),
        BlocListener<DailyJobsCubit, DailyJobsState>(
          listenWhen: (prev, next) =>
              next.failure != null && prev.failure != next.failure,
          listener: (context, state) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(state.failure!.message)));
            context.read<DailyJobsCubit>().clearTransientStatus();
          },
        ),
      ],
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.isEditMode
                ? AppStrings.editJobTitle
                : AppStrings.createJobTitle,
          ),
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(AppPaddings.dividerThickness),
            child: Divider(),
          ),
        ),
        body: SafeArea(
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
                        AppTextField(
                          controller: _titleController,
                          label: AppStrings.jobTitleLabel,
                          hintText: AppStrings.jobTitleHint,
                          textCapitalization: TextCapitalization.sentences,
                          textInputAction: TextInputAction.next,
                          validator: (value) => AppValidators.validateRequired(
                            value,
                            fieldName: AppStrings.jobTitleLabel,
                          ),
                          enabled: !isSubmitting,
                        ),
                        const SizedBox(height: AppPaddings.md),
                        if (_selectedKind != EmployerFormJobKind.daily) ...[
                          AppTextField(
                            controller: _subtitleController,
                            label: AppStrings.jobShortDescLabel,
                            hintText: AppStrings.jobShortDescHint,
                            textCapitalization: TextCapitalization.sentences,
                            textInputAction: TextInputAction.next,
                            enabled: !isSubmitting,
                          ),
                          const SizedBox(height: AppPaddings.md),
                        ],
                        if (widget.isEditMode)
                          _buildLockedCategorySection(catalog)
                        else
                          _buildEditableCategoryAndTypeSection(
                            catalog: catalog,
                            selectedProfession: selectedProfession,
                            subItems: subItems,
                            isSubmitting: isSubmitting,
                          ),
                        const SizedBox(height: AppPaddings.md),
                        _buildRequiresSkillsSection(isSubmitting),
                        const SizedBox(height: AppPaddings.md),
                        if (_selectedKind == EmployerFormJobKind.daily)
                          ..._buildDailyFields(isSubmitting)
                        else
                          ..._buildNormalFields(isSubmitting),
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
                  label: widget.isEditMode
                      ? AppStrings.saveChanges
                      : AppStrings.publishJobButton,
                  isLoading: isSubmitting,
                  onPressed: _handleSubmit,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEditableCategoryAndTypeSection({
    required ProfessionCatalog catalog,
    required Profession? selectedProfession,
    required List<dynamic> subItems,
    required bool isSubmitting,
  }) {
    final effectiveSubId = subItems.any((s) => s.id == _selectedSubProfessionId)
        ? _selectedSubProfessionId
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          AppStrings.professionLabel,
          style: AppStyles.labelMedium.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: AppPaddings.xxs + 2),
        DropdownButtonFormField<String>(
          initialValue: selectedProfession?.id,
          isExpanded: true,
          decoration: const InputDecoration(
            hintText: AppStrings.selectProfessionHint,
          ),
          items: catalog.items
              .map(
                (profession) => DropdownMenuItem<String>(
                  value: profession.id,
                  child: Text(
                    profession.name,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(growable: false),
          validator: (value) => AppValidators.validateRequired(
            value,
            fieldName: AppStrings.professionLabel,
          ),
          onChanged: isSubmitting
              ? null
              : (value) {
                  setState(() {
                    _selectedProfessionId = value;
                    _selectedSubProfessionId = null;
                    final nextRequires = value != null
                        ? (catalog.findProfession(value)?.requiresSkills ??
                            false)
                        : false;
                    _requiresSkills = nextRequires;
                    if (!nextRequires) {
                      _requiredSkillsController.clear();
                    }
                  });
                },
        ),
        const SizedBox(height: AppPaddings.md),
        Text(
          AppStrings.subProfessionLabel,
          style: AppStyles.labelMedium.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: AppPaddings.xxs + 2),
        DropdownButtonFormField<String>(
          key: ValueKey('sub_dropdown_${_selectedProfessionId ?? 'none'}'),
          initialValue: effectiveSubId,
          isExpanded: true,
          decoration: const InputDecoration(
            hintText: AppStrings.selectSubProfessionHint,
            helperText: AppStrings.subCategoryByProfessionHelper,
          ),
          items: selectedProfession == null
              ? const []
              : selectedProfession.subs
                  .map(
                    (sub) => DropdownMenuItem<String>(
                      value: sub.id,
                      child: Text(
                        sub.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(growable: false),
          validator: (value) => AppValidators.validateRequired(
            value,
            fieldName: AppStrings.subProfessionLabel,
          ),
          onChanged: isSubmitting || selectedProfession == null
              ? null
              : (value) => setState(() => _selectedSubProfessionId = value),
        ),
        const SizedBox(height: AppPaddings.md),
        Text(
          AppStrings.jobTypeLabel,
          style: AppStyles.labelMedium.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: AppPaddings.xxs + 2),
        SegmentedTabBar(
          tabs: const [
            AppStrings.partTimeLabel,
            AppStrings.fullTimeLabel,
            AppStrings.dailyJobLabel,
          ],
          selectedIndex: _selectedKind.index,
          onChanged: isSubmitting
              ? (_) {}
              : (index) => setState(
                    () => _selectedKind = EmployerFormJobKind.values[index],
                  ),
        ),
      ],
    );
  }

  Widget _buildLockedCategorySection(ProfessionCatalog catalog) {
    final profName = catalog.findProfession(_selectedProfessionId ?? '')?.name ??
        (_selectedProfessionId ?? '');
    final subName =
        catalog.findSubProfession(_selectedSubProfessionId ?? '')?.name ??
            (_selectedSubProfessionId ?? '');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: AppPaddings.cardCompact,
          decoration: AppStyles.infoBannerDecoration,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.lock_outline,
                size: AppPaddings.iconSm,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: AppPaddings.xs),
              Expanded(
                child: Text(
                  AppStrings.editJobCategoryLockedNote,
                  style: AppStyles.bodySmall,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppPaddings.sm),
        _LockedReadOnlyField(
          label: AppStrings.professionLabel,
          value: profName,
        ),
        const SizedBox(height: AppPaddings.xs),
        _LockedReadOnlyField(
          label: AppStrings.subProfessionLabel,
          value: subName,
        ),
        const SizedBox(height: AppPaddings.xs),
        _LockedReadOnlyField(
          label: AppStrings.jobTypeLabel,
          value: _kindDisplayName(_selectedKind),
        ),
      ],
    );
  }

  Widget _buildRequiresSkillsSection(bool isSubmitting) {
    return Container(
      padding: AppPaddings.cardCompact,
      decoration: AppStyles.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.jobRequiresSkillsTitle,
                      style: AppStyles.titleSmall,
                    ),
                    const SizedBox(height: AppPaddings.xxs),
                    Text(
                      AppStrings.jobRequiresSkillsSubtitle,
                      style: AppStyles.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppPaddings.sm),
              Switch(
                value: _requiresSkills,
                onChanged: isSubmitting
                    ? null
                    : (value) {
                        setState(() {
                          _requiresSkills = value;
                          if (!value) {
                            _requiredSkillsController.clear();
                          }
                        });
                      },
              ),
            ],
          ),
          if (_requiresSkills) ...[
            const SizedBox(height: AppPaddings.sm),
            AppTextField(
              controller: _requiredSkillsController,
              label: AppStrings.jobRequiredSkillsLabel,
              hintText: AppStrings.jobRequiredSkillsHint,
              maxLines: 2,
              enabled: !isSubmitting,
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildNormalFields(bool isSubmitting) {
    return [
      Text(
        AppStrings.salaryRangeLabel,
        style: AppStyles.labelMedium.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w500,
        ),
      ),
      const SizedBox(height: AppPaddings.xxs + 2),
      Row(
        children: [
          Expanded(
            child: AppTextField(
              controller: _salaryMinController,
              label: AppStrings.salaryMinLabel,
              hintText: AppStrings.salaryMinHint,
              textInputAction: TextInputAction.next,
              enabled: !isSubmitting,
            ),
          ),
          const SizedBox(width: AppPaddings.sm),
          Expanded(
            child: AppTextField(
              controller: _salaryMaxController,
              label: AppStrings.salaryMaxLabel,
              hintText: AppStrings.salaryMaxHint,
              textInputAction: TextInputAction.next,
              enabled: !isSubmitting,
            ),
          ),
        ],
      ),
      const SizedBox(height: AppPaddings.md),
      AppTextField(
        controller: _descriptionController,
        label: AppStrings.jobDetailLabel,
        hintText: AppStrings.jobDetailHint,
        minLines: 4,
        maxLines: 6,
        textCapitalization: TextCapitalization.sentences,
        validator: (value) => AppValidators.validateRequired(
          value,
          fieldName: AppStrings.jobDetailLabel,
        ),
        enabled: !isSubmitting,
      ),
    ];
  }

  List<Widget> _buildDailyFields(bool isSubmitting) {
    return [
      AppTextField(
        controller: _locationController,
        label: AppStrings.locationLabel,
        hintText: AppStrings.locationHint,
        prefixIcon: Icons.location_on_outlined,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        enabled: !isSubmitting,
      ),
      const SizedBox(height: AppPaddings.md),
      Text(
        AppStrings.timeRangeLabel,
        style: AppStyles.labelMedium.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w500,
        ),
      ),
      const SizedBox(height: AppPaddings.xxs + 2),
      Row(
        children: [
          Expanded(
            child: AppTextField(
              controller: _timeStartController,
              label: AppStrings.timeRangeStartLabel,
              hintText: AppStrings.timeRangeStartHint,
              textInputAction: TextInputAction.next,
              enabled: !isSubmitting,
            ),
          ),
          const SizedBox(width: AppPaddings.sm),
          Expanded(
            child: AppTextField(
              controller: _timeEndController,
              label: AppStrings.timeRangeEndLabel,
              hintText: AppStrings.timeRangeEndHint,
              textInputAction: TextInputAction.next,
              enabled: !isSubmitting,
            ),
          ),
        ],
      ),
      const SizedBox(height: AppPaddings.md),
      AppTextField(
        controller: _dailyBudgetController,
        label: AppStrings.dailyBudgetRequiredLabel,
        hintText: AppStrings.dailyBudgetHint,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: TextInputAction.next,
        validator: (value) => AppValidators.validatePositiveNumber(
          value,
          fieldName: AppStrings.dailyBudgetLabel,
        ),
        enabled: !isSubmitting,
      ),
      const SizedBox(height: AppPaddings.lg),
      Text(
        AppStrings.requirementsTitle,
        style: AppStyles.titleSmall,
      ),
      const SizedBox(height: AppPaddings.xxs),
      Text(
        AppStrings.requirementsHelper,
        style: AppStyles.bodySmall,
      ),
      const SizedBox(height: AppPaddings.sm),
      ...List.generate(_requirementControllers.length, (index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: AppPaddings.xs),
          child: Row(
            children: [
              Expanded(
                child: AppTextField(
                  controller: _requirementControllers[index],
                  hintText: AppStrings.requirementItemHint,
                  textCapitalization: TextCapitalization.sentences,
                  enabled: !isSubmitting,
                ),
              ),
              const SizedBox(width: AppPaddings.xs),
              IconButton(
                onPressed: isSubmitting ? null : () => _removeRequirement(index),
                tooltip: AppStrings.removeRequirementTooltip,
                icon: const Icon(
                  Icons.close,
                  size: AppPaddings.iconSm,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        );
      }),
      const SizedBox(height: AppPaddings.xs),
      AppButton(
        label: AppStrings.addRequirementButton,
        variant: AppButtonVariant.secondary,
        isCompact: true,
        leadingIcon: Icons.add,
        onPressed: isSubmitting ? null : _addRequirement,
      ),
    ];
  }
}

class _LockedReadOnlyField extends StatelessWidget {
  const _LockedReadOnlyField({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppPaddings.listItem,
      decoration: BoxDecoration(
        color: AppColors.inputFillDisabled,
        borderRadius: AppPaddings.borderRadiusMd,
        border: Border.all(
          color: AppColors.border,
          width: AppPaddings.borderWidth,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label, style: AppStyles.labelSmall),
                const SizedBox(height: AppPaddings.xxs - 2),
                Text(
                  value,
                  style: AppStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.lock_outline,
            size: AppPaddings.iconSm,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}
