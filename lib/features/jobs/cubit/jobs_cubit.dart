import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/strings.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/errors/failures.dart';
import '../../../core/services/jobs_local_cache.dart';
import '../data/models/job_posting.dart';
import '../data/models/job_status.dart';
import '../data/models/job_type.dart';
import '../data/repositories/jobs_repository.dart';
import 'jobs_state.dart';

/// KİK App normal iş ilanları (`jobs`) iş mantığı Cubit'i.
///
/// İş arayan akışında `interestKeys` bazlı sayfalamalı feed, lokal cache +
/// `updatedAt > lastSyncedAt` delta kontrolü; iş veren tarafında Part time /
/// Full time sekmeli ilan listesi, ilan detay yükleme, oluşturma, kategori-kilitli
/// güncelleme ve kapat/aç işlemlerini yönetir.
class JobsCubit extends Cubit<JobsState> {
  JobsCubit({
    required JobsRepository jobsRepository,
    JobsLocalCache? localCache,
  })  : _repository = jobsRepository,
        _jobsCache = localCache,
        super(const JobsState());

  final JobsRepository _repository;
  final JobsLocalCache? _jobsCache;

  String? _activeEmployerUid;

  /// İş arayan normal iş ilanları akışını lokal cache + delta kontrolüyle yükler.
  ///
  /// 1. İstenen `interestKeys` lokal cache'te varsa anında gösterilir.
  /// 2. DB'ye yalnızca `updatedAt > lastSyncedAt` delta sorgusu atılır.
  /// 3. Değişiklik yoksa ek ilan okuması yapılmaz; değişen/kapatılan varsa merge edilir.
  Future<void> loadFeed({
    required List<String> interestKeys,
    bool refresh = false,
  }) async {
    final normalizedKeys = JobsLocalCache.normalizeKeys(interestKeys);

    if (!refresh &&
        state.hasLoadedFeed &&
        JobPosting.areTagsEqual(state.feedInterestKeys, normalizedKeys)) {
      return;
    }
    if (state.isLoadingFeed) return;

    if (normalizedKeys.isEmpty) {
      emit(
        state.copyWith(
          feedJobs: const [],
          feedInterestKeys: const [],
          feedLastDoc: null,
          feedHasMore: false,
          hasLoadedFeed: true,
          isLoadingFeed: false,
          isLoadingMoreFeed: false,
          failure: null,
        ),
      );
      return;
    }

    final cacheKey = JobsLocalCache.normalFeedKey(normalizedKeys);
    final cached = await _jobsCache?.readNormalJobs(cacheKey);
    if (isClosed) return;

    if (cached != null) {
      // Cache'ten anında göster, ardından sadece delta kontrolü yap.
      emit(
        state.copyWith(
          feedJobs: List.unmodifiable(cached.items),
          feedInterestKeys: List.unmodifiable(normalizedKeys),
          feedLastDoc: null,
          feedHasMore: cached.hasMore,
          hasLoadedFeed: true,
          isLoadingFeed: false,
          isLoadingMoreFeed: false,
          failure: null,
        ),
      );

      final since = cached.lastSyncedAt ?? _latestTimestamp(cached.items);
      if (since != null) {
        try {
          final delta = await _repository.fetchFeedUpdates(
            interestKeys: normalizedKeys,
            since: since,
          );
          if (isClosed) return;
          if (delta.isEmpty) return;

          final merged = _mergeFeedDelta(cached.items, delta);
          final nextSyncedAt = _maxDate(since, _latestTimestamp(delta));
          await _jobsCache?.writeNormalJobs(
            cacheKey,
            CachedJobList<JobPosting>(
              items: merged,
              lastSyncedAt: nextSyncedAt,
              hasMore: cached.hasMore,
            ),
          );
          if (isClosed) return;

          emit(
            state.copyWith(
              feedJobs: merged,
              feedInterestKeys: List.unmodifiable(normalizedKeys),
              hasLoadedFeed: true,
              isLoadingFeed: false,
              failure: null,
            ),
          );
        } catch (error) {
          if (isClosed) return;
          emit(state.copyWith(failure: ErrorMapper.map(error)));
        }
        return;
      }
    }

    emit(
      state.copyWith(
        isLoadingFeed: true,
        feedInterestKeys: List.unmodifiable(normalizedKeys),
        failure: null,
      ),
    );

    try {
      final page = await _repository.fetchFeed(interestKeys: normalizedKeys);
      if (isClosed) return;

      final syncedAt = _latestTimestamp(page.items) ?? DateTime.now();
      await _jobsCache?.writeNormalJobs(
        cacheKey,
        CachedJobList<JobPosting>(
          items: page.items,
          lastSyncedAt: syncedAt,
          hasMore: page.hasMore,
        ),
      );
      if (isClosed) return;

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
      if (isClosed) return;
      emit(
        state.copyWith(
          isLoadingFeed: false,
          failure: ErrorMapper.map(error),
        ),
      );
    }
  }

