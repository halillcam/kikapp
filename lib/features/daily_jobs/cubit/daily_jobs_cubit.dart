import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/strings.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/errors/failures.dart';
import '../../jobs/data/models/job_status.dart';
import '../data/models/daily_job.dart';
import '../data/repositories/daily_jobs_repository.dart';
import 'daily_jobs_state.dart';

/// KİK App günlük işler (`daily_jobs`) iş mantığı Cubit'i.
///
/// Açık günlük işler listesi (opsiyonel meslek filtresi + sayfalama), iş veren
/// günlük iş yönetimi, gereksinim işaretleme kontrolü (tümü işaretlenmeden
/// başvuru aktif olmaz) ve CRUD işlemlerini yürütür.
class DailyJobsCubit extends Cubit<DailyJobsState> {
  DailyJobsCubit({required DailyJobsRepository dailyJobsRepository})
      : _repository = dailyJobsRepository,
        super(const DailyJobsState());

  final DailyJobsRepository _repository;

  /// Açık günlük işler listesini yükler; [interestKeys] boşsa tüm açık işler gelir.
  Future<void> loadFeed({
    List<String>? interestKeys,
    bool refresh = false,
  }) async {
    final normalizedKeys = interestKeys
        ?.map((key) => key.trim())
        .where((key) => key.isNotEmpty)
        .toList(growable: false);

    final sameFilter = _areKeyListsEqual(state.feedInterestKeys, normalizedKeys);
    if (!refresh && state.hasLoadedFeed && sameFilter) {
      return;
    }
    if (state.isLoadingFeed) return;

    emit(
      state.copyWith(
        isLoadingFeed: true,
        feedInterestKeys: normalizedKeys == null
            ? null
            : List<String>.unmodifiable(normalizedKeys),
        failure: null,
      ),
    );

    try {
      final page = await _repository.fetchFeed(interestKeys: normalizedKeys);
      emit(
        state.copyWith(
          feedJobs: List.unmodifiable(page.items),
          feedLastDoc: page.lastDoc,
          feedHasMore: page.hasMore,
          hasLoadedFeed: true,
          isLoadingFeed: false,
          isLoadingMoreFeed: false,
          failure: null,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          isLoadingFeed: false,
          failure: ErrorMapper.map(error),
        ),
      );
    }
  }

  /// Günlük işler feed listesini yeniler (pull-to-refresh).
  Future<void> refreshFeed({List<String>? interestKeys}) {
    return loadFeed(
      interestKeys: interestKeys ?? state.feedInterestKeys,
      refresh: true,
    );
  }

  /// Günlük işler feed listesinin bir sonraki sayfasını yükler.
  Future<void> loadMoreFeed() async {
    if (state.isLoadingFeed ||
        state.isLoadingMoreFeed ||
        !state.feedHasMore) {
      return;
    }

    emit(state.copyWith(isLoadingMoreFeed: true, failure: null));
    try {
      final page = await _repository.fetchFeed(
        interestKeys: state.feedInterestKeys,
        lastDoc: state.feedLastDoc,
      );
      emit(
        state.copyWith(
          feedJobs: _mergeUniqueById(state.feedJobs, page.items),
          feedLastDoc: page.lastDoc,
          feedHasMore: page.hasMore,
          isLoadingMoreFeed: false,
          failure: null,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          isLoadingMoreFeed: false,
          failure: ErrorMapper.map(error),
        ),
      );
    }
  }

  /// İş verenin kendi günlük iş ilanlarını yükler.
  Future<void> loadEmployerDailyJobs({
    required String ownerUid,
    bool refresh = false,
  }) async {
    if (!refresh && state.hasLoadedEmployer) return;
    if (state.isLoadingEmployer) return;

    emit(state.copyWith(isLoadingEmployer: true, failure: null));
    try {
      final page = await _repository.fetchEmployerDailyJobs(ownerUid: ownerUid);
      emit(
        state.copyWith(
          employerJobs: List.unmodifiable(page.items),
          employerLastDoc: page.lastDoc,
          employerHasMore: page.hasMore,
          hasLoadedEmployer: true,
          isLoadingEmployer: false,
          isLoadingMoreEmployer: false,
          failure: null,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          isLoadingEmployer: false,
          failure: ErrorMapper.map(error),
        ),
      );
    }
  }

