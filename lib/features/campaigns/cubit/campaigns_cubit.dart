import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/strings.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/errors/failures.dart';
import '../data/models/campaign.dart';
import '../data/repositories/campaigns_repository.dart';
import 'campaigns_state.dart';

/// KİK App kampanyalar (`campaigns`) ve kampanyacı aylık kota (`campaignQuota`) Cubit'i.
///
/// İş arayan ve iş veren için aktif kampanya listesi (`endDate > now`),
/// yeni kampanya nokta rozeti (`createdAt > campaignsSeenAt`), görüldü
/// işaretleme ve kampanyacı için oluşturma/silme/kota takibini yönetir.
class CampaignsCubit extends Cubit<CampaignsState> {
  CampaignsCubit({required CampaignsRepository campaignsRepository})
      : _repository = campaignsRepository,
        super(const CampaignsState());

  final CampaignsRepository _repository;

  /// İş arayan ve iş veren için aktif kampanyaların ilk sayfasını yükler.
  Future<void> loadActiveCampaigns({bool refresh = false}) async {
    if (!refresh && state.hasLoadedActive) return;
    if (state.isLoadingActive) return;

    emit(state.copyWith(isLoadingActive: true, failure: null));
    try {
      final page = await _repository.fetchActiveCampaigns();
      emit(
        state.copyWith(
          activeCampaigns: List.unmodifiable(page.items),
          activeLastDoc: page.lastDoc,
          activeHasMore: page.hasMore,
          hasLoadedActive: true,
          isLoadingActive: false,
          isLoadingMoreActive: false,
          failure: null,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          isLoadingActive: false,
          failure: ErrorMapper.map(error),
        ),
      );
    }
  }

  /// Aktif kampanyalar listesinin bir sonraki sayfasını yükler (`limit(15)`).
  Future<void> loadMoreActiveCampaigns() async {
    if (state.isLoadingActive ||
        state.isLoadingMoreActive ||
        !state.activeHasMore) {
      return;
    }

    emit(state.copyWith(isLoadingMoreActive: true, failure: null));
    try {
      final page = await _repository.fetchActiveCampaigns(
        lastDoc: state.activeLastDoc,
      );
      emit(
        state.copyWith(
          activeCampaigns:
              _mergeUniqueById(state.activeCampaigns, page.items),
          activeLastDoc: page.lastDoc,
          activeHasMore: page.hasMore,
          isLoadingMoreActive: false,
          failure: null,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          isLoadingMoreActive: false,
          failure: ErrorMapper.map(error),
        ),
      );
    }
  }

  /// Alt menü Kampanyalar sekmesi için yeni kampanya rozetini `limit(1)` ile kontrol eder.
  Future<bool> checkHasNewCampaigns(DateTime? campaignsSeenAt) async {
    try {
      final hasNew = await _repository.hasNewCampaigns(campaignsSeenAt);
      emit(
        state.copyWith(
          hasNewCampaignsBadge: hasNew,
          failure: null,
        ),
      );
      return hasNew;
    } catch (error) {
      emit(state.copyWith(failure: ErrorMapper.map(error)));
      return state.hasNewCampaignsBadge;
    }
  }

  /// Kampanyalar sekmesi açıldığında `users/{uid}.campaignsSeenAt` alanını günceller.
  Future<void> markCampaignsSeen(String uid) async {
    try {
      final seenAt = await _repository.markCampaignsSeen(uid);
      emit(
        state.copyWith(
          hasNewCampaignsBadge: false,
          lastSeenAt: seenAt,
          failure: null,
        ),
      );
    } catch (error) {
      emit(state.copyWith(failure: ErrorMapper.map(error)));
    }
  }

  /// Kampanyacının kendi aktif kampanyalarını ve aylık kota durumunu yükler.
  Future<void> loadPartnerDashboard(
    String ownerUid, {
    bool refresh = false,
  }) async {
    if (!refresh && state.hasLoadedPartner) return;
    if (state.isLoadingPartner) return;

    emit(state.copyWith(isLoadingPartner: true, failure: null));
    try {
      final campaigns = await _repository.fetchPartnerCampaigns(ownerUid);
      final quota = await _repository.getPartnerMonthlyQuota(ownerUid);
      emit(
        state.copyWith(
          partnerCampaigns: List.unmodifiable(campaigns),
          quota: quota,
          hasLoadedPartner: true,
          isLoadingPartner: false,
          failure: null,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          isLoadingPartner: false,
          failure: ErrorMapper.map(error),
        ),
      );
    }
  }

