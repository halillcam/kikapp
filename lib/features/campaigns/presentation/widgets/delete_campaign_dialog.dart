import 'package:flutter/material.dart';

import '../../../../core/constants/strings.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../data/models/campaign.dart';

/// Kampanya silme onay diyaloğu (Ekran 34).
///
/// Kampanyacıya silinen kampanyanın kullanıcılardan hemen kalkacağını ve
/// aylık 3 kampanya hakkının geri iade edilmeyeceğini açıkça bildirir.
abstract final class DeleteCampaignDialog {
  static Future<bool> show(
    BuildContext context, {
    required Campaign campaign,
  }) {
    return ConfirmDialog.show(
      context,
      icon: Icons.delete_outline,
      title: AppStrings.deleteCampaignConfirmTitle,
      body: '${campaign.formattedOffer}\n\n${AppStrings.deleteCampaignConfirmBody}',
      confirmLabel: AppStrings.delete,
      isDestructive: true,
    );
  }
}