  /// İş verenin günlük iş ilanlarının sonraki sayfasını yükler.
  Future<void> loadMoreEmployerDailyJobs({required String ownerUid}) async {
    if (state.isLoadingEmployer ||
        state.isLoadingMoreEmployer ||
        !state.employerHasMore) {
      return;
    }

    emit(state.copyWith(isLoadingMoreEmployer: true, failure: null));
    try {
      final page = await _repository.fetchEmployerDailyJobs(
        ownerUid: ownerUid,
        lastDoc: state.employerLastDoc,
      );
      emit(
        state.copyWith(
          employerJobs: _mergeUniqueById(state.employerJobs, page.items),
          employerLastDoc: page.lastDoc,
          employerHasMore: page.hasMore,
          isLoadingMoreEmployer: false,
          failure: null,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          isLoadingMoreEmployer: false,
          failure: ErrorMapper.map(error),
        ),
      );
    }
  }

  /// Günlük iş detayını yükler ve gereksinim tiklerini sıfırlar.
  Future<DailyJob?> loadDailyJobDetail(String jobId) async {
    emit(
      state.copyWith(
        isLoadingDetail: true,
        checkedRequirementIndices: const {},
        failure: null,
      ),
    );
    try {
      final job = await _repository.getDailyJobById(jobId);
      if (job == null) {
        emit(
          state.copyWith(
            isLoadingDetail: false,
            selectedJob: null,
            failure: const NotFoundFailure(AppStrings.errorNotFound),
          ),
        );
        return null;
      }
      emit(
        state.copyWith(
          isLoadingDetail: false,
          selectedJob: job,
          checkedRequirementIndices: const {},
          failure: null,
        ),
      );
      return job;
    } catch (error) {
      emit(
        state.copyWith(
          isLoadingDetail: false,
          failure: ErrorMapper.map(error),
        ),
      );
      return null;
    }
  }

  /// Seçili günlük işi belirler ve gereksinim işaretlerini sıfırlar.
  void selectDailyJob(DailyJob? job) {
    emit(
      state.copyWith(
        selectedJob: job,
        checkedRequirementIndices: const {},
        failure: null,
      ),
    );
  }

  /// Seçili günlük işteki belirtilen gereksinim maddesini işaretler/kaldırır.
  void toggleRequirement(int index) {
    final job = state.selectedJob;
    if (job == null || index < 0 || index >= job.requirements.length) return;

    final nextChecked = Set<int>.from(state.checkedRequirementIndices);
    if (!nextChecked.add(index)) {
      nextChecked.remove(index);
    }
    emit(
      state.copyWith(
        checkedRequirementIndices: Set<int>.unmodifiable(nextChecked),
        failure: null,
      ),
    );
  }

  /// Tüm gereksinimleri topluca işaretler veya sıfırlar.
  void setAllRequirementsChecked(bool checked) {
    final job = state.selectedJob;
    if (job == null) return;

    final nextChecked = checked
        ? Set<int>.unmodifiable(
            Iterable<int>.generate(job.requirements.length),
          )
        : const <int>{};
    emit(state.copyWith(checkedRequirementIndices: nextChecked, failure: null));
  }

