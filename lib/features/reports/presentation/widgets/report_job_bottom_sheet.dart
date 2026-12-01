import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../cubit/reports_cubit.dart';
import '../../cubit/reports_state.dart';
import '../../data/models/report_job_type.dart';

/// İlan şikayet etme bottom sheet'i (Ekran 28 — Stitch tasarımı).
///
/// İlan detay (Ekran 8) ve Günlük iş detay (Ekran 13) ekranlarındaki üç nokta
/// menüsünden açılır. Tek seçimli şikayet sebebi ve en fazla 300 karakterlik
/// isteğe bağlı açıklama alır; her kullanıcı bir ilanı en fazla bir kez
/// şikayet edebilir.
class ReportJobBottomSheet extends StatefulWidget {
  const ReportJobBottomSheet({
    super.key,
    required this.jobId,
    required this.jobType,
    required this.reporterUid,
  });

  final String jobId;
  final ReportJobType jobType;
  final String reporterUid;

  /// Bottom sheet'i açar ve mevcut [ReportsCubit] örneğini içeri taşır.
  static Future<bool?> show(
    BuildContext context, {
    required String jobId,
    required ReportJobType jobType,
    required String reporterUid,
  }) {
    final reportsCubit = context.read<ReportsCubit>();
    reportsCubit.reset();

    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: AppPaddings.bottomSheetRadius,
        side: BorderSide(
          color: AppColors.border,
          width: AppPaddings.borderWidth,
        ),
      ),
      builder: (_) => BlocProvider.value(
        value: reportsCubit,
        child: ReportJobBottomSheet(
          jobId: jobId,
          jobType: jobType,
          reporterUid: reporterUid,
        ),
      ),
    );
  }

  @override
  State<ReportJobBottomSheet> createState() => _ReportJobBottomSheetState();
}

class _ReportJobBottomSheetState extends State<ReportJobBottomSheet> {
  final _noteController = TextEditingController();
  String? _selectedReason;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    final reason = _selectedReason;
    if (reason == null) return;

    await context.read<ReportsCubit>().submitReport(
          jobId: widget.jobId,
          jobType: widget.jobType,
          reporterUid: widget.reporterUid,
          reason: reason,
          note: _noteController.text.trim(),
        );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return BlocConsumer<ReportsCubit, ReportsState>(
      listener: (context, state) {
        if (state is ReportsSuccess) {
          Navigator.of(context).pop(true);
        }
      },
      builder: (context, state) {
        final isSubmitting = state is ReportsSubmitting;
        final errorMessage = state is ReportsError ? state.failure.message : null;

        return Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: AppPaddings.bottomSheet,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: AppPaddings.handleBarWidth,
                      height: AppPaddings.handleBarHeight,
                      decoration: const BoxDecoration(
                        color: AppColors.gray300,
                        borderRadius: AppPaddings.borderRadiusFull,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppPaddings.md),
                  Text(
                    AppStrings.reportJobTitle,
                    style: AppStyles.titleLarge,
                  ),
                  const SizedBox(height: AppPaddings.xxs),
                  Text(
                    AppStrings.reportJobSubtitle,
                    style: AppStyles.bodySmall,
                  ),
                  const SizedBox(height: AppPaddings.md),
                  ...AppStrings.reportReasons.map((reason) {
                    final isSelected = _selectedReason == reason;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppPaddings.xs),
                      child: InkWell(
                        onTap: isSubmitting
                            ? null
                            : () => setState(() => _selectedReason = reason),
                        borderRadius: AppPaddings.borderRadiusMd,
                        child: Container(
                          padding: AppPaddings.listItem,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.surfaceLow
                                : AppColors.surface,
                            borderRadius: AppPaddings.borderRadiusMd,
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.border,
                              width: isSelected
                                  ? AppPaddings.borderWidthThick
                                  : AppPaddings.borderWidth,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: AppPaddings.checkboxSize,
                                height: AppPaddings.checkboxSize,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.surface,
                                  border: Border.all(
                                    color: isSelected
                                        ? AppColors.primary
                                        : AppColors.borderStrong,
                                    width: AppPaddings.borderWidthThick,
                                  ),
                                ),
                                child: isSelected
                                    ? const Center(
                                        child: SizedBox(
                                          width: AppPaddings.badgeDotSize,
                                          height: AppPaddings.badgeDotSize,
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              color: AppColors.onPrimary,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        ),
                                      )
                                    : null,
                              ),
                              const SizedBox(width: AppPaddings.sm),
                              Expanded(
                                child: Text(
                                  reason,
                                  style: AppStyles.bodyMedium.copyWith(
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: AppPaddings.sm),
                  AppTextField(
                    controller: _noteController,
                    label: AppStrings.reportNoteLabel,
                    hintText: AppStrings.reportNoteHint,
                    maxLines: 3,
                    minLines: 2,
                    maxLength: AppValidators.maxReportNoteLength,
                    enabled: !isSubmitting,
                  ),
                  if (errorMessage != null) ...[
                    const SizedBox(height: AppPaddings.xs),
                    Text(
                      errorMessage,
                      style: AppStyles.error,
                    ),
                  ],
                  const SizedBox(height: AppPaddings.md),
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          label: AppStrings.cancel,
                          variant: AppButtonVariant.secondary,
                          onPressed: isSubmitting
                              ? null
                              : () => Navigator.of(context).pop(false),
                        ),
                      ),
                      const SizedBox(width: AppPaddings.sm),
                      Expanded(
                        child: AppButton(
                          label: AppStrings.send,
                          isLoading: isSubmitting,
                          onPressed: _selectedReason == null
                              ? null
                              : _handleSubmit,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
