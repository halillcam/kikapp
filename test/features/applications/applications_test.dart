import 'package:flutter_test/flutter_test.dart';
import 'package:kikapp/core/constants/strings.dart';
import 'package:kikapp/core/errors/failures.dart';
import 'package:kikapp/core/utils/validators.dart';
import 'package:kikapp/features/applications/cubit/applications_cubit.dart';
import 'package:kikapp/features/applications/cubit/applications_state.dart';
import 'package:kikapp/features/applications/data/models/applicant_snapshot.dart';
import 'package:kikapp/features/applications/data/models/application_job_type.dart';
import 'package:kikapp/features/applications/data/models/application_status.dart';
import 'package:kikapp/features/applications/data/models/job_application.dart';
import 'package:kikapp/features/applications/data/repositories/applications_repository.dart';
import 'package:kikapp/features/auth/data/models/app_user.dart';
import 'package:kikapp/features/auth/data/models/user_role.dart';
import 'package:kikapp/features/cv/data/models/user_cv.dart';
import 'package:kikapp/features/cv/data/models/work_experience.dart';
import 'package:kikapp/features/notifications/data/models/app_notification.dart';

class _FakeApplicationsRepository implements ApplicationsRepository {
  final Map<String, UserCv> cvs = {};
  final Map<String, AppUser> users = {};
  final List<JobApplication> applications = [];
  final List<AppNotification> notifications = [];
  int getAppliedJobIdsCalls = 0;
  int applyNormalCalls = 0;
  int applyDailyCalls = 0;

  @override
  Future<JobApplication> applyToNormalJob({
    required String jobId,
    required String applicantUid,
    required String employerUid,
    required String jobTitle,
    required DateTime shareConsentAt,
    String? fallbackApplicantName,
  }) async {
    applyNormalCalls += 1;
    final cv = cvs[applicantUid];
    if (cv == null) {
      throw const ValidationFailure(
        AppStrings.cvRequiredDialogBody,
        code: 'cv-required',
      );
    }

    final appId = JobApplication.buildId(jobId, applicantUid);
    if (applications.any((a) => a.id == appId)) {
      throw const ValidationFailure(
        AppStrings.alreadyAppliedBadge,
        code: 'already-applied',
      );
    }

    final app = JobApplication(
      id: appId,
      jobId: jobId,
      jobType: ApplicationJobType.normal,
      applicantUid: applicantUid,
      employerUid: employerUid,
      jobTitle: jobTitle,
      applicantName: cv.fullName,
      cvSnapshot: cv.toSnapshotMap(),
      status: ApplicationStatus.pending,
      createdAt: DateTime.utc(2026, 11, 30, 12),
      shareConsentAt: shareConsentAt,
    );
    applications.insert(0, app);
    notifications.add(
      AppNotification(
        id: 'n_${notifications.length + 1}',
        toUid: employerUid,
        title: 'Yeni Başvuru',
        subtitle: jobTitle,
        message: '${cv.fullName} ilanınıza başvurdu.',
        createdAt: app.createdAt,
        read: false,
      ),
    );
    return app;
  }

  @override
  Future<JobApplication> applyToDailyJob({
    required String jobId,
    required String applicantUid,
    required String employerUid,
    required String jobTitle,
    required String fullName,
    required String phone,
    List<String> professions = const [],
    required DateTime shareConsentAt,
  }) async {
    applyDailyCalls += 1;
    final normalizedPhone = AppValidators.normalizeTurkishPhone(phone);
    final trimmedName = fullName.trim();
    final appId = JobApplication.buildId(jobId, applicantUid);
    if (applications.any((a) => a.id == appId)) {
      throw const ValidationFailure(
        AppStrings.alreadyAppliedBadge,
        code: 'already-applied',
      );
    }

    final user = users[applicantUid];
    if (user != null) {
      users[applicantUid] = user.copyWith(
        fullName: trimmedName,
        phone: normalizedPhone,
      );
    }

    final existingCv = cvs[applicantUid];
    if (existingCv != null) {
      final parts = UserCv.splitFullName(trimmedName);
      cvs[applicantUid] = existingCv.copyWith(
        ad: parts.ad,
        soyad: parts.soyad,
        telefon: normalizedPhone,
      );
    }

    final app = JobApplication(
      id: appId,
      jobId: jobId,
      jobType: ApplicationJobType.daily,
      applicantUid: applicantUid,
      employerUid: employerUid,
      jobTitle: jobTitle,
      applicantName: trimmedName,
      applicantSnapshot: ApplicantSnapshot(
        fullName: trimmedName,
        phone: normalizedPhone,
        professions: professions.isNotEmpty
            ? professions
            : (user?.professions ?? const []),
      ),
      status: ApplicationStatus.pending,
      createdAt: DateTime.utc(2026, 11, 30, 12),
      shareConsentAt: shareConsentAt,
    );
    applications.insert(0, app);
    notifications.add(
      AppNotification(
        id: 'n_${notifications.length + 1}',
        toUid: employerUid,
        title: 'Yeni Günlük İş Başvurusu',
        subtitle: jobTitle,
        message: '$trimmedName günlük iş ilanınıza başvurdu.',
        createdAt: app.createdAt,
        read: false,
      ),
    );
    return app;
  }

