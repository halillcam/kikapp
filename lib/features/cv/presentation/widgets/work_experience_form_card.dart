import 'package:flutter/material.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/profile_card.dart';
import '../../../professions/data/models/profession.dart';
import '../../../professions/data/models/profession_catalog.dart';
import '../../data/models/work_experience.dart';

/// Tek bir iş deneyimi düzenleme kartı (`cvs/{uid}.son3Is[i]`).
///
/// CV oluşturma (Ekran 6) ve CV güncelleme (Ekran 16) formlarında en fazla
/// 3 adet dinamik olarak eklenir/kaldırılır.
/// - Başlangıç / bitiş tarihleri özel Türkçe takvimden seçilir; "Halen çalışıyorum"
///   işaretlenince bitiş tarihi devre dışı kalır.
/// - "Bildiği Programlar / Paketler / Servisler" alanı yalnızca seçilen meslekte
///   `requiresSkills == true` ise gösterilir.
class WorkExperienceFormCard extends StatelessWidget {
  const WorkExperienceFormCard({
    super.key,
    required this.index,
    required this.catalog,
    required this.selectedProfessionId,
    required this.selectedSubProfessionId,
    required this.companyController,
    required this.startDateController,
    required this.endDateController,
    required this.skillsController,
    required this.startDate,
    required this.endDate,
    required this.isCurrent,
    required this.legacyDuration,
    required this.enabled,
    required this.onProfessionChanged,
    required this.onSubProfessionChanged,
    required this.onPickStartDate,
    required this.onPickEndDate,
    required this.onIsCurrentChanged,
    required this.onRemove,
  });

  final int index;
  final ProfessionCatalog catalog;
  final String? selectedProfessionId;
  final String? selectedSubProfessionId;
  final TextEditingController companyController;
  final TextEditingController startDateController;
  final TextEditingController endDateController;
  final TextEditingController skillsController;
  final DateTime? startDate;
  final DateTime? endDate;
  final bool isCurrent;
  final String legacyDuration;
  final bool enabled;
  final ValueChanged<String?> onProfessionChanged;
  final ValueChanged<String?> onSubProfessionChanged;
  final VoidCallback onPickStartDate;
  final VoidCallback onPickEndDate;
  final ValueChanged<bool> onIsCurrentChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final Profession? selectedProfession = selectedProfessionId != null
        ? catalog.findProfession(selectedProfessionId!)
        : null;
    final subItems = selectedProfession?.subs ?? const [];
    final effectiveSubId = subItems.any((s) => s.id == selectedSubProfessionId)
        ? selectedSubProfessionId
        : null;
    final requiresSkills = selectedProfession?.requiresSkills ?? false;
    final hasLegacyOnly = startDate == null && legacyDuration.trim().isNotEmpty;

    final derivedDuration = startDate != null
        ? WorkExperience.buildDurationText(
            startDate: startDate,
            endDate: isCurrent ? null : endDate,
            isCurrent: isCurrent,
          )
        : '';

