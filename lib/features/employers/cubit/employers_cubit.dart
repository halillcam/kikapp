import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/error_mapper.dart';
import '../../auth/data/models/app_user.dart';
import '../data/repositories/employers_repository.dart';
import 'employers_state.dart';

/// İş verenin kayıtlı iş arayanlar ekranı (21 & 29) iş mantığı Cubit'i.
///
/// Abone olmayan iş verenler için Firestore sorgusu başlatmadan
/// [EmployersSubscriptionLocked] state'i yayar; abone iş verenler için
/// sayfalamalı açık rızalı iş arayan listesi ve CV detay yüklemesi yapar.
class EmployersCubit extends Cubit<EmployersState> {
  EmployersCubit({required EmployersRepository employersRepository})
      : _repository = employersRepository,
        super(const EmployersInitial());

  final EmployersRepository _repository;

  /// Açık rıza vermiş iş arayanların ilk sayfasını yükler.
  ///
  /// [currentUser.hasActiveSubscription] `false` ise repository çağrılmaz.
  Future<void> loadJobSeekers({
    required AppUser currentUser,
    String? professionFilter,
    bool refresh = false,
  }) async {
    if (!currentUser.hasActiveSubscription) {
      emit(const EmployersSubscriptionLocked());
      return;
    }

    final normalizedFilter = _normalizeFilter(professionFilter);
    final current = state;
    if (!refresh &&
        current is EmployersLoaded &&
        current.professionFilter == normalizedFilter) {
      return;
    }

    emit(const EmployersLoading());
    try {
      final page = await _repository.fetchConsentedJobSeekers(
        professionFilter: normalizedFilter,
      );
      emit(
        EmployersLoaded(
          jobSeekers: List.unmodifiable(page.items),
          lastDoc: page.lastDoc,
          hasMore: page.hasMore,
          professionFilter: normalizedFilter,
        ),
      );
    } catch (error) {
      emit(EmployersError(ErrorMapper.map(error)));
    }
  }

  /// Kayıtlı iş arayanlar listesinin bir sonraki sayfasını yükler (`limit(15)`).
  Future<void> loadMoreJobSeekers({required AppUser currentUser}) async {
    if (!currentUser.hasActiveSubscription) {
      emit(const EmployersSubscriptionLocked());
      return;
    }

    final current = state;
    if (current is! EmployersLoaded ||
        current.isLoadingMore ||
        !current.hasMore) {
      return;
    }

    emit(current.copyWith(isLoadingMore: true, failure: null));
    try {
      final page = await _repository.fetchConsentedJobSeekers(
        lastDoc: current.lastDoc,
        professionFilter: current.professionFilter,
      );
      emit(
        current.copyWith(
          jobSeekers: _mergeUniqueByUid(current.jobSeekers, page.items),
          lastDoc: page.lastDoc,
          hasMore: page.hasMore,
          isLoadingMore: false,
          failure: null,
        ),
      );
    } catch (error) {
      emit(
        current.copyWith(
          isLoadingMore: false,
          failure: ErrorMapper.map(error),
        ),
      );
    }
  }

  /// Seçilen iş arayanın CV detayını (`cvs/{uid}`) tek okumayla yükler.
  Future<void> loadJobSeekerCv({
    required AppUser currentUser,
    required String uid,
    AppUser? seeker,
  }) async {
    if (!currentUser.hasActiveSubscription) {
      emit(const EmployersSubscriptionLocked());
      return;
    }

    final current = state;
    final baseLoaded =
        current is EmployersLoaded ? current : const EmployersLoaded();
    final resolvedSeeker = seeker ??
        baseLoaded.jobSeekers
            .cast<AppUser?>()
            .firstWhere((user) => user?.uid == uid, orElse: () => null);

    emit(
      baseLoaded.copyWith(
        selectedSeeker: resolvedSeeker,
        selectedCv: null,
        isLoadingCv: true,
        cvNotFound: false,
        failure: null,
      ),
    );

    try {
      final cv = await _repository.getJobSeekerCv(uid);
      final latest = state;
      final latestLoaded =
          latest is EmployersLoaded ? latest : baseLoaded;
      emit(
        latestLoaded.copyWith(
          selectedSeeker: resolvedSeeker,
          selectedCv: cv,
          isLoadingCv: false,
          cvNotFound: cv == null,
          failure: null,
        ),
      );
    } catch (error) {
      final latest = state;
      final latestLoaded =
          latest is EmployersLoaded ? latest : baseLoaded;
      emit(
        latestLoaded.copyWith(
          isLoadingCv: false,
          failure: ErrorMapper.map(error),
        ),
      );
    }
  }

  /// Seçili iş arayan detayını temizler.
  void clearSelectedSeeker() {
    final current = state;
    if (current is! EmployersLoaded) return;
    emit(
      current.copyWith(
        selectedSeeker: null,
        selectedCv: null,
        isLoadingCv: false,
        cvNotFound: false,
        failure: null,
      ),
    );
  }

  /// Oturum değiştiğinde kayıtlı iş arayanlar önbelleğini sıfırlar.
  void reset() => emit(const EmployersInitial());

  String? _normalizeFilter(String? filter) {
    final trimmed = filter?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  List<AppUser> _mergeUniqueByUid(
    List<AppUser> existing,
    List<AppUser> incoming,
  ) {
    final seenUids = existing.map((user) => user.uid).toSet();
    final merged = List<AppUser>.from(existing);
    for (final user in incoming) {
      if (seenUids.add(user.uid)) {
        merged.add(user);
      }
    }
    return List.unmodifiable(merged);
  }
}
