import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/strings.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/errors/failures.dart';
import '../../../core/utils/validators.dart';
import '../data/models/application_status.dart';
import '../data/models/job_application.dart';
import '../data/repositories/applications_repository.dart';
import 'applications_state.dart';

/// KİK App iş başvuruları (`applications`) iş mantığı Cubit'i.
///
/// Normal ilan ve günlük iş başvuru akışlarını, çift başvuru kontrolünü
/// (`appliedJobIds` bellek önbelleği), günlük işlerde eksik ad-soyad/telefon
/// doğrulamasını, iş arayanın başvurularım listesini ve iş verenin başvuranları
/// onay/red + zorunlu geri bildirimle yanıtlamasını yönetir.
class ApplicationsCubit extends Cubit<ApplicationsState> {
  ApplicationsCubit({required ApplicationsRepository applicationsRepository})
      : _repository = applicationsRepository,
        super(const ApplicationsState());

  final ApplicationsRepository _repository;

  /// Günlük iş başvuru dialog'u açılmadan önce profildeki ad-soyad ve telefon
  /// alanlarının eksikliğini ayrı ayrı denetler (Ekran 14).
  DailyApplicantCheck checkDailyApplicantInfo({
    required String? fullName,
    required String? phone,
  }) {
    return DailyApplicantCheck(
      needsFullName: AppValidators.validateFullName(fullName) != null,
      needsPhone: AppValidators.validateTurkishPhone(phone) != null,
    );
  }

  /// Kullanıcının başvurduğu ilan kimliklerini belleğe alır ("Başvurdunuz" rozeti).
  Future<void> loadAppliedJobIds(
    String applicantUid, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && state.hasLoadedAppliedJobIds) return;
    if (applicantUid.trim().isEmpty) return;

