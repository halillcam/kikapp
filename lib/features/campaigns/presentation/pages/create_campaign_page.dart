import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/campaign_card.dart';
import '../../../auth/data/models/app_user.dart';
import '../../cubit/campaigns_cubit.dart';
import '../../data/models/campaign.dart';

/// Kampanyacı yeni kampanya oluşturma ekranı (Ekran 33).
///
/// Firma adı kullanıcının profilinden otomatik doldurulur; ürün/konu,
/// %1-100 indirim oranı ve en fazla +30 günlük bitiş tarihi seçilirken
/// ekranın alt bölümünde gerçek [CampaignCard] ile canlı önizleme güncellenir.
class CreateCampaignPage extends StatefulWidget {
  const CreateCampaignPage({
    super.key,
    required this.user,
  });

  final AppUser user;

  @override
  State<CreateCampaignPage> createState() => _CreateCampaignPageState();
}

class _CreateCampaignPageState extends State<CreateCampaignPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _companyNameController;
  late final TextEditingController _productController;
  late final TextEditingController _discountController;
  late final TextEditingController _endDateController;

  DateTime? _selectedEndDate;
  String? _dateErrorText;
  String? _submitErrorText;

  @override
  void initState() {
    super.initState();
    final companyName = (widget.user.companyName ?? '').trim();
    final companyTitle = (widget.user.companyTitle ?? '').trim();
    final initialCompany = companyName.isNotEmpty
        ? companyName
        : (companyTitle.isNotEmpty ? companyTitle : widget.user.fullName.trim());
    _companyNameController = TextEditingController(text: initialCompany);
    _productController = TextEditingController();
    _discountController = TextEditingController();
    _endDateController = TextEditingController();
  }

  @override
  void dispose() {
    _companyNameController.dispose();
    _productController.dispose();
    _discountController.dispose();
    _endDateController.dispose();
    super.dispose();
  }

  DateTime _resolveEndDateTime(DateTime picked) {
    final now = DateTime.now();
    final safeMax = now
        .add(const Duration(days: AppValidators.maxCampaignDays))
        .subtract(const Duration(minutes: 5));
    final endOfDay = DateTime(picked.year, picked.month, picked.day, 23, 59, 59);
    if (!endOfDay.isAfter(safeMax)) {
      return endOfDay;
    }
    // 30. gün seçildiğinde Firestore `endDate <= request.time + 30d`
    // güvenlik kuralını aşmamak için saat/dakikayı sınır içine çeker.
    if (safeMax.year == picked.year &&
        safeMax.month == picked.month &&
        safeMax.day == picked.day) {
      return safeMax;
    }
    return DateTime(picked.year, picked.month, picked.day, 0, 1);
  }

  Future<void> _pickEndDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final firstDate = today.add(const Duration(days: 1));
    final lastDate =
        today.add(const Duration(days: AppValidators.maxCampaignDays));

    final initialDate = _selectedEndDate != null
        ? DateTime(
            _selectedEndDate!.year,
            _selectedEndDate!.month,
            _selectedEndDate!.day,
          )
        : today.add(const Duration(days: 7));

    final clampedInitial = initialDate.isBefore(firstDate)
        ? firstDate
        : (initialDate.isAfter(lastDate) ? lastDate : initialDate);

    final picked = await showDatePicker(
      context: context,
      initialDate: clampedInitial,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: AppStrings.campaignEndDateLabel,
      cancelText: AppStrings.cancel,
      confirmText: AppStrings.confirm,
    );
    if (picked == null || !mounted) return;

    final resolved = _resolveEndDateTime(picked);
    setState(() {
      _selectedEndDate = resolved;
      _endDateController.text = AppDateFormatter.formatDate(resolved);
      _dateErrorText = AppValidators.validateCampaignEndDate(resolved);
      _submitErrorText = null;
    });
  }

  Future<void> _handlePublish() async {
    final dateErr = AppValidators.validateCampaignEndDate(_selectedEndDate);
    setState(() {
      _dateErrorText = dateErr;
      _submitErrorText = null;
    });

    final formValid = _formKey.currentState?.validate() ?? false;
    if (!formValid || dateErr != null) return;

    final cubit = context.read<CampaignsCubit>();
    final created = await cubit.createCampaign(
      ownerUid: widget.user.uid,
      companyName: _companyNameController.text.trim(),
      product: _productController.text.trim(),
      discountPercent: int.tryParse(_discountController.text.trim()),
      endDate: _selectedEndDate,
    );

    if (!mounted) return;
    if (created != null) {
      Navigator.of(context).pop(true);
      return;
    }

    setState(() {
      _submitErrorText = cubit.state.failure?.message ?? AppStrings.errorGeneric;
    });
  }

  Campaign _buildPreviewCampaign() {
    final company = _companyNameController.text.trim().isNotEmpty
        ? _companyNameController.text.trim()
        : AppStrings.companyNameLabel;
    final product = _productController.text.trim().isNotEmpty
        ? _productController.text.trim()
        : 'Tüm ürünlerde';
    final parsedDiscount = int.tryParse(_discountController.text.trim());
    final discount = (parsedDiscount != null &&
            parsedDiscount >= AppValidators.minDiscountPercent &&
            parsedDiscount <= AppValidators.maxDiscountPercent)
        ? parsedDiscount
        : 15;
    final endDate = _selectedEndDate ??
        DateTime.now().add(const Duration(days: 7));

    return Campaign(
      id: 'preview',
      ownerUid: widget.user.uid,
      companyName: company,
      product: product,
      discountPercent: discount,
      endDate: endDate,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSubmitting = context.select<CampaignsCubit, bool>(
      (cubit) => cubit.state.isSubmitting,
    );
    final previewCampaign = _buildPreviewCampaign();

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.createCampaignTitle),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(AppPaddings.dividerThickness),
          child: Divider(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppPaddings.screenList,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  label: AppStrings.companyNameLabel,
                  controller: _companyNameController,
                  enabled: !isSubmitting,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => setState(() => _submitErrorText = null),
                  validator: (value) => AppValidators.validateRequired(
                    value,
                    fieldName: AppStrings.companyNameLabel,
                  ),
                ),
                const SizedBox(height: AppPaddings.md),
                AppTextField(
                  label: AppStrings.campaignProductLabel,
                  hintText: AppStrings.campaignProductHint,
                  controller: _productController,
                  enabled: !isSubmitting,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => setState(() => _submitErrorText = null),
                  validator: (value) => AppValidators.validateRequired(
                    value,
                    fieldName: AppStrings.campaignProductLabel,
                  ),
                ),
                const SizedBox(height: AppPaddings.md),
                AppTextField(
                  label: AppStrings.campaignDiscountLabel,
                  hintText: AppStrings.campaignDiscountHint,
                  controller: _discountController,
                  enabled: !isSubmitting,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ],
                  onChanged: (_) => setState(() => _submitErrorText = null),
                  validator: AppValidators.validateDiscountPercent,
                ),
                const SizedBox(height: AppPaddings.md),
                AppTextField(
                  label: AppStrings.campaignEndDateLabel,
                  hintText: AppStrings.campaignEndDatePickerHint,
                  helperText: AppStrings.campaignEndDateHelper,
                  errorText: _dateErrorText,
                  controller: _endDateController,
                  readOnly: true,
                  enabled: !isSubmitting,
                  onTap: _pickEndDate,
                  suffixIcon: const Icon(
                    Icons.calendar_today_outlined,
                    size: AppPaddings.iconSm,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppPaddings.lg),
                Text(
                  AppStrings.campaignPreviewTitle,
                  style: AppStyles.titleSmall,
                ),
                const SizedBox(height: AppPaddings.xs),
                CampaignCard(campaign: previewCampaign),
                const SizedBox(height: AppPaddings.md),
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
                          AppStrings.campaignPartnerPublishNote,
                          style: AppStyles.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_submitErrorText != null) ...[
                  const SizedBox(height: AppPaddings.md),
                  Text(_submitErrorText!, style: AppStyles.error),
                ],
                const SizedBox(height: AppPaddings.lg),
                AppButton(
                  label: AppStrings.publishCampaignButton,
                  isLoading: isSubmitting,
                  onPressed: _handlePublish,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
