import 'package:flutter_test/flutter_test.dart';
import 'package:kikapp/core/errors/failures.dart';
import 'package:kikapp/core/utils/date_formatter.dart';
import 'package:kikapp/features/campaigns/cubit/campaigns_cubit.dart';
import 'package:kikapp/features/campaigns/cubit/campaigns_state.dart';
import 'package:kikapp/features/campaigns/data/models/campaign.dart';
import 'package:kikapp/features/campaigns/data/models/campaign_quota.dart';
import 'package:kikapp/features/campaigns/data/repositories/campaigns_repository.dart';

class _FakeCampaignsRepository implements CampaignsRepository {
  final List<Campaign> campaigns = [];
  final Map<String, int> quotaCounts = {};
  int _nextId = 1;
  DateTime? lastSeenUpdatedAt;

  String _currentMonthKey() =>
      AppDateFormatter.formatUtcMonthKey(DateTime.now());

  @override
  Future<CampaignsPage> fetchActiveCampaigns({
    Object? lastDoc,
    int limit = CampaignsRepository.defaultPageSize,
  }) async {
    final now = DateTime.now();
    final active = campaigns
        .where((c) => c.endDate.isAfter(now))
        .toList(growable: false)
      ..sort((a, b) => a.endDate.compareTo(b.endDate));

    final start = lastDoc is int ? lastDoc : 0;
    final pageItems = active.skip(start).take(limit).toList(growable: false);
    final nextCursor = start + pageItems.length;
    return (
      items: pageItems,
      lastDoc: nextCursor,
      hasMore: pageItems.length == limit && nextCursor < active.length,
    );
  }

  @override
  Future<bool> hasNewCampaigns(DateTime? campaignsSeenAt) async {
    final now = DateTime.now();
    if (campaignsSeenAt == null) {
      return campaigns.any((c) => c.endDate.isAfter(now));
    }
    return campaigns.any(
      (c) => c.createdAt != null && c.createdAt!.isAfter(campaignsSeenAt),
    );
  }

  @override
  Future<DateTime> markCampaignsSeen(String uid) async {
    final now = DateTime.now();
    lastSeenUpdatedAt = now;
    return now;
  }

  @override
  Future<List<Campaign>> fetchPartnerCampaigns(String ownerUid) async {
    final now = DateTime.now();
    final list = campaigns
        .where((c) => c.ownerUid == ownerUid && c.endDate.isAfter(now))
        .toList(growable: false)
      ..sort((a, b) => a.endDate.compareTo(b.endDate));
    return list;
  }

  @override
  Future<CampaignQuota> getPartnerMonthlyQuota(String ownerUid) async {
    final monthKey = _currentMonthKey();
    final count = quotaCounts['${ownerUid}_$monthKey'] ?? 0;
    return CampaignQuota.fromCount(monthKey: monthKey, count: count);
  }

  @override
  Future<Campaign> createCampaign({
    required String ownerUid,
    required String companyName,
    required String product,
    required int discountPercent,
    required DateTime endDate,
  }) async {
    final monthKey = _currentMonthKey();
    final key = '${ownerUid}_$monthKey';
    final current = quotaCounts[key] ?? 0;
    if (current >= CampaignQuota.maxMonthlyQuota) {
      throw const QuotaFailure('Kota dolu');
    }

    final created = Campaign(
      id: 'camp_${_nextId++}',
      ownerUid: ownerUid,
      companyName: companyName.trim(),
      product: product.trim(),
      discountPercent: discountPercent,
      endDate: endDate,
      createdAt: DateTime.now(),
    );
    campaigns.add(created);
    quotaCounts[key] = current + 1;
    return created;
  }

  @override
  Future<void> deleteCampaign(String campaignId) async {
    campaigns.removeWhere((c) => c.id == campaignId);
  }
}