  /// İş arayan feed listesini yeniler (pull-to-refresh: cache varsa delta kontrolü).
  Future<void> refreshFeed({List<String>? interestKeys}) {
    return loadFeed(
      interestKeys: interestKeys ?? state.feedInterestKeys,
      refresh: true,
    );
  }

  /// İş arayan feed listesinin bir sonraki sayfasını yükler (`limit(15)`).
  Future<void> loadMoreFeed() async {
    if (state.isLoadingFeed ||
        state.isLoadingMoreFeed ||
        !state.feedHasMore) {
      return;
    }

    emit(state.copyWith(isLoadingMoreFeed: true, failure: null));
    try {
      final hasCursor = state.feedLastDoc != null;
      final page = await _repository.fetchFeed(
        interestKeys: state.feedInterestKeys,
        lastDoc: state.feedLastDoc,
        limit: hasCursor
            ? JobsRepository.defaultPageSize
            : state.feedJobs.length + JobsRepository.defaultPageSize,
      );
      if (isClosed) return;

      final merged = _mergeUniqueById(state.feedJobs, page.items);
      if (state.feedInterestKeys.isNotEmpty) {
        final cacheKey = JobsLocalCache.normalFeedKey(state.feedInterestKeys);
        await _jobsCache?.writeNormalJobs(
          cacheKey,
          CachedJobList<JobPosting>(
            items: merged,
            lastSyncedAt: _latestTimestamp(merged) ?? DateTime.now(),
            hasMore: page.hasMore,
          ),
        );
      }
      if (isClosed) return;

      emit(
        state.copyWith(
          feedJobs: merged,
          feedLastDoc: page.lastDoc,
          feedHasMore: page.hasMore,
          isLoadingMoreFeed: false,
          failure: null,
        ),
      );
    } catch (error) {
      if (isClosed) return;
      emit(
        state.copyWith(
          isLoadingMoreFeed: false,
          failure: ErrorMapper.map(error),
        ),
      );
    }
  }

  /// İş verenin seçili çalışma tipine (`partTime` | `fullTime`) ait ilanlarını
  /// lokal cache + delta senkronizasyonuyla yükler.
  Future<void> loadEmployerJobs({
    required String ownerUid,
    required JobType jobType,
    bool refresh = false,
  }) async {
    final bucket = state.bucketFor(jobType);
    if (!refresh && bucket.hasLoaded && _activeEmployerUid == ownerUid.trim()) {
      return;
    }
    if (bucket.isLoading) return;

    _activeEmployerUid = ownerUid.trim();
    final cacheKey = JobsLocalCache.employerNormalKey(ownerUid, jobType);
    final cached = await _jobsCache?.readNormalJobs(cacheKey);
    if (isClosed) return;

    if (cached != null) {
      emit(
        state
            .copyWithBucket(
              jobType,
              EmployerJobsBucket(
                items: List.unmodifiable(cached.items),
                lastDoc: null,
                hasMore: cached.hasMore,
                hasLoaded: true,
                isLoading: false,
                isLoadingMore: false,
              ),
            )
            .copyWith(failure: null),
      );

      final since = cached.lastSyncedAt ?? _latestTimestamp(cached.items);
      if (since != null) {
        try {
          final delta = await _repository.fetchEmployerJobUpdates(
            ownerUid: ownerUid,
            jobType: jobType,
            since: since,
          );
          if (isClosed) return;
          if (delta.isEmpty) return;

          final merged = _mergeEmployerDelta(cached.items, delta);
          final nextSyncedAt = _maxDate(since, _latestTimestamp(delta));
          await _jobsCache?.writeNormalJobs(
            cacheKey,
            CachedJobList<JobPosting>(
              items: merged,
              lastSyncedAt: nextSyncedAt,
              hasMore: cached.hasMore,
            ),
          );
          if (isClosed) return;

          final latestBucket = state.bucketFor(jobType);
          emit(
            state
                .copyWithBucket(
                  jobType,
                  latestBucket.copyWith(
                    items: merged,
                    hasLoaded: true,
                    isLoading: false,
                  ),
                )
                .copyWith(failure: null),
          );
        } catch (error) {
          if (isClosed) return;
          emit(state.copyWith(failure: ErrorMapper.map(error)));
        }
        return;
      }
    }

    emit(
      state
          .copyWithBucket(jobType, bucket.copyWith(isLoading: true))
          .copyWith(failure: null),
    );

    try {
      final page = await _repository.fetchEmployerJobs(
        ownerUid: ownerUid,
        jobType: jobType,
      );
      if (isClosed) return;

      final syncedAt = _latestTimestamp(page.items) ?? DateTime.now();
      await _jobsCache?.writeNormalJobs(
        cacheKey,
        CachedJobList<JobPosting>(
          items: page.items,
          lastSyncedAt: syncedAt,
          hasMore: page.hasMore,
        ),
      );
      if (isClosed) return;

      emit(
        state.copyWithBucket(
          jobType,
          EmployerJobsBucket(
            items: List.unmodifiable(page.items),
            lastDoc: page.lastDoc,
            hasMore: page.hasMore,
            hasLoaded: true,
            isLoading: false,
            isLoadingMore: false,
          ),
        ),
      );
    } catch (error) {
      if (isClosed) return;
      emit(
        state
            .copyWithBucket(jobType, bucket.copyWith(isLoading: false))
            .copyWith(failure: ErrorMapper.map(error)),
      );
    }
  }

