import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../data/models/daily_job.dart';

/// Günlük işler üzerinde tamamlanan mutasyon eylemi türü.
enum DailyJobsActionSuccess {
  created,
  updated,
  statusChanged,
}

/// Günlük işler (`daily_jobs`) akışının state tanımı.
///
/// İş arayan feed listesi, iş veren günlük iş listesi, seçili ilan detayı,
/// başvuru öncesi zorunlu gereksinim işaretleme durumu (`checkedRequirementIndices`)
/// ve CRUD işlemlerini yönetir.
class DailyJobsState extends Equatable {
  const DailyJobsState({
    this.feedJobs = const [],
    this.feedLastDoc,
    this.feedHasMore = false,
    this.hasLoadedFeed = false,
    this.isLoadingFeed = false,
    this.isLoadingMoreFeed = false,
    this.feedInterestKeys,
    this.employerJobs = const [],
    this.employerLastDoc,
    this.employerHasMore = false,
    this.hasLoadedEmployer = false,
    this.isLoadingEmployer = false,
    this.isLoadingMoreEmployer = false,
    this.selectedJob,
    this.isLoadingDetail = false,
    this.checkedRequirementIndices = const {},
    this.isSubmitting = false,
    this.actionSuccess,
    this.failure,
  });

  final List<DailyJob> feedJobs;
  final Object? feedLastDoc;
  final bool feedHasMore;
  final bool hasLoadedFeed;
  final bool isLoadingFeed;
  final bool isLoadingMoreFeed;
  final List<String>? feedInterestKeys;

  final List<DailyJob> employerJobs;
  final Object? employerLastDoc;
  final bool employerHasMore;
  final bool hasLoadedEmployer;
  final bool isLoadingEmployer;
  final bool isLoadingMoreEmployer;

  final DailyJob? selectedJob;
  final bool isLoadingDetail;
  final Set<int> checkedRequirementIndices;

  final bool isSubmitting;
  final DailyJobsActionSuccess? actionSuccess;
  final Failure? failure;

  /// Seçili günlük ilana başvuru yapılabilmesi için ilanın açık olması ve
  /// tüm gereksinimlerin işaretlenmiş olması gerekir.
  bool get canApplyToSelectedJob {
    final job = selectedJob;
    if (job == null || !job.isOpen) return false;
    return job.areAllRequirementsMet(checkedRequirementIndices);
  }

  /// Belirtilen indeksteki gereksinimin işaretli olup olmadığını döner.
  bool isRequirementChecked(int index) =>
      checkedRequirementIndices.contains(index);

  DailyJobsState copyWith({
    List<DailyJob>? feedJobs,
    Object? feedLastDoc = _dailyStateUnset,
    bool? feedHasMore,
    bool? hasLoadedFeed,
    bool? isLoadingFeed,
    bool? isLoadingMoreFeed,
    Object? feedInterestKeys = _dailyStateUnset,
    List<DailyJob>? employerJobs,
    Object? employerLastDoc = _dailyStateUnset,
    bool? employerHasMore,
    bool? hasLoadedEmployer,
    bool? isLoadingEmployer,
    bool? isLoadingMoreEmployer,
    Object? selectedJob = _dailyStateUnset,
    bool? isLoadingDetail,
    Set<int>? checkedRequirementIndices,
    bool? isSubmitting,
    Object? actionSuccess = _dailyStateUnset,
    Object? failure = _dailyStateUnset,
  }) {
    return DailyJobsState(
      feedJobs: feedJobs ?? this.feedJobs,
      feedLastDoc: identical(feedLastDoc, _dailyStateUnset)
          ? this.feedLastDoc
          : feedLastDoc,
      feedHasMore: feedHasMore ?? this.feedHasMore,
      hasLoadedFeed: hasLoadedFeed ?? this.hasLoadedFeed,
      isLoadingFeed: isLoadingFeed ?? this.isLoadingFeed,
      isLoadingMoreFeed: isLoadingMoreFeed ?? this.isLoadingMoreFeed,
      feedInterestKeys: identical(feedInterestKeys, _dailyStateUnset)
          ? this.feedInterestKeys
          : feedInterestKeys as List<String>?,
      employerJobs: employerJobs ?? this.employerJobs,
      employerLastDoc: identical(employerLastDoc, _dailyStateUnset)
          ? this.employerLastDoc
          : employerLastDoc,
      employerHasMore: employerHasMore ?? this.employerHasMore,
      hasLoadedEmployer: hasLoadedEmployer ?? this.hasLoadedEmployer,
      isLoadingEmployer: isLoadingEmployer ?? this.isLoadingEmployer,
      isLoadingMoreEmployer:
          isLoadingMoreEmployer ?? this.isLoadingMoreEmployer,
      selectedJob: identical(selectedJob, _dailyStateUnset)
          ? this.selectedJob
          : selectedJob as DailyJob?,
      isLoadingDetail: isLoadingDetail ?? this.isLoadingDetail,
      checkedRequirementIndices:
          checkedRequirementIndices ?? this.checkedRequirementIndices,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      actionSuccess: identical(actionSuccess, _dailyStateUnset)
          ? this.actionSuccess
          : actionSuccess as DailyJobsActionSuccess?,
      failure: identical(failure, _dailyStateUnset)
          ? this.failure
          : failure as Failure?,
    );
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
        employerJobs,
        employerLastDoc,
        employerHasMore,
        hasLoadedEmployer,
        isLoadingEmployer,
        isLoadingMoreEmployer,
        selectedJob,
        isLoadingDetail,
        checkedRequirementIndices,
        isSubmitting,
        actionSuccess,
        failure,
      ];
}

const Object _dailyStateUnset = Object();
