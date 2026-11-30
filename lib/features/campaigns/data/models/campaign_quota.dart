import 'package:equatable/equatable.dart';

/// Kampanyacı (`campaignPartner`) aylık kampanya hakkı modeli
/// (`campaignQuota/{uid}_{yyyyMM}`).
///
/// Takvim ayı başına en fazla 3 kampanya oluşturulabilir; silinen kampanyalar
/// aylık kullanım sayacını azaltmaz.
class CampaignQuota extends Equatable {
  const CampaignQuota({
    required this.monthKey,
    required this.count,
    required this.remaining,
  });

  static const int maxMonthlyQuota = 3;

  final String monthKey;
  final int count;
  final int remaining;

  bool get isExhausted => remaining <= 0 || count >= maxMonthlyQuota;
  bool get canCreate => !isExhausted;

  factory CampaignQuota.empty(String monthKey) {
    return CampaignQuota(
      monthKey: monthKey,
      count: 0,
      remaining: maxMonthlyQuota,
    );
  }

  factory CampaignQuota.fromCount({
    required String monthKey,
    required int count,
  }) {
    final safeCount = count.clamp(0, maxMonthlyQuota);
    final safeRemaining = (maxMonthlyQuota - safeCount).clamp(0, maxMonthlyQuota);
    return CampaignQuota(
      monthKey: monthKey,
      count: safeCount,
      remaining: safeRemaining,
    );
  }

  factory CampaignQuota.fromMap(
    Map<String, dynamic> map, {
    required String monthKey,
  }) {
    final rawCount = map['count'];
    final count = rawCount is num ? rawCount.toInt() : 0;
    return CampaignQuota.fromCount(monthKey: monthKey, count: count);
  }

  /// Yeni kampanya oluşturulduktan sonra kotayı +1 artırılmış kopyaya çevirir.
  CampaignQuota increment() {
    return CampaignQuota.fromCount(monthKey: monthKey, count: count + 1);
  }

  Map<String, dynamic> toMap() {
    return {
      'monthKey': monthKey,
      'count': count,
      'remaining': remaining,
    };
  }

  @override
  List<Object?> get props => [monthKey, count, remaining];
}
