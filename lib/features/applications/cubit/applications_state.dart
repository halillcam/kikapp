import 'package:equatable/equatable.dart';

import '../../../core/errors/failures.dart';
import '../data/models/application_status.dart';
import '../data/models/job_application.dart';

/// Başvuru işlemlerinde tamamlanan eylem türü.
enum ApplicationsActionSuccess {
  normalApplied,
  dailyApplied,
  responded,
}

/// Günlük iş başvurusunda kullanıcı profilindeki ad-soyad ve telefon eksikliklerini
/// ayrı ayrı belirten değer nesnesi (Ekran 14).
class DailyApplicantCheck extends Equatable {
  const DailyApplicantCheck({
    required this.needsFullName,
    required this.needsPhone,
  });

  final bool needsFullName;
  final bool needsPhone;

  bool get isComplete => !needsFullName && !needsPhone;

  @override
  List<Object?> get props => [needsFullName, needsPhone];
}

/// İş başvuruları, başvuran listesi, rozet önbelleği ve onay/red takibi state'i.
class ApplicationsState extends Equatable {
  const ApplicationsState({
    this.appliedJobIds = const {},
    this.hasLoadedAppliedJobIds = false,
    this.myApplications = const [],
    this.myLastDoc,
    this.myHasMore = false,
    this.hasLoadedMyApplications = false,
    this.isLoadingMyApplications = false,
    this.isLoadingMoreMyApplications = false,
    this.activeJobId,
    this.activeStatusFilter,
    this.jobApplicants = const [],
    this.applicantsLastDoc,
    this.applicantsHasMore = false,
    this.isLoadingApplicants = false,
    this.isLoadingMoreApplicants = false,
    this.applicantCountsByJobId = const {},
    this.selectedApplication,
    this.lastSyncedFullName,
    this.lastSyncedPhone,
    this.isSubmitting = false,
    this.actionSuccess,
    this.failure,
  });

  final Set<String> appliedJobIds;
  final bool hasLoadedAppliedJobIds;

  final List<JobApplication> myApplications;
  final Object? myLastDoc;
  final bool myHasMore;
  final bool hasLoadedMyApplications;
  final bool isLoadingMyApplications;
  final bool isLoadingMoreMyApplications;

  final String? activeJobId;
  final ApplicationStatus? activeStatusFilter;
  final List<JobApplication> jobApplicants;
  final Object? applicantsLastDoc;
  final bool applicantsHasMore;
  final bool isLoadingApplicants;
  final bool isLoadingMoreApplicants;

  final Map<String, int> applicantCountsByJobId;
  final JobApplication? selectedApplication;

  final String? lastSyncedFullName;
  final String? lastSyncedPhone;

  final bool isSubmitting;
  final ApplicationsActionSuccess? actionSuccess;
  final Failure? failure;

  /// Belirtilen ilana daha önce başvurulup başvurulmadığını bellek önbelleğinden döner.
  bool hasApplied(String jobId) => appliedJobIds.contains(jobId);

  /// İlan kartlarında gösterilecek başvuran sayısını (yüklendiyse) döner.
  int? applicantCountFor(String jobId) => applicantCountsByJobId[jobId];

  /// Yüklü başvuranlar arasında yanıtlanmamış (`pending`) başvuru olup olmadığını döner.
  ///
  /// İş verenin her başvuruya onay/red dönmeden ekrandan çıkmasını engelleyen
  /// v1 kuralı için kullanılır.
  bool get hasPendingApplicants =>
      jobApplicants.any((application) => application.isPending);