void main() {
  group('Campaign & CampaignQuota models', () {
    test('validates discount, 30-day endDate, and quota bounds', () {
      final now = DateTime.utc(2026, 11, 30, 12);
      expect(
        Campaign.validateCreate(
          ownerUid: 'p1',
          companyName: 'Tatlı Park',
          product: 'Tüm tatlılarda',
          discountPercent: 0,
          endDate: now.add(const Duration(days: 5)),
          now: now,
        ),
        isNotNull,
      );
      expect(
        Campaign.validateCreate(
          ownerUid: 'p1',
          companyName: 'Tatlı Park',
          product: 'Tüm tatlılarda',
          discountPercent: 101,
          endDate: now.add(const Duration(days: 5)),
          now: now,
        ),
        isNotNull,
      );
      expect(
        Campaign.validateCreate(
          ownerUid: 'p1',
          companyName: 'Tatlı Park',
          product: 'Tüm tatlılarda',
          discountPercent: 10,
          endDate: now.add(const Duration(days: 31)),
          now: now,
        ),
        isNotNull,
      );
      expect(
        Campaign.validateCreate(
          ownerUid: 'p1',
          companyName: 'Tatlı Park',
          product: 'Tüm tatlılarda',
          discountPercent: 10,
          endDate: now.add(const Duration(days: 30)),
          now: now,
        ),
        isNull,
      );

      final quota = CampaignQuota.fromCount(monthKey: '202611', count: 2);
      expect(quota.remaining, 1);
      expect(quota.canCreate, isTrue);
      final fullQuota = quota.increment();
      expect(fullQuota.count, 3);
      expect(fullQuota.remaining, 0);
      expect(fullQuota.isExhausted, isTrue);
    });
  });

  group('CampaignsCubit', () {
    late _FakeCampaignsRepository repo;
    late CampaignsCubit cubit;

    setUp(() {
      repo = _FakeCampaignsRepository();
      cubit = CampaignsCubit(campaignsRepository: repo);
    });

    tearDown(() => cubit.close());

    test('filters expired campaigns, paginates active list and manages seen badge',
        () async {
      final now = DateTime.now();
      for (var i = 1; i <= 17; i++) {
        repo.campaigns.add(
          Campaign(
            id: 'c$i',
            ownerUid: 'p1',
            companyName: 'Firma $i',
            product: 'Ürünlerde',
            discountPercent: 15,
            endDate: now.add(Duration(days: i)),
            createdAt: now.subtract(const Duration(minutes: 5)),
          ),
        );
      }
      // Süresi dolmuş kampanya görünmemeli.
      repo.campaigns.add(
        Campaign(
          id: 'expired',
          ownerUid: 'p1',
          companyName: 'Eski Firma',
          product: 'Eski',
          discountPercent: 50,
          endDate: now.subtract(const Duration(days: 1)),
          createdAt: now.subtract(const Duration(days: 10)),
        ),
      );

      final hasNew = await cubit.checkHasNewCampaigns(
        now.subtract(const Duration(hours: 1)),
      );
      expect(hasNew, isTrue);
      expect(cubit.state.hasNewCampaignsBadge, isTrue);

      await cubit.markCampaignsSeen('u1');
      expect(cubit.state.hasNewCampaignsBadge, isFalse);
      expect(repo.lastSeenUpdatedAt, isNotNull);

      await cubit.loadActiveCampaigns();
      expect(cubit.state.activeCampaigns, hasLength(15));
      expect(cubit.state.activeHasMore, isTrue);
      expect(
        cubit.state.activeCampaigns.any((c) => c.id == 'expired'),
        isFalse,
      );

      await cubit.loadMoreActiveCampaigns();
      expect(cubit.state.activeCampaigns, hasLength(17));
      expect(cubit.state.activeHasMore, isFalse);
    });

    test('enforces monthly 3-campaign quota and does not restore quota on delete',
        () async {
      await cubit.loadPartnerDashboard('partner1');
      expect(cubit.state.quota?.remaining, 3);

      final now = DateTime.now();
      for (var i = 1; i <= 3; i++) {
        final created = await cubit.createCampaign(
          ownerUid: 'partner1',
          companyName: 'Tatlı Park',
          product: 'Tüm tatlılarda $i',
          discountPercent: 10 * i,
          endDate: now.add(Duration(days: 10 + (4 - i))),
        );
        expect(created, isNotNull);
      }

      expect(cubit.state.partnerCampaigns, hasLength(3));
      expect(cubit.state.quota?.count, 3);
      expect(cubit.state.quota?.remaining, 0);
      expect(cubit.state.canCreateCampaign, isFalse);
      // Bitiş tarihine göre artan sıralama kontrolü.
      expect(
        cubit.state.partnerCampaigns.first.endDate
            .isBefore(cubit.state.partnerCampaigns.last.endDate),
        isTrue,
      );

      // 4. kampanya kota engeline takılır.
      final fourth = await cubit.createCampaign(
        ownerUid: 'partner1',
        companyName: 'Tatlı Park',
        product: 'İçeceklerde',
        discountPercent: 20,
        endDate: now.add(const Duration(days: 5)),
      );
      expect(fourth, isNull);
      expect(cubit.state.failure, isA<QuotaFailure>());

      // Kampanya silindiğinde liste azalır ama kota iade edilmez.
      final deletedId = cubit.state.partnerCampaigns.first.id;
      final deleted = await cubit.deleteCampaign(deletedId);
      expect(deleted, isTrue);
      expect(cubit.state.actionSuccess, CampaignsActionSuccess.deleted);
      expect(cubit.state.partnerCampaigns, hasLength(2));
      expect(cubit.state.quota?.count, 3);
      expect(cubit.state.quota?.remaining, 0);
    });
  });
}
