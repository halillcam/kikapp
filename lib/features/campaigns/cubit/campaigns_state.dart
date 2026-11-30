import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../data/models/campaign.dart';
import '../data/models/campaign_quota.dart';

/// Kampanya işlemlerinde tamamlanan eylem türü.
enum CampaignsActionSuccess {
  created,
  deleted,
}

/// Kampanyalar (Ekran 31) ve Kampanyalarım (Ekran 32-34) akışlarının state tanımı.
class CampaignsState extends Equatable {
  const CampaignsState({
    this.activeCampaigns = const [],
    this.activeLastDoc,
    this.activeHasMore = false,
    this.hasLoadedActive = false,
    this.isLoadingActive = false,
    this.isLoadingMoreActive = false,
    this.hasNewCampaignsBadge = false,
    this.lastSeenAt,
    this.partnerCampaigns = const [],
    this.quota,
    this.hasLoadedPartner = false,
    this.isLoadingPartner = false,
    this.isSubmitting = false,
    this.actionSuccess,
    this.failure,
  });

  final List<Campaign> activeCampaigns;
  final Object? activeLastDoc;
  final bool activeHasMore;
  final bool hasLoadedActive;
  final bool isLoadingActive;
  final bool isLoadingMoreActive;
  final bool hasNewCampaignsBadge;
  final DateTime? lastSeenAt;

  final List<Campaign> partnerCampaigns;
  final CampaignQuota? quota;
  final bool hasLoadedPartner;
  final bool isLoadingPartner;

  final bool isSubmitting;
  final CampaignsActionSuccess? actionSuccess;
  final Failure? failure;

  bool get canCreateCampaign => quota?.canCreate ?? false;

  CampaignsState copyWith({
    List<Campaign>? activeCampaigns,
    Object? activeLastDoc = _campaignsStateUnset,
    bool? activeHasMore,
    bool? hasLoadedActive,
    bool? isLoadingActive,
    bool? isLoadingMoreActive,
    bool? hasNewCampaignsBadge,
    Object? lastSeenAt = _campaignsStateUnset,
    List<Campaign>? partnerCampaigns,
    Object? quota = _campaignsStateUnset,
    bool? hasLoadedPartner,
    bool? isLoadingPartner,
    bool? isSubmitting,
    Object? actionSuccess = _campaignsStateUnset,
    Object? failure = _campaignsStateUnset,
  }) {
    return CampaignsState(
      activeCampaigns: activeCampaigns ?? this.activeCampaigns,
      activeLastDoc: identical(activeLastDoc, _campaignsStateUnset)
          ? this.activeLastDoc
          : activeLastDoc,
      activeHasMore: activeHasMore ?? this.activeHasMore,
      hasLoadedActive: hasLoadedActive ?? this.hasLoadedActive,
      isLoadingActive: isLoadingActive ?? this.isLoadingActive,
      isLoadingMoreActive: isLoadingMoreActive ?? this.isLoadingMoreActive,
      hasNewCampaignsBadge: hasNewCampaignsBadge ?? this.hasNewCampaignsBadge,
      lastSeenAt: identical(lastSeenAt, _campaignsStateUnset)
          ? this.lastSeenAt
          : lastSeenAt as DateTime?,
      partnerCampaigns: partnerCampaigns ?? this.partnerCampaigns,
      quota: identical(quota, _campaignsStateUnset)
          ? this.quota
          : quota as CampaignQuota?,
      hasLoadedPartner: hasLoadedPartner ?? this.hasLoadedPartner,
      isLoadingPartner: isLoadingPartner ?? this.isLoadingPartner,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      actionSuccess: identical(actionSuccess, _campaignsStateUnset)
          ? this.actionSuccess
          : actionSuccess as CampaignsActionSuccess?,
      failure: identical(failure, _campaignsStateUnset)
          ? this.failure
          : failure as Failure?,
    );
  }

  @override
  List<Object?> get props => [
        activeCampaigns,
        activeLastDoc,
        activeHasMore,
        hasLoadedActive,
        isLoadingActive,
        isLoadingMoreActive,
        hasNewCampaignsBadge,
        lastSeenAt,
        partnerCampaigns,
        quota,
        hasLoadedPartner,
        isLoadingPartner,
        isSubmitting,
        actionSuccess,
        failure,
      ];
}

const Object _campaignsStateUnset = Object();