  @override
  Future<Set<String>> getAppliedJobIds(String applicantUid) async {
    getAppliedJobIdsCalls += 1;
    return applications
        .where((a) => a.applicantUid == applicantUid)
        .map((a) => a.jobId)
        .toSet();
  }

  @override
  Future<ApplicationsPage> fetchMyApplications({
    required String applicantUid,
    Object? lastDoc,
    int limit = ApplicationsRepository.defaultPageSize,
  }) async {
    final filtered = applications
        .where((a) => a.applicantUid == applicantUid)
        .toList(growable: false);
    final start = lastDoc is int ? lastDoc : 0;
    final pageItems = filtered.skip(start).take(limit).toList(growable: false);
    final nextCursor = start + pageItems.length;
    return (
      items: pageItems,
      lastDoc: nextCursor,
      hasMore: pageItems.length == limit && nextCursor < filtered.length,
    );
  }

  @override
  Future<ApplicationsPage> fetchJobApplicants({
    required String employerUid,
    required String jobId,
    ApplicationStatus? status,
    Object? lastDoc,
    int limit = ApplicationsRepository.defaultPageSize,
  }) async {
    final filtered = applications
        .where(
          (a) =>
              a.employerUid == employerUid &&
              a.jobId == jobId &&
              (status == null || a.status == status),
        )
        .toList(growable: false);
    final start = lastDoc is int ? lastDoc : 0;
    final pageItems = filtered.skip(start).take(limit).toList(growable: false);
    final nextCursor = start + pageItems.length;
    return (
      items: pageItems,
      lastDoc: nextCursor,
      hasMore: pageItems.length == limit && nextCursor < filtered.length,
    );
  }

  @override
  Future<int> countJobApplicants({
    required String employerUid,
    required String jobId,
  }) async {
    return applications
        .where((a) => a.employerUid == employerUid && a.jobId == jobId)
        .length;
  }

  @override
  Future<JobApplication> respondToApplication({
    required String appId,
    required ApplicationStatus status,
    required String employerMessage,
  }) async {
    final index = applications.indexWhere((a) => a.id == appId);
    if (index == -1) {
      throw const NotFoundFailure(AppStrings.errorNotFound);
    }
    final existing = applications[index];
    final updated = existing.copyWith(
      status: status,
      employerMessage: employerMessage.trim(),
      respondedAt: DateTime.utc(2026, 11, 30, 14),
    );
    applications[index] = updated;
    notifications.add(
      AppNotification(
        id: 'n_${notifications.length + 1}',
        toUid: existing.applicantUid,
        title: status == ApplicationStatus.approved
            ? 'Başvurunuz Onaylandı'
            : 'Başvurunuz Reddedildi',
        subtitle: existing.jobTitle,
        message: employerMessage.trim(),
        createdAt: updated.respondedAt,
        read: false,
      ),
    );
    return updated;
  }
}