  /// Yeni kampanya yayınlar; kota doluysa veya alanlar geçersizse hata yayar.
  Future<Campaign?> createCampaign({
    required String ownerUid,
    required String companyName,
    required String product,
    required int? discountPercent,
    required DateTime? endDate,
  }) async {
    if (state.quota != null && state.quota!.isExhausted) {
      emit(
        state.copyWith(
          actionSuccess: null,
          failure: const QuotaFailure(AppStrings.campaignQuotaExhausted),
        ),
      );
      return null;
    }

    final validationError = Campaign.validateCreate(
      ownerUid: ownerUid,
      companyName: companyName,
      product: product,
      discountPercent: discountPercent,
      endDate: endDate,
    );
    if (validationError != null) {
      emit(
        state.copyWith(
          actionSuccess: null,
          failure: ValidationFailure(validationError),
        ),
      );
      return null;
    }

    emit(
      state.copyWith(
        isSubmitting: true,
        actionSuccess: null,
        failure: null,
      ),
    );

    try {
      final created = await _repository.createCampaign(
        ownerUid: ownerUid,
        companyName: companyName,
        product: product,
        discountPercent: discountPercent!,
        endDate: endDate!,
      );

      final updatedPartnerList = List<Campaign>.from(state.partnerCampaigns)
        ..add(created)
        ..sort((a, b) => a.endDate.compareTo(b.endDate));

      final nextQuota = state.quota?.increment() ??
          await _repository.getPartnerMonthlyQuota(ownerUid);

      emit(
        state.copyWith(
          partnerCampaigns: List.unmodifiable(updatedPartnerList),
          quota: nextQuota,
          isSubmitting: false,
          actionSuccess: CampaignsActionSuccess.created,
          failure: null,
        ),
      );
      return created;
    } catch (error) {
      emit(
        state.copyWith(
          isSubmitting: false,
          actionSuccess: null,
          failure: ErrorMapper.map(error),
        ),
      );
      return null;
    }
  }

  /// Kampanyayı siler; aylık hak iade edilmediği için `quota` değiştirilmez.
  Future<bool> deleteCampaign(String campaignId) async {
    emit(
      state.copyWith(
        isSubmitting: true,
        actionSuccess: null,
        failure: null,
      ),
    );

    try {
      await _repository.deleteCampaign(campaignId);
      emit(
        state.copyWith(
          partnerCampaigns: List.unmodifiable(
            state.partnerCampaigns
                .where((item) => item.id != campaignId)
                .toList(growable: false),
          ),
          activeCampaigns: List.unmodifiable(
            state.activeCampaigns
                .where((item) => item.id != campaignId)
                .toList(growable: false),
          ),
          isSubmitting: false,
          actionSuccess: CampaignsActionSuccess.deleted,
          failure: null,
        ),
      );
      return true;
    } catch (error) {
      emit(
        state.copyWith(
          isSubmitting: false,
          actionSuccess: null,
          failure: ErrorMapper.map(error),
        ),
      );
      return false;
    }
  }

  /// Tek seferlik başarı ve hata bayraklarını sıfırlar.
  void clearTransientStatus() {
    emit(state.copyWith(actionSuccess: null, failure: null));
  }

  /// Oturum değiştiğinde kampanya ve kota önbelleğini sıfırlar.
  void reset() => emit(const CampaignsState());

  List<Campaign> _mergeUniqueById(
    List<Campaign> existing,
    List<Campaign> incoming,
  ) {
    final seenIds = existing.map((item) => item.id).toSet();
    final merged = List<Campaign>.from(existing);
    for (final item in incoming) {
      if (seenIds.add(item.id)) {
        merged.add(item);
      }
    }
    return List.unmodifiable(merged);
  }
}
