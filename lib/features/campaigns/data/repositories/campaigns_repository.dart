import '../models/campaign.dart';
import '../models/campaign_quota.dart';

/// Sayfalamalı aktif kampanya sorgu sonucu.
typedef CampaignsPage = ({
  List<Campaign> items,
  Object? lastDoc,
  bool hasMore,
});

/// Kampanyalar (`campaigns`) ve aylık kota (`campaignQuota`) soyut repository arayüzü.
///
/// `CampaignsCubit` yalnızca bu arayüze bağımlıdır.
abstract interface class CampaignsRepository {
  static const int defaultPageSize = 15;

  /// Süresi dolmamış kampanyaları bitiş tarihine göre artan sırada sayfalı getirir.
  Future<CampaignsPage> fetchActiveCampaigns({
    Object? lastDoc,
    int limit = defaultPageSize,
  });

  /// Kullanıcının son görülme zamanından (`campaignsSeenAt`) sonra eklenmiş
  /// kampanya olup olmadığını `limit(1)` ile kontrol eder (en fazla 1 okuma).
  Future<bool> hasNewCampaigns(DateTime? campaignsSeenAt);

  /// Kullanıcının `users/{uid}.campaignsSeenAt` zaman damgasını günceller.
  Future<DateTime> markCampaignsSeen(String uid);

  /// Kampanyacıya ait süresi dolmamış kampanyaları (`endDate asc`) getirir.
  Future<List<Campaign>> fetchPartnerCampaigns(String ownerUid);

  /// Kampanyacının mevcut UTC ayındaki kota durumunu (`campaignQuota/{uid}_{yyyyMM}`) okur.
  Future<CampaignQuota> getPartnerMonthlyQuota(String ownerUid);

  /// Yeni kampanya oluşturur ve aynı `WriteBatch` içinde aylık kotayı +1 artırır.
  Future<Campaign> createCampaign({
    required String ownerUid,
    required String companyName,
    required String product,
    required int discountPercent,
    required DateTime endDate,
  });

  /// Kampanyayı siler; aylık kotayı azaltmaz.
  Future<void> deleteCampaign(String campaignId);
}
