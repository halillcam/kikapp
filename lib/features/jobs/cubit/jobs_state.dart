import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../data/models/job_posting.dart';
import '../data/models/job_type.dart';

/// Normal iş ilanları üzerinde tamamlanan mutasyon eylemi türü.
enum JobsActionSuccess {
  created,
  updated,
  statusChanged,
}

/// İş verenin tek bir çalışma tipi sekmesine (`partTime` | `fullTime`) ait
/// sayfalanmış ilan listesi ve yükleme durumunu tutar.
class EmployerJobsBucket extends Equatable {
  const EmployerJobsBucket({
    this.items = const [],
    this.lastDoc,
    this.hasMore = false,
    this.hasLoaded = false,
    this.isLoading = false,
    this.isLoadingMore = false,
  });

  final List<JobPosting> items;
  final Object? lastDoc;
  final bool hasMore;
  final bool hasLoaded;
  final bool isLoading;
  final bool isLoadingMore;

  EmployerJobsBucket copyWith({
    List<JobPosting>? items,
    Object? lastDoc = _jobsBucketUnset,
    bool? hasMore,
    bool? hasLoaded,
    bool? isLoading,
    bool? isLoadingMore,
  }) {
    return EmployerJobsBucket(
      items: items ?? this.items,
      lastDoc: identical(lastDoc, _jobsBucketUnset) ? this.lastDoc : lastDoc,
      hasMore: hasMore ?? this.hasMore,
      hasLoaded: hasLoaded ?? this.hasLoaded,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }

  @override
  List<Object?> get props => [
        items,
        lastDoc,
        hasMore,
        hasLoaded,
        isLoading,
        isLoadingMore,
      ];
}

/// Normal iş ilanları (`jobs`) akışının birleşik state tanımı.
///
/// İş arayan akışı (`feed`), iş verenin Part time / Full time sekmeleri,
/// ilan detay görünümü ve oluşturma/düzenleme/durum değiştirme işlemlerinin
/// durumunu tek yerden yönetir.
class JobsState extends Equatable {
  const JobsState({
    this.feedJobs = const [],
    this.feedLastDoc,
    this.feedHasMore = false,
    this.hasLoadedFeed = false,
    this.isLoadingFeed = false,
    this.isLoadingMoreFeed = false,
    this.feedInterestKeys = const [],
    this.partTimeBucket = const EmployerJobsBucket(),
    this.fullTimeBucket = const EmployerJobsBucket(),
    this.selectedJob,
    this.isLoadingDetail = false,
    this.isSubmitting = false,
    this.actionSuccess,
    this.failure,
  });

  final List<JobPosting> feedJobs;
  final Object? feedLastDoc;
  final bool feedHasMore;
  final bool hasLoadedFeed;
  final bool isLoadingFeed;
  final bool isLoadingMoreFeed;
  final List<String> feedInterestKeys;

  final EmployerJobsBucket partTimeBucket;
  final EmployerJobsBucket fullTimeBucket;

  final JobPosting? selectedJob;
  final bool isLoadingDetail;
  final bool isSubmitting;
  final JobsActionSuccess? actionSuccess;
  final Failure? failure;

  /// Belirtilen çalışma tipine ait iş veren ilan kovasını döndürür.
  EmployerJobsBucket bucketFor(JobType jobType) {
    return switch (jobType) {
      JobType.partTime => partTimeBucket,
      JobType.fullTime => fullTimeBucket,
    };
  }

  List<JobPosting> employerJobsFor(JobType jobType) => bucketFor(jobType).items;
  bool employerHasMoreFor(JobType jobType) => bucketFor(jobType).hasMore;
  bool isLoadingEmployerFor(JobType jobType) => bucketFor(jobType).isLoading;
  bool isLoadingMoreEmployerFor(JobType jobType) =>
      bucketFor(jobType).isLoadingMore;

  JobsState copyWith({
    List<JobPosting>? feedJobs,
    Object? feedLastDoc = _jobsStateUnset,
    bool? feedHasMore,
    bool? hasLoadedFeed,
    bool? isLoadingFeed,
    bool? isLoadingMoreFeed,
    List<String>? feedInterestKeys,
    EmployerJobsBucket? partTimeBucket,
    EmployerJobsBucket? fullTimeBucket,
    Object? selectedJob = _jobsStateUnset,
    bool? isLoadingDetail,
    bool? isSubmitting,
    Object? actionSuccess = _jobsStateUnset,
    Object? failure = _jobsStateUnset,
  }) {
    return JobsState(
      feedJobs: feedJobs ?? this.feedJobs,
      feedLastDoc: identical(feedLastDoc, _jobsStateUnset)
          ? this.feedLastDoc
          : feedLastDoc,
      feedHasMore: feedHasMore ?? this.feedHasMore,
      hasLoadedFeed: hasLoadedFeed ?? this.hasLoadedFeed,
      isLoadingFeed: isLoadingFeed ?? this.isLoadingFeed,
      isLoadingMoreFeed: isLoadingMoreFeed ?? this.isLoadingMoreFeed,
      feedInterestKeys: feedInterestKeys ?? this.feedInterestKeys,
      partTimeBucket: partTimeBucket ?? this.partTimeBucket,
      fullTimeBucket: fullTimeBucket ?? this.fullTimeBucket,
      selectedJob: identical(selectedJob, _jobsStateUnset)
          ? this.selectedJob
          : selectedJob as JobPosting?,
      isLoadingDetail: isLoadingDetail ?? this.isLoadingDetail,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      actionSuccess: identical(actionSuccess, _jobsStateUnset)
          ? this.actionSuccess
          : actionSuccess as JobsActionSuccess?,
      failure: identical(failure, _jobsStateUnset)
          ? this.failure
          : failure as Failure?,
    );
  }

  /// Belirtilen çalışma tipi kovasını güncelleyen kopya üretir.
  JobsState copyWithBucket(JobType jobType, EmployerJobsBucket bucket) {
    return switch (jobType) {
      JobType.partTime => copyWith(partTimeBucket: bucket),
      JobType.fullTime => copyWith(fullTimeBucket: bucket),
    };
  }

  @override
  List<Object?> get props => [
        feedJobs,
        feedLastDoc,
        feedHasMore,
        hasLoadedFeed,
        isLoadingFeed,
        isLoadingMoreFeed,
        feedInterestKeys,
        partTimeBucket,
        fullTimeBucket,
        selectedJob,
        isLoadingDetail,
        isSubmitting,
        actionSuccess,
        failure,
      ];
}

const Object _jobsBucketUnset = Object();
const Object _jobsStateUnset = Object();
