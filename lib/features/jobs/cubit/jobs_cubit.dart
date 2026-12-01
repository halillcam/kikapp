import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/strings.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/errors/failures.dart';
import '../data/models/job_posting.dart';
import '../data/models/job_status.dart';
import '../data/models/job_type.dart';
import '../data/repositories/jobs_repository.dart';
import 'jobs_state.dart';

/// KİK App normal iş ilanları (`jobs`) iş mantığı Cubit'i.
///
/// İş arayan akışında `interestKeys` bazlı sayfalamalı feed ve yenileme,
/// iş veren tarafında Part time / Full time sekmeli ilan listesi, ilan detay
/// yükleme, oluşturma, kategori-kilitli güncelleme ve kapat/aç işlemlerini yönetir.
class JobsCubit extends Cubit<JobsState> {
  JobsCubit({required JobsRepository jobsRepository})
      : _repository = jobsRepository,
        super(const JobsState());

  final JobsRepository _repository;

  /// İş arayan normal iş ilanları akışını yükler veya yeniler.
  Future<void> loadFeed({
    required List<String> interestKeys,
    bool refresh = false,
  }) async {
    final normalizedKeys = interestKeys
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList(growable: false);

    if (!refresh &&
        state.hasLoadedFeed &&
        JobPosting.areTagsEqual(state.feedInterestKeys, normalizedKeys)) {
      return;
    }
    if (state.isLoadingFeed) return;

    emit(
      state.copyWith(
        isLoadingFeed: true,
        feedInterestKeys: List.unmodifiable(normalizedKeys),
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

  /// İş arayan feed listesini baştan çeker (pull-to-refresh).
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

  /// İş verenin seçili çalışma tipine (`partTime` | `fullTime`) ait ilanlarını yükler.
  Future<void> loadEmployerJobs({
    required String ownerUid,
    required JobType jobType,
    bool refresh = false,
  }) async {
    final bucket = state.bucketFor(jobType);
    if (!refresh && bucket.hasLoaded) return;
    if (bucket.isLoading) return;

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
      final page = await _repository.fetchEmployerJobs(
        ownerUid: ownerUid,
        jobType: jobType,
        lastDoc: bucket.lastDoc,
      );
      emit(
        state.copyWithBucket(
          jobType,
          bucket.copyWith(
            items: _mergeUniqueById(bucket.items, page.items),
            lastDoc: page.lastDoc,
            hasMore: page.hasMore,
            isLoadingMore: false,
          ),
        ),
      );
    } catch (error) {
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
      );

      final bucket = state.bucketFor(created.jobType);
      final updatedBucket = bucket.copyWith(
        items: List.unmodifiable([created, ...bucket.items]),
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
        profession: profession,
        subProfession: subProfession,
        jobType: jobType,
        tags: tags,
      );

      final nextState = _replaceJobInState(updated);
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
  void reset() => emit(const JobsState());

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