    return ProfileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppStrings.cvExperienceIndexTitle(index + 1),
                style: AppStyles.titleSmall,
              ),
              IconButton(
                onPressed: enabled ? onRemove : null,
                tooltip: AppStrings.cvRemoveExperienceTooltip,
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.delete_outline,
                  size: AppPaddings.iconSm,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppPaddings.sm),
          Text(
            AppStrings.cvProfessionLabel,
            style: AppStyles.labelMedium.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppPaddings.xxs + 2),
          DropdownButtonFormField<String>(
            initialValue: selectedProfession?.id,
            isExpanded: true,
            decoration: const InputDecoration(
              hintText: AppStrings.selectProfessionsTitle,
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
              fieldName: AppStrings.cvProfessionLabel,
            ),
            onChanged: enabled ? onProfessionChanged : null,
          ),
          if (subItems.isNotEmpty) ...[
            const SizedBox(height: AppPaddings.md),
            Text(
              AppStrings.cvSubProfessionLabel,
              style: AppStyles.labelMedium.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppPaddings.xxs + 2),
            DropdownButtonFormField<String>(
              initialValue: effectiveSubId,
              isExpanded: true,
              decoration: const InputDecoration(
                hintText: AppStrings.subCategoryOptionalHint,
              ),
              items: subItems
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
              onChanged: enabled ? onSubProfessionChanged : null,
            ),
          ],
          const SizedBox(height: AppPaddings.md),
          AppTextField(
            controller: companyController,
            label: AppStrings.cvCompanyLabel,
            hintText: AppStrings.cvCompanyHint,
            textCapitalization: TextCapitalization.words,
            validator: (value) => AppValidators.validateRequired(
              value,
              fieldName: AppStrings.cvCompanyLabel,
            ),
            enabled: enabled,
          ),
          const SizedBox(height: AppPaddings.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AppTextField(
                  controller: startDateController,
                  label: AppStrings.cvStartDateLabel,
                  hintText: AppStrings.cvPickDateHint,
                  readOnly: true,
                  enabled: enabled,
                  suffixIcon: const Icon(
                    Icons.calendar_today_outlined,
                    size: AppPaddings.iconSm,
                    color: AppColors.textSecondary,
                  ),
                  onTap: enabled ? onPickStartDate : null,
                  validator: (_) {
                    if (startDate == null && !hasLegacyOnly) {
                      return AppStrings.validationFieldRequired(
                        AppStrings.cvStartDateLabel,
                      );
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: AppPaddings.sm),
              Expanded(
                child: AppTextField(
                  controller: endDateController,
                  label: AppStrings.cvEndDateLabel,
                  hintText: isCurrent
                      ? AppStrings.cvOngoingShort
                      : AppStrings.cvPickDateHint,
                  readOnly: true,
                  enabled: enabled && !isCurrent,
                  suffixIcon: Icon(
                    Icons.calendar_today_outlined,
                    size: AppPaddings.iconSm,
                    color: isCurrent
                        ? AppColors.textDisabled
                        : AppColors.textSecondary,
                  ),
                  onTap: enabled && !isCurrent ? onPickEndDate : null,
                  validator: (_) {
                    if (isCurrent) return null;
                    if (startDate == null && hasLegacyOnly) return null;
                    if (endDate == null) {
                      return AppStrings.validationFieldRequired(
                        AppStrings.cvEndDateLabel,
                      );
                    }
                    if (startDate != null && endDate!.isBefore(startDate!)) {
                      return AppStrings.cvEndDateBeforeStartError;
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: AppPaddings.xs),
          InkWell(
            onTap: enabled ? () => onIsCurrentChanged(!isCurrent) : null,
            borderRadius: AppPaddings.borderRadiusSm,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppPaddings.xxs),
              child: Row(
                children: [
                  SizedBox(
                    width: AppPaddings.checkboxSize + AppPaddings.xs,
                    height: AppPaddings.checkboxSize + AppPaddings.xs,
                    child: Checkbox(
                      value: isCurrent,
                      onChanged: enabled
                          ? (value) => onIsCurrentChanged(value == true)
                          : null,
                    ),
                  ),
                  const SizedBox(width: AppPaddings.xs),
                  Expanded(
                    child: Text(
                      AppStrings.cvCurrentlyWorkingLabel,
                      style: AppStyles.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (derivedDuration.isNotEmpty) ...[
            const SizedBox(height: AppPaddings.xs),
            Container(
              padding: AppPaddings.cardCompact,
              decoration: AppStyles.subtleSurfaceDecoration,
              child: Text(
                '${AppStrings.cvDurationLabel}: $derivedDuration',
                style: AppStyles.labelMedium.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ] else if (hasLegacyOnly) ...[
            const SizedBox(height: AppPaddings.xs),
            Container(
              padding: AppPaddings.cardCompact,
              decoration: AppStyles.infoBannerDecoration,
              child: Text(
                AppStrings.cvLegacyDurationNote(legacyDuration.trim()),
                style: AppStyles.bodySmall,
              ),
            ),
          ],
          if (requiresSkills) ...[
            const SizedBox(height: AppPaddings.md),
            AppTextField(
              controller: skillsController,
              label: AppStrings.cvSkillsLabel,
              hintText: AppStrings.cvSkillsHint,
              maxLines: 2,
              enabled: enabled,
            ),
          ],
        ],
      ),
    );
  }
}
