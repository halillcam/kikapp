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

/// Tek bir iş deneyimi düzenleme kartı (`cvs/{uid}.son3Is[i]`).
///
/// CV oluşturma (Ekran 6) ve CV güncelleme (Ekran 16) formlarında en fazla
/// 3 adet dinamik olarak eklenir/kaldırılır.
class WorkExperienceFormCard extends StatelessWidget {
  const WorkExperienceFormCard({
    super.key,
    required this.index,
    required this.catalog,
    required this.selectedProfessionId,
    required this.selectedSubProfessionId,
    required this.companyController,
    required this.durationController,
    required this.skillsController,
    required this.enabled,
    required this.onProfessionChanged,
    required this.onSubProfessionChanged,
    required this.onRemove,
  });

  final int index;
  final ProfessionCatalog catalog;
  final String? selectedProfessionId;
  final String? selectedSubProfessionId;
  final TextEditingController companyController;
  final TextEditingController durationController;
  final TextEditingController skillsController;
  final bool enabled;
  final ValueChanged<String?> onProfessionChanged;
  final ValueChanged<String?> onSubProfessionChanged;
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
          AppTextField(
            controller: durationController,
            label: AppStrings.cvDurationLabel,
            hintText: AppStrings.cvDurationHint,
            enabled: enabled,
          ),
          const SizedBox(height: AppPaddings.md),
          AppTextField(
            controller: skillsController,
            label: AppStrings.cvSkillsLabel,
            hintText: AppStrings.cvSkillsHint,
            maxLines: 2,
            enabled: enabled,
          ),
        ],
      ),
    );
  }
}