    try {
      final ids = await _repository.getAppliedJobIds(applicantUid);
      emit(
        state.copyWith(
          appliedJobIds: Set<String>.unmodifiable(ids),
          hasLoadedAppliedJobIds: true,
          failure: null,
        ),
      );
    } catch (error) {
      emit(state.copyWith(failure: ErrorMapper.map(error)));
    }
  }

  /// Normal iş ilanına başvurur (CV varlığı ve paylaşım onayı zorunlu).
  Future<bool> applyToNormalJob({
    required String jobId,
    required String applicantUid,
    required String employerUid,
    required String jobTitle,
    required bool shareConsentAccepted,
    String? fallbackApplicantName,
    DateTime? shareConsentAt,
  }) async {
    if (state.hasApplied(jobId)) {
      emit(
        state.copyWith(
          actionSuccess: null,
          failure: const ValidationFailure(
            AppStrings.alreadyAppliedBadge,
            code: 'already-applied',
          ),
        ),
      );
      return false;
    }

    if (!shareConsentAccepted) {
      emit(
        state.copyWith(
          actionSuccess: null,
          failure: const ValidationFailure(AppStrings.consentApplicationTitle),
        ),
      );
      return false;
    }

    emit(
      state.copyWith(
        isSubmitting: true,
        actionSuccess: null,
        failure: null,
      ),
    );

    try {
      final created = await _repository.applyToNormalJob(
        jobId: jobId,
        applicantUid: applicantUid,
        employerUid: employerUid,
        jobTitle: jobTitle,
        shareConsentAt: shareConsentAt ?? DateTime.now(),
        fallbackApplicantName: fallbackApplicantName,
      );

      final nextIds = Set<String>.unmodifiable({
        ...state.appliedJobIds,
        created.jobId,
      });

      emit(
        state.copyWith(
          appliedJobIds: nextIds,
          myApplications: _prependUnique(state.myApplications, created),
          selectedApplication: created,
          isSubmitting: false,
          actionSuccess: ApplicationsActionSuccess.normalApplied,
          failure: null,
        ),
      );
      return true;
    } catch (error) {
      final mapped = ErrorMapper.map(error);
      final updatedIds = mapped.code == 'already-applied'
          ? Set<String>.unmodifiable({...state.appliedJobIds, jobId})
          : state.appliedJobIds;

      emit(
        state.copyWith(
          appliedJobIds: updatedIds,
          isSubmitting: false,
          actionSuccess: null,
          failure: mapped,
        ),
      );
      return false;
    }
  }

  /// Günlük iş ilanına başvurur (CV gerekmez; ad-soyad, telefon ve onay zorunlu).
  Future<bool> applyToDailyJob({
    required String jobId,
    required String applicantUid,
    required String employerUid,
    required String jobTitle,
    required String fullName,
    required String phone,
    List<String> professions = const [],
    required bool shareConsentAccepted,
    DateTime? shareConsentAt,
  }) async {
    if (state.hasApplied(jobId)) {
      emit(
        state.copyWith(
          actionSuccess: null,
          failure: const ValidationFailure(
            AppStrings.alreadyAppliedBadge,
            code: 'already-applied',
          ),
        ),
      );
      return false;
    }

    final validationError = AppValidators.validateFullName(fullName) ??
        AppValidators.validateTurkishPhone(phone);
    if (validationError != null) {
      emit(
        state.copyWith(
          actionSuccess: null,
          failure: ValidationFailure(validationError),
        ),
      );
      return false;
    }

    if (!shareConsentAccepted) {
      emit(
        state.copyWith(
          actionSuccess: null,
          failure: const ValidationFailure(AppStrings.consentApplicationTitle),
        ),
      );
      return false;
    }

    emit(
      state.copyWith(
        isSubmitting: true,
        actionSuccess: null,
        failure: null,
      ),
    );

    try {
      final created = await _repository.applyToDailyJob(
        jobId: jobId,
        applicantUid: applicantUid,
        employerUid: employerUid,
        jobTitle: jobTitle,
        fullName: fullName,
        phone: phone,
        professions: professions,
        shareConsentAt: shareConsentAt ?? DateTime.now(),
      );

      final nextIds = Set<String>.unmodifiable({
        ...state.appliedJobIds,
        created.jobId,
      });

      emit(
        state.copyWith(
          appliedJobIds: nextIds,
          myApplications: _prependUnique(state.myApplications, created),
          selectedApplication: created,
          lastSyncedFullName: created.applicantSnapshot?.fullName ?? fullName.trim(),
          lastSyncedPhone: created.applicantSnapshot?.phone ??
              AppValidators.normalizeTurkishPhone(phone),
          isSubmitting: false,
          actionSuccess: ApplicationsActionSuccess.dailyApplied,
          failure: null,
        ),
      );
      return true;
    } catch (error) {
      final mapped = ErrorMapper.map(error);
      final updatedIds = mapped.code == 'already-applied'
          ? Set<String>.unmodifiable({...state.appliedJobIds, jobId})
          : state.appliedJobIds;

      emit(
        state.copyWith(
          appliedJobIds: updatedIds,
          isSubmitting: false,
          actionSuccess: null,
          failure: mapped,
        ),
      );
      return false;
    }
  }

  /// İş arayanın kendi başvurularını (`Başvurularım`) yükler.
  Future<void> loadMyApplications(
    String applicantUid, {
    bool refresh = false,
  }) async {
    if (!refresh && state.hasLoadedMyApplications) return;
    if (state.isLoadingMyApplications) return;

    emit(state.copyWith(isLoadingMyApplications: true, failure: null));
    try {
      final page = await _repository.fetchMyApplications(
        applicantUid: applicantUid,
      );
      final mergedIds = Set<String>.unmodifiable({
        ...state.appliedJobIds,
        ...page.items.map((app) => app.jobId),
      });

      emit(
        state.copyWith(
          appliedJobIds: mergedIds,
          myApplications: List.unmodifiable(page.items),
          myLastDoc: page.lastDoc,
          myHasMore: page.hasMore,
          hasLoadedMyApplications: true,
          isLoadingMyApplications: false,
          isLoadingMoreMyApplications: false,
          failure: null,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          isLoadingMyApplications: false,
          failure: ErrorMapper.map(error),
        ),
      );
    }
  }

  /// İş arayanın başvurularım listesinde sonraki sayfayı yükler.
  Future<void> loadMoreMyApplications(String applicantUid) async {
    if (state.isLoadingMyApplications ||
        state.isLoadingMoreMyApplications ||
        !state.myHasMore) {
      return;
    }

    emit(state.copyWith(isLoadingMoreMyApplications: true, failure: null));
    try {
      final page = await _repository.fetchMyApplications(
        applicantUid: applicantUid,
        lastDoc: state.myLastDoc,
      );
      final mergedIds = Set<String>.unmodifiable({
        ...state.appliedJobIds,
        ...page.items.map((app) => app.jobId),
      });

      emit(
        state.copyWith(
          appliedJobIds: mergedIds,
          myApplications: _mergeUniqueById(state.myApplications, page.items),
          myLastDoc: page.lastDoc,
          myHasMore: page.hasMore,
          isLoadingMoreMyApplications: false,
          failure: null,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          isLoadingMoreMyApplications: false,
          failure: ErrorMapper.map(error),
        ),
      );
    }
  }

  /// İş verenin seçili ilanına gelen başvuruları yükler.
  Future<void> loadJobApplicants({
    required String employerUid,
    required String jobId,
    ApplicationStatus? statusFilter,
    bool refresh = false,
  }) async {
    final sameTarget = state.activeJobId == jobId &&
        state.activeStatusFilter == statusFilter &&
        state.jobApplicants.isNotEmpty;
    if (!refresh && sameTarget) return;
    if (state.isLoadingApplicants) return;

    emit(
      state.copyWith(
        activeJobId: jobId,
        activeStatusFilter: statusFilter,
        isLoadingApplicants: true,
        failure: null,
      ),
    );

    try {
      final page = await _repository.fetchJobApplicants(
        employerUid: employerUid,
        jobId: jobId,
        status: statusFilter,
      );

      emit(
        state.copyWith(
          jobApplicants: List.unmodifiable(page.items),
          applicantsLastDoc: page.lastDoc,
          applicantsHasMore: page.hasMore,
          isLoadingApplicants: false,
          isLoadingMoreApplicants: false,
          failure: null,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          isLoadingApplicants: false,
          failure: ErrorMapper.map(error),
        ),
      );
    }
  }

  /// İlan başvuranlar listesinin sonraki sayfasını yükler.
  Future<void> loadMoreJobApplicants({
    required String employerUid,
    required String jobId,
  }) async {
    if (state.isLoadingApplicants ||
        state.isLoadingMoreApplicants ||
        !state.applicantsHasMore) {
      return;
    }

    emit(state.copyWith(isLoadingMoreApplicants: true, failure: null));
    try {
      final page = await _repository.fetchJobApplicants(
        employerUid: employerUid,
        jobId: jobId,
        status: state.activeStatusFilter,
        lastDoc: state.applicantsLastDoc,
      );

      emit(
        state.copyWith(
          jobApplicants: _mergeUniqueById(state.jobApplicants, page.items),
          applicantsLastDoc: page.lastDoc,
          applicantsHasMore: page.hasMore,
          isLoadingMoreApplicants: false,
          failure: null,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          isLoadingMoreApplicants: false,
          failure: ErrorMapper.map(error),
        ),
      );
    }
  }

  /// İlan kartı için toplam başvuru sayısını `count().get()` ile yükler ve önbellekler.
  Future<int> loadApplicantCount({
    required String employerUid,
    required String jobId,
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && state.applicantCountsByJobId.containsKey(jobId)) {
      return state.applicantCountsByJobId[jobId]!;
    }

    try {
      final count = await _repository.countJobApplicants(
        employerUid: employerUid,
        jobId: jobId,
      );
      emit(
        state.copyWith(
          applicantCountsByJobId: Map<String, int>.unmodifiable({
            ...state.applicantCountsByJobId,
            jobId: count,
          }),
          failure: null,
        ),
      );
      return count;
    } catch (error) {
      emit(state.copyWith(failure: ErrorMapper.map(error)));
      return state.applicantCountsByJobId[jobId] ?? 0;
    }
  }

  /// İş veren adına başvuruyu `approved` veya `rejected` olarak yanıtlar.
  ///
  /// Zorunlu geri bildirim mesajı boşsa doğrulama hatası yayar.
  Future<bool> respondToApplication({
    required String appId,
    required ApplicationStatus status,
    required String employerMessage,
  }) async {
    if (status == ApplicationStatus.pending) {
      emit(
        state.copyWith(
          actionSuccess: null,
          failure: const ValidationFailure(
            'Başvuru yanıtı yalnızca Onay veya Red olabilir.',
          ),
        ),
      );
      return false;
    }

    final messageError = AppValidators.validateRequired(
      employerMessage,
      fieldName: AppStrings.employerFeedbackLabel,
    );
    if (messageError != null) {
      emit(
        state.copyWith(
          actionSuccess: null,
          failure: ValidationFailure(messageError),
        ),
      );
      return false;
    }

    emit(
      state.copyWith(
        isSubmitting: true,
        actionSuccess: null,
        failure: null,
      ),
    );

    try {
      final updated = await _repository.respondToApplication(
        appId: appId,
        status: status,
        employerMessage: employerMessage,
      );

      final updatedApplicants = state.jobApplicants
          .map((item) => item.id == updated.id ? updated : item)
          .toList(growable: false);

      final updatedMyApps = state.myApplications
          .map((item) => item.id == updated.id ? updated : item)
          .toList(growable: false);

      emit(
        state.copyWith(
          jobApplicants: List.unmodifiable(updatedApplicants),
          myApplications: List.unmodifiable(updatedMyApps),
          selectedApplication: state.selectedApplication?.id == updated.id
              ? updated
              : state.selectedApplication,
          isSubmitting: false,
          actionSuccess: ApplicationsActionSuccess.responded,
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

  /// Seçili başvuruyu detay ekranı için state'te tutar.
  void selectApplication(JobApplication? application) {
    emit(state.copyWith(selectedApplication: application, failure: null));
  }

  /// Tek seferlik başarı/hata ve senkron bilgisi bayraklarını temizler.
  void clearTransientStatus() {
    emit(
      state.copyWith(
        actionSuccess: null,
        failure: null,
        lastSyncedFullName: null,
        lastSyncedPhone: null,
      ),
    );
  }

  /// Oturum değiştiğinde başvuru önbelleğini sıfırlar.
  void reset() => emit(const ApplicationsState());

  List<JobApplication> _prependUnique(
    List<JobApplication> list,
    JobApplication item,
  ) {
    final filtered = list.where((existing) => existing.id != item.id);
    return List.unmodifiable([item, ...filtered]);
  }

  List<JobApplication> _mergeUniqueById(
    List<JobApplication> existing,
    List<JobApplication> incoming,
  ) {
    final seenIds = existing.map((item) => item.id).toSet();
    final merged = List<JobApplication>.from(existing);
    for (final item in incoming) {
      if (seenIds.add(item.id)) {
        merged.add(item);
      }
    }
    return List.unmodifiable(merged);
  }
}