  /// İş verenin ilgili sekmedeki ilanlarının sonraki sayfasını yükler.
  Future<void> loadMoreEmployerJobs({
    required String ownerUid,
    required JobType jobType,
  }) async {
    final bucket = state.bucketFor(jobType);
    if (bucket.isLoading || bucket.isLoadingMore || !bucket.hasMore) {
      return;
    }

    emit(
      state
          .copyWithBucket(jobType, bucket.copyWith(isLoadingMore: true))
          .copyWith(failure: null),
    );

    try {
      final hasCursor = bucket.lastDoc != null;
      final page = await _repository.fetchEmployerJobs(
        ownerUid: ownerUid,
        jobType: jobType,
        lastDoc: bucket.lastDoc,
        limit: hasCursor
            ? JobsRepository.defaultPageSize
            : bucket.items.length + JobsRepository.defaultPageSize,
      );
      if (isClosed) return;

      final merged = _mergeUniqueById(bucket.items, page.items);
      final cacheKey = JobsLocalCache.employerNormalKey(ownerUid, jobType);
      await _jobsCache?.writeNormalJobs(
        cacheKey,
        CachedJobList<JobPosting>(
          items: merged,
          lastSyncedAt: _latestTimestamp(merged) ?? DateTime.now(),
          hasMore: page.hasMore,
        ),
      );
      if (isClosed) return;

      emit(
        state.copyWithBucket(
          jobType,
          bucket.copyWith(
            items: merged,
            lastDoc: page.lastDoc,
            hasMore: page.hasMore,
            isLoadingMore: false,
          ),
        ),
      );
    } catch (error) {
      if (isClosed) return;
      emit(
        state
            .copyWithBucket(jobType, bucket.copyWith(isLoadingMore: false))
            .copyWith(failure: ErrorMapper.map(error)),
      );
    }
  }