  ApplicationsState copyWith({
    Set<String>? appliedJobIds,
    bool? hasLoadedAppliedJobIds,
    List<JobApplication>? myApplications,
    Object? myLastDoc = _appsStateUnset,
    bool? myHasMore,
    bool? hasLoadedMyApplications,
    bool? isLoadingMyApplications,
    bool? isLoadingMoreMyApplications,
    Object? activeJobId = _appsStateUnset,
    Object? activeStatusFilter = _appsStateUnset,
    List<JobApplication>? jobApplicants,
    Object? applicantsLastDoc = _appsStateUnset,
    bool? applicantsHasMore,
    bool? isLoadingApplicants,
    bool? isLoadingMoreApplicants,
    Map<String, int>? applicantCountsByJobId,
    Object? selectedApplication = _appsStateUnset,
    Object? lastSyncedFullName = _appsStateUnset,
    Object? lastSyncedPhone = _appsStateUnset,
    bool? isSubmitting,
    Object? actionSuccess = _appsStateUnset,
    Object? failure = _appsStateUnset,
  }) {
    return ApplicationsState(
      appliedJobIds: appliedJobIds ?? this.appliedJobIds,
      hasLoadedAppliedJobIds:
          hasLoadedAppliedJobIds ?? this.hasLoadedAppliedJobIds,
      myApplications: myApplications ?? this.myApplications,
      myLastDoc: identical(myLastDoc, _appsStateUnset)
          ? this.myLastDoc
          : myLastDoc,
      myHasMore: myHasMore ?? this.myHasMore,
      hasLoadedMyApplications:
          hasLoadedMyApplications ?? this.hasLoadedMyApplications,
      isLoadingMyApplications:
          isLoadingMyApplications ?? this.isLoadingMyApplications,
      isLoadingMoreMyApplications:
          isLoadingMoreMyApplications ?? this.isLoadingMoreMyApplications,
      activeJobId: identical(activeJobId, _appsStateUnset)
          ? this.activeJobId
          : activeJobId as String?,
      activeStatusFilter: identical(activeStatusFilter, _appsStateUnset)
          ? this.activeStatusFilter
          : activeStatusFilter as ApplicationStatus?,
      jobApplicants: jobApplicants ?? this.jobApplicants,
      applicantsLastDoc: identical(applicantsLastDoc, _appsStateUnset)
          ? this.applicantsLastDoc
          : applicantsLastDoc,
      applicantsHasMore: applicantsHasMore ?? this.applicantsHasMore,
      isLoadingApplicants: isLoadingApplicants ?? this.isLoadingApplicants,
      isLoadingMoreApplicants:
          isLoadingMoreApplicants ?? this.isLoadingMoreApplicants,
      applicantCountsByJobId:
          applicantCountsByJobId ?? this.applicantCountsByJobId,
      selectedApplication: identical(selectedApplication, _appsStateUnset)
          ? this.selectedApplication
          : selectedApplication as JobApplication?,
      lastSyncedFullName: identical(lastSyncedFullName, _appsStateUnset)
          ? this.lastSyncedFullName
          : lastSyncedFullName as String?,
      lastSyncedPhone: identical(lastSyncedPhone, _appsStateUnset)
          ? this.lastSyncedPhone
          : lastSyncedPhone as String?,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      actionSuccess: identical(actionSuccess, _appsStateUnset)
          ? this.actionSuccess
          : actionSuccess as ApplicationsActionSuccess?,
      failure: identical(failure, _appsStateUnset)
          ? this.failure
          : failure as Failure?,
    );
  }

  @override
  List<Object?> get props => [
        appliedJobIds,
        hasLoadedAppliedJobIds,
        myApplications,
        myLastDoc,
        myHasMore,
        hasLoadedMyApplications,
        isLoadingMyApplications,
        isLoadingMoreMyApplications,
        activeJobId,
        activeStatusFilter,
        jobApplicants,
        applicantsLastDoc,
        applicantsHasMore,
        isLoadingApplicants,
        isLoadingMoreApplicants,
        applicantCountsByJobId,
        selectedApplication,
        lastSyncedFullName,
        lastSyncedPhone,
        isSubmitting,
        actionSuccess,
        failure,
      ];
}

const Object _appsStateUnset = Object();
