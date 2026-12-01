import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../applications/cubit/applications_cubit.dart';
import '../../../applications/data/models/application_status.dart';
import '../../../applications/data/models/job_application.dart';

/// Başvuruyu Onayla / Reddet geri bildirim sayfası/alt paneli (Ekran 22).
///
/// İş veren onay veya red kararı verirken başvurana iletilecek mesajı
/// zorunlu olarak yazar (`employerMessage` — en fazla 300 karakter).
class ApplicationResponseSheet extends StatefulWidget {
  const ApplicationResponseSheet({
    super.key,
    required this.application,
    required this.targetStatus,
  });

  final JobApplication application;
  final ApplicationStatus targetStatus;

  /// Onay/Red geri bildirim modalını açar; işlem başarıyla tamamlanırsa `true` döner.
  static Future<bool> show(
    BuildContext context, {
    required JobApplication application,
    required ApplicationStatus targetStatus,
  }) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: AppPaddings.bottomSheetRadius,
      ),
      builder: (_) => ApplicationResponseSheet(
        application: application,
        targetStatus: targetStatus,
      ),
    );
    return result ?? false;
  }

  @override
  State<ApplicationResponseSheet> createState() =>
      _ApplicationResponseSheetState();
}

class _ApplicationResponseSheetState extends State<ApplicationResponseSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _messageController;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _messageController = TextEditingController();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  bool get _isApproval => widget.targetStatus == ApplicationStatus.approved;

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final cubit = context.read<ApplicationsCubit>();
    final ok = await cubit.respondToApplication(
      appId: widget.application.id,
      status: widget.targetStatus,
      employerMessage: _messageController.text.trim(),
    );

    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
      return;
    }

    setState(() {
      _isSubmitting = false;
      _errorMessage = cubit.state.failure?.message ?? AppStrings.errorGeneric;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppPaddings.lg,
        AppPaddings.sm,
        AppPaddings.lg,
        AppPaddings.lg + bottomInset,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: AppPaddings.handleBarWidth,
                  height: AppPaddings.handleBarHeight,
                  decoration: const BoxDecoration(
                    color: AppColors.borderStrong,
                    borderRadius: AppPaddings.borderRadiusFull,
                  ),
                ),
              ),
              const SizedBox(height: AppPaddings.md),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _isApproval
                          ? AppStrings.approveApplicationTitle
                          : AppStrings.rejectApplicationTitle,
                      style: AppStyles.titleLarge,
                    ),
                  ),
                  IconButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close),
                    tooltip: AppStrings.close,
                  ),
                ],
              ),
              const SizedBox(height: AppPaddings.xs),
              Text(
                widget.application.applicantName.trim().isNotEmpty
                    ? '${widget.application.applicantName} • ${widget.application.jobTitle}'
                    : widget.application.jobTitle,
                style: AppStyles.labelMedium,
              ),
              const SizedBox(height: AppPaddings.sm),
              Container(
                padding: AppPaddings.cardCompact,
                decoration: AppStyles.infoBannerDecoration,
                child: Text(
                  AppStrings.applicationResponseHelper,
                  style: AppStyles.bodySmall.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: AppPaddings.md),
              AppTextField(
                label: AppStrings.employerFeedbackLabel,
                hintText: AppStrings.employerFeedbackHint,
                controller: _messageController,
                enabled: !_isSubmitting,
                maxLines: 4,
                minLines: 3,
                maxLength: 300,
                textInputAction: TextInputAction.newline,
                validator: (value) {
                  final req = AppValidators.validateRequired(
                    value,
                    fieldName: AppStrings.employerFeedbackLabel,
                  );
                  if (req != null) return req;
                  return AppValidators.validateReportNote(value);
                },
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: AppPaddings.sm),
                Text(_errorMessage!, style: AppStyles.error),
              ],
              const SizedBox(height: AppPaddings.md),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: AppStrings.cancel,
                      variant: AppButtonVariant.secondary,
                      onPressed: _isSubmitting
                          ? null
                          : () => Navigator.of(context).pop(false),
                    ),
                  ),
                  const SizedBox(width: AppPaddings.sm),
                  Expanded(
                    flex: 2,
                    child: AppButton(
                      label: _isApproval
                          ? AppStrings.approveAndSendButton
                          : AppStrings.rejectAndSendButton,
                      isLoading: _isSubmitting,
                      onPressed: _submit,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