  /// İlan detayını kimliğe göre yükler (`selectedJob`).
  Future<JobPosting?> loadJobDetail(String jobId) async {
    emit(state.copyWith(isLoadingDetail: true, failure: null));
    try {
      final job = await _repository.getJobById(jobId);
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

  /// İş veren için yeni normal iş ilanı oluşturur.
  Future<JobPosting?> createJob({
    required String ownerUid,
    required String title,
    required String subtitle,
    required String description,
    required String salaryRange,
    required String profession,
    required String subProfession,
    required JobType jobType,
    bool requiresSkills = false,
    String requiredSkills = '',
  }) async {
    final validationError = JobPosting.validateCreate(
      ownerUid: ownerUid,
      title: title,
      description: description,
      profession: profession,
      subProfession: subProfession,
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
      final created = await _repository.createJob(
        ownerUid: ownerUid,
        title: title,
        subtitle: subtitle,
        description: description,
        salaryRange: salaryRange,
        profession: profession,
        subProfession: subProfession,
        jobType: jobType,
        requiresSkills: requiresSkills,
        requiredSkills: requiredSkills,
      );

      final bucket = state.bucketFor(created.jobType);
      final updatedItems = List<JobPosting>.unmodifiable([
        created,
        ...bucket.items.where((item) => item.id != created.id),
      ]);
      final updatedBucket = bucket.copyWith(items: updatedItems);

      _activeEmployerUid = ownerUid.trim();
      await _persistEmployerBucketCache(
        ownerUid,
        created.jobType,
        updatedItems,
        bucket.hasMore,
      );

      emit(
        state.copyWithBucket(created.jobType, updatedBucket).copyWith(
              selectedJob: created,
              isSubmitting: false,
              actionSuccess: JobsActionSuccess.created,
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

  /// Mevcut normal ilanı günceller; kilitli kategori/tip değişimi engellenir.
  Future<JobPosting?> updateJob({
    required JobPosting currentJob,
    required String title,
    required String subtitle,
    required String description,
    required String salaryRange,
    bool? requiresSkills,
    String? requiredSkills,
    String? profession,
    String? subProfession,
    JobType? jobType,
    List<String>? tags,
  }) async {
    if ((profession != null && profession.trim() != currentJob.profession) ||
        (subProfession != null &&
            subProfession.trim() != currentJob.subProfession) ||
        (jobType != null && jobType != currentJob.jobType) ||
        (tags != null && !JobPosting.areTagsEqual(tags, currentJob.tags))) {
      emit(
        state.copyWith(
          actionSuccess: null,
          failure: const ValidationFailure(AppStrings.editJobCategoryLockedNote),
        ),
      );
      return null;
    }

    final validationError = JobPosting.validateUpdate(
      title: title,
      description: description,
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
      final updated = await _repository.updateJob(
        currentJob: currentJob,
        title: title,
        subtitle: subtitle,
        description: description,
        salaryRange: salaryRange,
        requiresSkills: requiresSkills,
        requiredSkills: requiredSkills,
        profession: profession,
        subProfession: subProfession,
        jobType: jobType,
        tags: tags,
      );

      final nextState = _replaceJobInState(updated);
      final targetBucket = nextState.bucketFor(updated.jobType);
      await _persistEmployerBucketCache(
        updated.ownerUid,
        updated.jobType,
        targetBucket.items,
        targetBucket.hasMore,
      );

      emit(
        nextState.copyWith(
          isSubmitting: false,
          actionSuccess: JobsActionSuccess.updated,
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

  /// İlan durumunu `open` veya `closed` olarak değiştirir.
  Future<bool> setJobStatus(String jobId, JobStatus status) async {
    emit(
      state.copyWith(
        isSubmitting: true,
        actionSuccess: null,
        failure: null,
      ),
    );

    try {
      await _repository.setJobStatus(jobId, status);
      final nextState = _updateStatusInState(jobId, status);

      final ownerUid = _activeEmployerUid;
      if (ownerUid != null && ownerUid.isNotEmpty) {
        for (final type in JobType.values) {
          final bucket = nextState.bucketFor(type);
          if (bucket.items.any((job) => job.id == jobId)) {
            await _persistEmployerBucketCache(
              ownerUid,
              type,
              bucket.items,
              bucket.hasMore,
            );
          }
        }
      }

      emit(
        nextState.copyWith(
          isSubmitting: false,
          actionSuccess: JobsActionSuccess.statusChanged,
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

  /// Seçili ilanı bellekte günceller (liste kartından detaya geçiş için).
  void selectJob(JobPosting? job) {
    emit(state.copyWith(selectedJob: job, failure: null));
  }

  /// Tek seferlik başarı ve hata durumlarını temizler.
  void clearTransientStatus() {
    emit(state.copyWith(actionSuccess: null, failure: null));
  }

  /// Oturum değiştiğinde kullanıcıya özel ilan önbelleğini sıfırlar.
  void reset({bool clearLocalCache = false}) {
    _activeEmployerUid = null;
    if (clearLocalCache) {
      _jobsCache?.clearAll();
    }
    emit(const JobsState());
  }

  Future<void> _persistEmployerBucketCache(
    String ownerUid,
    JobType jobType,
    List<JobPosting> items,
    bool hasMore,
  ) async {
    if (_jobsCache == null || ownerUid.trim().isEmpty) return;
    final cacheKey = JobsLocalCache.employerNormalKey(ownerUid, jobType);
    final existing = await _jobsCache.readNormalJobs(cacheKey);
    if (existing == null && items.isEmpty) return;
    await _jobsCache.writeNormalJobs(
      cacheKey,
      CachedJobList<JobPosting>(
        items: items,
        lastSyncedAt: _maxDate(existing?.lastSyncedAt, _latestTimestamp(items)) ??
            DateTime.now(),
        hasMore: hasMore,
      ),
    );
  }

  JobsState _replaceJobInState(JobPosting updated) {
    final updatedFeed = state.feedJobs
        .map((job) => job.id == updated.id ? updated : job)
        .toList(growable: false);

    final targetBucket = state.bucketFor(updated.jobType);
    final updatedBucket = targetBucket.copyWith(
      items: targetBucket.items
          .map((job) => job.id == updated.id ? updated : job)
          .toList(growable: false),
    );

    return state.copyWithBucket(updated.jobType, updatedBucket).copyWith(
          feedJobs: List.unmodifiable(updatedFeed),
          selectedJob: state.selectedJob?.id == updated.id
              ? updated
              : state.selectedJob,
        );
  }

  JobsState _updateStatusInState(String jobId, JobStatus status) {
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

    final updatedPartTime = state.partTimeBucket.copyWith(
      items: state.partTimeBucket.items
          .map(
            (job) => job.id == jobId
                ? job.copyWithEditable(status: status, updatedAt: now)
                : job,
          )
          .toList(growable: false),
    );

    final updatedFullTime = state.fullTimeBucket.copyWith(
      items: state.fullTimeBucket.items
          .map(
            (job) => job.id == jobId
                ? job.copyWithEditable(status: status, updatedAt: now)
                : job,
          )
          .toList(growable: false),
    );

    final updatedSelected = state.selectedJob?.id == jobId
        ? state.selectedJob!.copyWithEditable(status: status, updatedAt: now)
        : state.selectedJob;

    return state.copyWith(
      feedJobs: List.unmodifiable(updatedFeed),
      partTimeBucket: updatedPartTime,
      fullTimeBucket: updatedFullTime,
      selectedJob: updatedSelected,
    );
  }

  List<JobPosting> _mergeFeedDelta(
    List<JobPosting> existing,
    List<JobPosting> delta,
  ) {
    final map = <String, JobPosting>{
      for (final job in existing)
        if (job.isOpen) job.id: job,
    };
    for (final item in delta) {
      if (item.isOpen) {
        map[item.id] = item;
      } else {
        map.remove(item.id);
      }
    }
    return _sortAndCap(map.values);
  }

  List<JobPosting> _mergeEmployerDelta(
    List<JobPosting> existing,
    List<JobPosting> delta,
  ) {
    final map = <String, JobPosting>{
      for (final job in existing) job.id: job,
    };
    for (final item in delta) {
      map[item.id] = item;
    }
    return _sortAndCap(map.values);
  }

  List<JobPosting> _sortAndCap(Iterable<JobPosting> values) {
    final list = values.toList()
      ..sort((a, b) {
        final aDate = a.createdAt ?? a.updatedAt ?? DateTime(1970);
        final bDate = b.createdAt ?? b.updatedAt ?? DateTime(1970);
        return bDate.compareTo(aDate);
      });
    return List<JobPosting>.unmodifiable(
      list.take(JobsLocalCache.maxCachedItems),
    );
  }

  DateTime? _latestTimestamp(Iterable<JobPosting> items) {
    DateTime? latest;
    for (final item in items) {
      final ts = item.updatedAt ?? item.createdAt;
      if (ts != null && (latest == null || ts.isAfter(latest))) {
        latest = ts;
      }
    }
    return latest;
  }

  DateTime? _maxDate(DateTime? a, DateTime? b) {
    if (a == null) return b;
    if (b == null) return a;
    return a.isAfter(b) ? a : b;
  }

  List<JobPosting> _mergeUniqueById(
    List<JobPosting> existing,
    List<JobPosting> incoming,
  ) {
    final seenIds = existing.map((job) => job.id).toSet();
    final merged = List<JobPosting>.from(existing);
    for (final job in incoming) {
      if (seenIds.add(job.id)) {
        merged.add(job);
      }
    }
    return List.unmodifiable(merged);
  }
}
