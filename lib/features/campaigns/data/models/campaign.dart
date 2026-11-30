import 'package:equatable/equatable.dart';

import '../../../../core/constants/strings.dart';
import '../../../../core/utils/validators.dart';
import '../../../auth/data/models/listing_consent.dart';

/// KİK App kampanya veri modeli (`campaigns/{campaignId}`).
///
/// Anlaşmalı işletme (`campaignPartner`) tarafından oluşturulur; iş arayan ve
/// iş veren kullanıcıların `Kampanyalar` sekmesinde bitiş tarihine göre artan
/// sırada kart olarak gösterilir (v1'de detay ekranı ve QR yoktur).
class Campaign extends Equatable {
  const Campaign({
    required this.id,
    required this.ownerUid,
    required this.companyName,
    required this.product,
    required this.discountPercent,
    required this.endDate,
    this.createdAt,
  });

  final String id;
  final String ownerUid;
  final String companyName;
  final String product;
  final int discountPercent;
  final DateTime endDate;
  final DateTime? createdAt;

  /// Kartta gösterilecek biçimlendirilmiş indirim metni (`Tüm tatlılarda %10 indirim`).
  String get formattedOffer =>
      AppStrings.campaignTextFormat(product.trim(), discountPercent);

  /// Kampanyanın verilen referans zamana göre hâlâ aktif olup olmadığını döner.
  bool isActiveAt([DateTime? reference]) {
    return endDate.isAfter(reference ?? DateTime.now());
  }

  /// Kampanya oluşturma alanlarını doğrular (`discountPercent` 1-100, `endDate` max +30 gün).
  static String? validateCreate({
    required String ownerUid,
    required String companyName,
    required String product,
    required int? discountPercent,
    required DateTime? endDate,
    DateTime? now,
  }) {
    if (ownerUid.trim().isEmpty) {
      return AppStrings.errorUnauthenticated;
    }

    final textError = AppValidators.validateRequired(
          companyName,
          fieldName: 'Firma Adı',
        ) ??
        AppValidators.validateRequired(
          product,
          fieldName: AppStrings.campaignProductLabel,
        );
    if (textError != null) return textError;

    final discountError = AppValidators.validateDiscountPercent(
      discountPercent?.toString(),
    );
    if (discountError != null) return discountError;

    return AppValidators.validateCampaignEndDate(endDate, now: now);
  }

  factory Campaign.fromMap(Map<String, dynamic> map, {String? id}) {
    final resolvedId = (id ?? map['id'] as String? ?? '').trim();
    final rawDiscount = map['discountPercent'];
    final discount = rawDiscount is num
        ? rawDiscount.toInt()
        : int.tryParse(rawDiscount?.toString() ?? '') ?? 0;

    return Campaign(
      id: resolvedId,
      ownerUid: (map['ownerUid'] as String? ?? '').trim(),
      companyName: (map['companyName'] as String? ?? '').trim(),
      product: (map['product'] as String? ?? '').trim(),
      discountPercent: discount,
      endDate: parseModelDateTime(map['endDate']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      createdAt: parseModelDateTime(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'ownerUid': ownerUid.trim(),
      'companyName': companyName.trim(),
      'product': product.trim(),
      'discountPercent': discountPercent,
      'endDate': endDate,
      'createdAt': createdAt,
    };
  }

  Campaign copyWith({
    String? id,
    String? ownerUid,
    String? companyName,
    String? product,
    int? discountPercent,
    DateTime? endDate,
    Object? createdAt = _campaignUnset,
  }) {
    return Campaign(
      id: id ?? this.id,
      ownerUid: ownerUid ?? this.ownerUid,
      companyName: companyName ?? this.companyName,
      product: product ?? this.product,
      discountPercent: discountPercent ?? this.discountPercent,
      endDate: endDate ?? this.endDate,
      createdAt: identical(createdAt, _campaignUnset)
          ? this.createdAt
          : createdAt as DateTime?,
    );
  }

  @override
  List<Object?> get props => [
        id,
        ownerUid,
        companyName,
        product,
        discountPercent,
        endDate,
        createdAt,
      ];
}

const Object _campaignUnset = Object();
