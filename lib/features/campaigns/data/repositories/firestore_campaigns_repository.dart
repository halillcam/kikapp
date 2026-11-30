import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/strings.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/date_formatter.dart';
import '../models/campaign.dart';
import '../models/campaign_quota.dart';
import 'campaigns_repository.dart';

/// [CampaignsRepository] arayüzünün Cloud Firestore implementasyonu.
///
/// Spark kota kurallarına uygun olarak `get()` + `limit(15)` sayfalama ve
/// `limit(1)` rozet kontrolü uygular. Kampanya oluşturmada sunucu zamanı
/// (`FieldValue.serverTimestamp()`) ve `campaignQuota/{uid}_{yyyyMM}` +1
/// artışı aynı atomik `WriteBatch` içinde yazılır; silme işlemi kotayı azaltmaz.
class FirestoreCampaignsRepository implements CampaignsRepository {
  FirestoreCampaignsRepository({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _campaignsRef =>
      _firestore.collection('campaigns');

  CollectionReference<Map<String, dynamic>> get _quotaRef =>
      _firestore.collection('campaignQuota');

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _firestore.collection('users');

  @override
  Future<CampaignsPage> fetchActiveCampaigns({
    Object? lastDoc,
    int limit = CampaignsRepository.defaultPageSize,
  }) async {
    final effectiveLimit =
        limit <= 0 ? CampaignsRepository.defaultPageSize : limit;
    final now = DateTime.now();

    Query<Map<String, dynamic>> query = _campaignsRef
        .where('endDate', isGreaterThan: now)
        .orderBy('endDate');

    if (lastDoc is DocumentSnapshot<Map<String, dynamic>>) {
      query = query.startAfterDocument(lastDoc);
    }

    final snapshot = await query.limit(effectiveLimit).get();
    final docs = snapshot.docs;
    final items = docs
        .map((doc) => Campaign.fromMap(doc.data(), id: doc.id))
        .toList(growable: false);

    return (
      items: items,
      lastDoc: docs.isNotEmpty ? docs.last : lastDoc,
      hasMore: docs.length == effectiveLimit,
    );
  }

  @override
  Future<bool> hasNewCampaigns(DateTime? campaignsSeenAt) async {
    final QuerySnapshot<Map<String, dynamic>> snapshot;
    if (campaignsSeenAt == null) {
      snapshot = await _campaignsRef
          .where('endDate', isGreaterThan: DateTime.now())
          .limit(1)
          .get();
    } else {
      snapshot = await _campaignsRef
          .where('createdAt', isGreaterThan: campaignsSeenAt)
          .limit(1)
          .get();
    }
    return snapshot.docs.isNotEmpty;
  }

  @override
  Future<DateTime> markCampaignsSeen(String uid) async {
    final trimmedUid = uid.trim();
    if (trimmedUid.isEmpty) {
      throw const AuthFailure(AppStrings.errorUnauthenticated);
    }

    final now = DateTime.now();
    await _usersRef.doc(trimmedUid).update({
      'campaignsSeenAt': FieldValue.serverTimestamp(),
      'updatedAt': now,
    });
    return now;
  }

  @override
  Future<List<Campaign>> fetchPartnerCampaigns(String ownerUid) async {
    final trimmedOwner = ownerUid.trim();
    if (trimmedOwner.isEmpty) return const <Campaign>[];

    final snapshot = await _campaignsRef
        .where('ownerUid', isEqualTo: trimmedOwner)
        .where('endDate', isGreaterThan: DateTime.now())
        .orderBy('endDate')
        .limit(CampaignsRepository.defaultPageSize)
        .get();

    return snapshot.docs
        .map((doc) => Campaign.fromMap(doc.data(), id: doc.id))
        .toList(growable: false);
  }

  @override
  Future<CampaignQuota> getPartnerMonthlyQuota(String ownerUid) async {
    final trimmedOwner = ownerUid.trim();
    final monthKey = AppDateFormatter.formatUtcMonthKey(DateTime.now());
    if (trimmedOwner.isEmpty) {
      return CampaignQuota.empty(monthKey);
    }

    final doc = await _quotaRef.doc('${trimmedOwner}_$monthKey').get();
    if (!doc.exists || doc.data() == null) {
      return CampaignQuota.empty(monthKey);
    }
    return CampaignQuota.fromMap(doc.data()!, monthKey: monthKey);
  }

  @override
  Future<Campaign> createCampaign({
    required String ownerUid,
    required String companyName,
    required String product,
    required int discountPercent,
    required DateTime endDate,
  }) async {
    final now = DateTime.now();
    final validationError = Campaign.validateCreate(
      ownerUid: ownerUid,
      companyName: companyName,
      product: product,
      discountPercent: discountPercent,
      endDate: endDate,
      now: now,
    );
    if (validationError != null) {
      throw ValidationFailure(validationError);
    }

    final trimmedOwner = ownerUid.trim();
    final trimmedCompany = companyName.trim();
    final trimmedProduct = product.trim();
    final monthKey = AppDateFormatter.formatUtcMonthKey(now);
    final quotaDocRef = _quotaRef.doc('${trimmedOwner}_$monthKey');
    final quotaSnapshot = await quotaDocRef.get();

    final currentCount = quotaSnapshot.exists && quotaSnapshot.data() != null
        ? (quotaSnapshot.data()!['count'] as num?)?.toInt() ?? 0
        : 0;

    if (currentCount >= CampaignQuota.maxMonthlyQuota) {
      throw const QuotaFailure(AppStrings.campaignQuotaExhausted);
    }

    final campaignRef = _campaignsRef.doc();
    final batch = _firestore.batch();

    batch.set(campaignRef, {
      'ownerUid': trimmedOwner,
      'companyName': trimmedCompany,
      'product': trimmedProduct,
      'discountPercent': discountPercent,
      'endDate': endDate,
      'createdAt': FieldValue.serverTimestamp(),
    });

    if (!quotaSnapshot.exists) {
      batch.set(quotaDocRef, {'count': 1});
    } else {
      batch.update(quotaDocRef, {'count': currentCount + 1});
    }

    await batch.commit();

    return Campaign(
      id: campaignRef.id,
      ownerUid: trimmedOwner,
      companyName: trimmedCompany,
      product: trimmedProduct,
      discountPercent: discountPercent,
      endDate: endDate,
      createdAt: now,
    );
  }

  @override
  Future<void> deleteCampaign(String campaignId) async {
    final trimmedId = campaignId.trim();
    if (trimmedId.isEmpty) {
      throw const ValidationFailure(AppStrings.errorNotFound);
    }

    // Silme işlemi yalnızca kampanya dokümanını kaldırır; kotayı azaltmaz.
    await _campaignsRef.doc(trimmedId).delete();
  }
}