  /// İş veren için yeni günlük iş ilanı oluşturur (`dailyBudget` zorunlu).
  Future<DailyJob?> createDailyJob({
    required String ownerUid,
    required String title,
    required String profession,
    required String subProfession,
    required double? dailyBudget,
    String location = '',
    String timeRange = '',
    List<String> requirements = const [],
  }) async {
    final validationError = DailyJob.validateCreate(
      ownerUid: ownerUid,
      title: title,
      profession: profession,
      subProfession: subProfession,
      dailyBudget: dailyBudget,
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
      final created = await _repository.createDailyJob(
        ownerUid: ownerUid,
        title: title,
        profession: profession,
        subProfession: subProfession,
        dailyBudget: dailyBudget!,
        location: location,
        timeRange: timeRange,
        requirements: requirements,
      );

      emit(
        state.copyWith(
          employerJobs: List.unmodifiable([created, ...state.employerJobs]),
          selectedJob: created,
          checkedRequirementIndices: const {},
          isSubmitting: false,
          actionSuccess: DailyJobsActionSuccess.created,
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

  /// Mevcut günlük iş ilanını günceller; kategori ve `tags` değişimi engellenir.
  Future<DailyJob?> updateDailyJob({
    required DailyJob currentJob,
    required String title,
    required double? dailyBudget,
    required String location,
    required String timeRange,
    required List<String> requirements,
    String? profession,
    String? subProfession,
    List<String>? tags,
  }) async {
    if ((profession != null && profession.trim() != currentJob.profession) ||
        (subProfession != null &&
            subProfession.trim() != currentJob.subProfession) ||
        (tags != null && !DailyJob.areTagsEqual(tags, currentJob.tags))) {
      emit(
        state.copyWith(
          actionSuccess: null,
          failure: const ValidationFailure(AppStrings.editJobCategoryLockedNote),
        ),
      );
      return null;
    }

    final validationError = DailyJob.validateUpdate(
      title: title,
      dailyBudget: dailyBudget,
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
      final updated = await _repository.updateDailyJob(
        currentJob: currentJob,
        title: title,
        dailyBudget: dailyBudget!,
        location: location,
        timeRange: timeRange,
        requirements: requirements,
        profession: profession,
        subProfession: subProfession,
        tags: tags,
      );

      emit(
        state.copyWith(
          feedJobs: List.unmodifiable(
            state.feedJobs
                .map((job) => job.id == updated.id ? updated : job)
                .toList(growable: false),
          ),
          employerJobs: List.unmodifiable(
            state.employerJobs
                .map((job) => job.id == updated.id ? updated : job)
                .toList(growable: false),
          ),
          selectedJob: state.selectedJob?.id == updated.id
              ? updated
              : state.selectedJob,
          isSubmitting: false,
          actionSuccess: DailyJobsActionSuccess.updated,
          failure: null,
        ),
      );
      return updated;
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

  /// Günlük iş ilanını kapatır veya yeniden yayınlar.
  Future<bool> setDailyJobStatus(String jobId, JobStatus status) async {
    emit(
      state.copyWith(
        isSubmitting: true,
        actionSuccess: null,
        failure: null,
      ),
    );

    try {
      await _repository.setDailyJobStatus(jobId, status);
      final now = DateTime.now();

      final updatedFeed = status == JobStatus.closed
          ? state.feedJobs
              .where((job) => job.id != jobId)
              .toList(growable: false)
          : state.feedJobs
              .map(
                (job) => job.id == jobId
                    ? job.copyWithEditable(status: status, updatedAt: now)
                    : job,
              )
              .toList(growable: false);

      final updatedEmployer = state.employerJobs
          .map(
            (job) => job.id == jobId
                ? job.copyWithEditable(status: status, updatedAt: now)
                : job,
          )
          .toList(growable: false);

      final updatedSelected = state.selectedJob?.id == jobId
          ? state.selectedJob!.copyWithEditable(status: status, updatedAt: now)
          : state.selectedJob;

      emit(
        state.copyWith(
          feedJobs: List.unmodifiable(updatedFeed),
          employerJobs: List.unmodifiable(updatedEmployer),
          selectedJob: updatedSelected,
          isSubmitting: false,
          actionSuccess: DailyJobsActionSuccess.statusChanged,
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

  /// Oturum değiştiğinde günlük iş önbelleğini sıfırlar.
  void reset() => emit(const DailyJobsState());

  bool _areKeyListsEqual(List<String>? a, List<String>? b) {
    if (identical(a, b)) return true;
    if (a == null || b == null) return a == b;
    return DailyJob.areTagsEqual(a, b);
  }

  List<DailyJob> _mergeUniqueById(
    List<DailyJob> existing,
    List<DailyJob> incoming,
  ) {
    final seenIds = existing.map((job) => job.id).toSet();
    final merged = List<DailyJob>.from(existing);
    for (final job in incoming) {
      if (seenIds.add(job.id)) {
        merged.add(job);
      }
    }
    return List.unmodifiable(merged);
  }
}