void main() {
  group('JobApplication & ApplicantSnapshot models', () {
    test('serializes normal & daily applications and parses cvSnapshot', () {
      const cv = UserCv(
        uid: 'js1',
        ad: 'Ali',
        soyad: 'Kaya',
        telefon: '05321234567',
        mail: 'ali@example.com',
        son3Is: [
          WorkExperience(
            profession: 'yazilim_gelistirici',
            company: 'KİK',
          ),
        ],
      );

      final normalApp = JobApplication(
        id: JobApplication.buildId('j1', 'js1'),
        jobId: 'j1',
        jobType: ApplicationJobType.normal,
        applicantUid: 'js1',
        employerUid: 'emp1',
        jobTitle: 'Mobil Geliştirici',
        applicantName: 'Ali Kaya',
        cvSnapshot: cv.toSnapshotMap(),
        status: ApplicationStatus.pending,
        createdAt: DateTime.utc(2026, 11, 30, 10),
        shareConsentAt: DateTime.utc(2026, 11, 30, 10),
      );

      expect(normalApp.id, 'j1_js1');
      final roundTripNormal =
          JobApplication.fromMap(normalApp.toMap(), id: 'j1_js1');
      expect(roundTripNormal.parsedCvSnapshot?.fullName, 'Ali Kaya');
      expect(roundTripNormal.parsedCvSnapshot?.son3Is, hasLength(1));

      final dailyApp = JobApplication(
        id: 'd1_js1',
        jobId: 'd1',
        jobType: ApplicationJobType.daily,
        applicantUid: 'js1',
        employerUid: 'emp1',
        jobTitle: 'Günlük Kurye',
        applicantName: 'Ali Kaya',
        applicantSnapshot: const ApplicantSnapshot(
          fullName: 'Ali Kaya',
          phone: '05321234567',
          professions: ['kurye_lojistik'],
        ),
        status: ApplicationStatus.approved,
        employerMessage: 'Yarın 09:00 da bekleriz.',
        createdAt: DateTime.utc(2026, 11, 30, 10),
        shareConsentAt: DateTime.utc(2026, 11, 30, 10),
        respondedAt: DateTime.utc(2026, 11, 30, 11),
      );

      final roundTripDaily =
          JobApplication.fromMap(dailyApp.toMap(), id: 'd1_js1');
      expect(roundTripDaily, equals(dailyApp));
    });
  });

  group('ApplicationsCubit', () {
    late _FakeApplicationsRepository repo;
    late ApplicationsCubit cubit;

    setUp(() {
      repo = _FakeApplicationsRepository();
      cubit = ApplicationsCubit(applicationsRepository: repo);
    });

    tearDown(() => cubit.close());

    test('enforces CV & consent on normal apply and caches appliedJobIds against double apply',
        () async {
      // CV yokken başvuru engellenir.
      final missingCvOk = await cubit.applyToNormalJob(
        jobId: 'j1',
        applicantUid: 'js1',
        employerUid: 'emp1',
        jobTitle: 'Barista',
        shareConsentAccepted: true,
      );
      expect(missingCvOk, isFalse);
      expect(cubit.state.failure?.code, 'cv-required');

      // CV eklendi ama onay verilmedi -> engellenir.
      repo.cvs['js1'] = const UserCv(
        uid: 'js1',
        ad: 'Ayşe',
        soyad: 'Demir',
        telefon: '05321112233',
        mail: 'ayse@example.com',
      );
      final noConsentOk = await cubit.applyToNormalJob(
        jobId: 'j1',
        applicantUid: 'js1',
        employerUid: 'emp1',
        jobTitle: 'Barista',
        shareConsentAccepted: false,
      );
      expect(noConsentOk, isFalse);
      expect(cubit.state.failure, isA<ValidationFailure>());

      // Geçerli başvuru -> bildirim yazar ve appliedJobIds cache'ler.
      final ok = await cubit.applyToNormalJob(
        jobId: 'j1',
        applicantUid: 'js1',
        employerUid: 'emp1',
        jobTitle: 'Barista',
        shareConsentAccepted: true,
      );
      expect(ok, isTrue);
      expect(cubit.state.hasApplied('j1'), isTrue);
      expect(cubit.state.actionSuccess, ApplicationsActionSuccess.normalApplied);
      expect(repo.notifications, hasLength(1));
      expect(repo.notifications.first.toUid, 'emp1');

      // Çift başvuru bellek önbelleğinden yakalanır, repo çağrılmaz.
      final prevCalls = repo.applyNormalCalls;
      final duplicateOk = await cubit.applyToNormalJob(
        jobId: 'j1',
        applicantUid: 'js1',
        employerUid: 'emp1',
        jobTitle: 'Barista',
        shareConsentAccepted: true,
      );
      expect(duplicateOk, isFalse);
      expect(cubit.state.failure?.code, 'already-applied');
      expect(repo.applyNormalCalls, prevCalls);
    });

    test('checks missing fullName/phone and syncs user & CV on daily job apply',
        () async {
      final check = cubit.checkDailyApplicantInfo(
        fullName: 'TekKelime',
        phone: null,
      );
      expect(check.needsFullName, isTrue);
      expect(check.needsPhone, isTrue);
      expect(check.isComplete, isFalse);

      final completeCheck = cubit.checkDailyApplicantInfo(
        fullName: 'Mehmet Yılmaz',
        phone: '0532 555 44 33',
      );
      expect(completeCheck.isComplete, isTrue);

      repo.users['js2'] = const AppUser(
        uid: 'js2',
        role: UserRole.jobSeeker,
        fullName: '',
        email: 'mehmet@example.com',
        phone: null,
        professions: ['kurye_lojistik'],
      );
      repo.cvs['js2'] = const UserCv(
        uid: 'js2',
        ad: '',
        soyad: '',
        telefon: '',
        mail: 'mehmet@example.com',
      );

      final ok = await cubit.applyToDailyJob(
        jobId: 'd1',
        applicantUid: 'js2',
        employerUid: 'emp1',
        jobTitle: 'Günlük Kurye',
        fullName: 'Mehmet Yılmaz',
        phone: '+90 532 555 44 33',
        shareConsentAccepted: true,
      );
      expect(ok, isTrue);
      expect(cubit.state.hasApplied('d1'), isTrue);
      expect(cubit.state.lastSyncedFullName, 'Mehmet Yılmaz');
      expect(cubit.state.lastSyncedPhone, '05325554433');
      expect(repo.users['js2']?.fullName, 'Mehmet Yılmaz');
      expect(repo.users['js2']?.phone, '05325554433');
      expect(repo.cvs['js2']?.ad, 'Mehmet');
      expect(repo.cvs['js2']?.soyad, 'Yılmaz');
      expect(repo.cvs['js2']?.telefon, '05325554433');
      expect(repo.notifications.last.toUid, 'emp1');
    });

    test('tracks applicants, mandatory feedback and hasPendingApplicants for employer',
        () async {
      repo.applications.addAll([
        JobApplication(
          id: 'j1_u1',
          jobId: 'j1',
          jobType: ApplicationJobType.normal,
          applicantUid: 'u1',
          employerUid: 'emp1',
          jobTitle: 'Garson',
          applicantName: 'Ali Veli',
          status: ApplicationStatus.pending,
          createdAt: DateTime.utc(2026, 11, 30, 10),
        ),
        JobApplication(
          id: 'j1_u2',
          jobId: 'j1',
          jobType: ApplicationJobType.normal,
          applicantUid: 'u2',
          employerUid: 'emp1',
          jobTitle: 'Garson',
          applicantName: 'Zeynep Can',
          status: ApplicationStatus.pending,
          createdAt: DateTime.utc(2026, 11, 30, 11),
        ),
      ]);

      final count = await cubit.loadApplicantCount(
        employerUid: 'emp1',
        jobId: 'j1',
      );
      expect(count, 2);
      expect(cubit.state.applicantCountFor('j1'), 2);

      await cubit.loadJobApplicants(employerUid: 'emp1', jobId: 'j1');
      expect(cubit.state.jobApplicants, hasLength(2));
      expect(cubit.state.hasPendingApplicants, isTrue);

      // Boş geri bildirim reddedilir.
      final emptyMsgOk = await cubit.respondToApplication(
        appId: 'j1_u1',
        status: ApplicationStatus.approved,
        employerMessage: '   ',
      );
      expect(emptyMsgOk, isFalse);
      expect(cubit.state.failure, isA<ValidationFailure>());

      // İlk başvuru onaylanır -> hala 1 pending kaldığı için true.
      final firstOk = await cubit.respondToApplication(
        appId: 'j1_u1',
        status: ApplicationStatus.approved,
        employerMessage: 'Görüşmeye davet edildiniz.',
      );
      expect(firstOk, isTrue);
      expect(cubit.state.hasPendingApplicants, isTrue);
      expect(repo.notifications.last.toUid, 'u1');

      // İkinci başvuru reddedilir -> artık tümü yanıtlandı.
      final secondOk = await cubit.respondToApplication(
        appId: 'j1_u2',
        status: ApplicationStatus.rejected,
        employerMessage: 'Pozisyon doldu.',
      );
      expect(secondOk, isTrue);
      expect(cubit.state.hasPendingApplicants, isFalse);
      expect(repo.notifications.last.toUid, 'u2');
    });
  });
}
