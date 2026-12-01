import 'package:flutter/material.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../data/models/profession.dart';

/// Tek bir meslek satırı ve seçildiğinde altında açılan çoklu alt kategori chip'leri.
///
/// Stitch "Meslek Seçimi (Alt Kategoriler Açık)" ekranına uygun olarak:
/// - Meslek seçildiğinde satır kenarlığı koyulaşır ve altında alt kategoriler açılır.
/// - 2 meslek seçiliyse diğer seçilmemiş meslekler soluk ve pasif görünür.
class ProfessionSelectorTile extends StatelessWidget {
  const ProfessionSelectorTile({
    super.key,
    required this.profession,
    required this.isSelected,
    required this.isDisabled,
    required this.selectedSubIds,
    required this.onToggleProfession,
    required this.onToggleSubProfession,
  });

  final Profession profession;
  final bool isSelected;
  final bool isDisabled;
  final List<String> selectedSubIds;
  final VoidCallback onToggleProfession;
  final ValueChanged<String> onToggleSubProfession;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: isDisabled ? 0.45 : 1.0,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppPaddings.borderRadiusLg,
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected
                ? AppPaddings.borderWidthThick
                : AppPaddings.borderWidth,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: isDisabled ? null : onToggleProfession,
              borderRadius: AppPaddings.borderRadiusLg,
              child: Padding(
                padding: AppPaddings.card,
                child: Row(
                  children: [
                    Container(
                      width: AppPaddings.checkboxSize,
                      height: AppPaddings.checkboxSize,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.surface,
                        borderRadius: AppPaddings.borderRadiusXs,
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.borderStrong,
                          width: AppPaddings.borderWidthThick,
                        ),
                      ),
                      child: isSelected
                          ? const Icon(
                              Icons.check,
                              size: AppPaddings.iconXs,
                              color: AppColors.onPrimary,
                            )
                          : null,
                    ),
                    const SizedBox(width: AppPaddings.sm),
                    Expanded(
                      child: Text(
                        profession.name,
                        style: AppStyles.titleSmall.copyWith(
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                    Icon(
                      isSelected
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      size: AppPaddings.iconMd,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
            if (isSelected && profession.subs.isNotEmpty) ...[
              const Divider(),
              Padding(
                padding: AppPaddings.card,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.subCategoriesOptionalLabel,
                      style: AppStyles.labelMedium,
                    ),
                    const SizedBox(height: AppPaddings.sm),
                    Wrap(
                      spacing: AppPaddings.xs,
                      runSpacing: AppPaddings.xs,
                      children: profession.subs.map((sub) {
                        final isSubSelected = selectedSubIds.contains(sub.id);
                        return GestureDetector(
                          onTap: () => onToggleSubProfession(sub.id),
                          child: Container(
                            padding: AppPaddings.chip,
                            decoration: isSubSelected
                                ? AppStyles.selectedPillDecoration
                                : AppStyles.pillDecoration,
                            child: Text(
                              sub.name,
                              style: AppStyles.labelMedium.copyWith(
                                color: isSubSelected
                                    ? AppColors.onPrimary
                                    : AppColors.textPrimary,
                                fontWeight: isSubSelected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        );
                      }).toList(growable: false),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
