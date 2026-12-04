import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/strings.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/validators.dart';
import '../../../cv/data/models/user_cv.dart';
import '../models/applicant_snapshot.dart';
import '../models/application_job_type.dart';
import '../models/application_status.dart';
import '../models/job_application.dart';
import 'applications_repository.dart';

/// [ApplicationsRepository] arayüzünün Cloud Firestore implementasyonu.
///
/// Spark kota kurallarına uygun olarak `get()`, `count().get()` ve
/// `limit(15)` + `startAfterDocument` kullanır; başvuru oluşturma ve
/// onay/red yanıtlarında iş verene/iş arayana bildirimleri aynı atomik
/// `WriteBatch` içinde yazar.
class FirestoreApplicationsRepository implements ApplicationsRepository {
  FirestoreApplicationsRepository({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _applicationsRef =>
      _firestore.collection('applications');

  CollectionReference<Map<String, dynamic>> get _notificationsRef =>
      _firestore.collection('notifications');

  CollectionReference<Map<String, dynamic>> get _cvsRef =>
      _firestore.collection('cvs');

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _firestore.collection('users');

  @override
  Future<JobApplication> applyToNormalJob({
    required String jobId,
    required String applicantUid,
    required String employerUid,
    required String jobTitle,
    required DateTime shareConsentAt,
    String? fallbackApplicantName,
  }) async {
    final trimmedJobId = jobId.trim();
    final trimmedApplicant = applicantUid.trim();
    final trimmedEmployer = employerUid.trim();
    final trimmedTitle = jobTitle.trim();

    _validateCommonApplyParams(
      jobId: trimmedJobId,
      applicantUid: trimmedApplicant,
      employerUid: trimmedEmployer,
      jobTitle: trimmedTitle,
    );

    final cvDoc = await _cvsRef.doc(trimmedApplicant).get();
    if (!cvDoc.exists || cvDoc.data() == null) {
      throw const ValidationFailure(
        AppStrings.cvRequiredDialogBody,
        code: 'cv-required',
      );
    }

    final appId = JobApplication.buildId(trimmedJobId, trimmedApplicant);
    final existingApp = await _applicationsRef.doc(appId).get();
    if (existingApp.exists) {
      throw const ValidationFailure(
        AppStrings.alreadyAppliedBadge,
        code: 'already-applied',
      );
    }

    final userCv = UserCv.fromMap(cvDoc.data()!, uid: cvDoc.id);
    final applicantName = userCv.fullName.isNotEmpty
        ? userCv.fullName
        : (fallbackApplicantName ?? '').trim();
    final now = DateTime.now();

    final application = JobApplication(
      id: appId,
      jobId: trimmedJobId,
      jobType: ApplicationJobType.normal,
      applicantUid: trimmedApplicant,
      employerUid: trimmedEmployer,
      jobTitle: trimmedTitle,
      applicantName: applicantName,
      cvSnapshot: userCv.toSnapshotMap(),
      applicantSnapshot: null,
      status: ApplicationStatus.pending,
      employerMessage: null,
      createdAt: now,
      shareConsentAt: shareConsentAt,
      respondedAt: null,
    );

    final batch = _firestore.batch();
    final appPayload = application.toMap()..remove('id');
    batch.set(_applicationsRef.doc(appId), appPayload);

    _queueNotification(
      batch: batch,
      toUid: trimmedEmployer,
      title: 'Yeni Başvuru',
      subtitle: trimmedTitle,
      message: applicantName.isEmpty
          ? 'İlanınıza yeni bir başvuru geldi.'
          : '$applicantName ilanınıza başvurdu.',
      createdAt: now,
    );

    await batch.commit();
    return application;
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
    final trimmedJobId = jobId.trim();
    final trimmedApplicant = applicantUid.trim();
    final trimmedEmployer = employerUid.trim();
    final trimmedTitle = jobTitle.trim();

    _validateCommonApplyParams(
      jobId: trimmedJobId,
      applicantUid: trimmedApplicant,
      employerUid: trimmedEmployer,
      jobTitle: trimmedTitle,
    );

    final nameError = AppValidators.validateFullName(fullName);
    if (nameError != null) {
      throw ValidationFailure(nameError);
    }
    final normalizedPhone = AppValidators.normalizeTurkishPhone(phone);
    final phoneError = AppValidators.validateTurkishPhone(normalizedPhone);
    if (phoneError != null) {
      throw ValidationFailure(phoneError);
    }

    final appId = JobApplication.buildId(trimmedJobId, trimmedApplicant);
    final existingApp = await _applicationsRef.doc(appId).get();
    if (existingApp.exists) {
      throw const ValidationFailure(
        AppStrings.alreadyAppliedBadge,
        code: 'already-applied',
      );
    }

    final trimmedName = fullName.trim();
    final now = DateTime.now();

    final userDoc = await _usersRef.doc(trimmedApplicant).get();
    final cvDoc = await _cvsRef.doc(trimmedApplicant).get();

    var resolvedProfessions = professions
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList(growable: false);

    final batch = _firestore.batch();

    if (userDoc.exists && userDoc.data() != null) {
      final userData = userDoc.data()!;
      final existingName = (userData['fullName'] as String? ?? '').trim();
      final existingPhone = (userData['phone'] as String? ?? '').trim();

      if (resolvedProfessions.isEmpty && userData['professions'] is List) {
        resolvedProfessions = (userData['professions'] as List)
            .whereType<String>()
            .map((p) => p.trim())
            .where((p) => p.isNotEmpty)
            .toList(growable: false);
      }

      if (existingName != trimmedName || existingPhone != normalizedPhone) {
        batch.update(_usersRef.doc(trimmedApplicant), {
          'fullName': trimmedName,
          'phone': normalizedPhone,
          'updatedAt': now,
        });
      }
    }

    if (cvDoc.exists && cvDoc.data() != null) {
      final existingCv = UserCv.fromMap(cvDoc.data()!, uid: cvDoc.id);
      if (existingCv.fullName != trimmedName ||
          existingCv.telefon != normalizedPhone) {
        final nameParts = UserCv.splitFullName(trimmedName);
        batch.update(_cvsRef.doc(trimmedApplicant), {
          'ad': nameParts.ad,
          'soyad': nameParts.soyad,
          'telefon': normalizedPhone,
          'updatedAt': now,
        });
      }
    }

    final snapshot = ApplicantSnapshot(
      fullName: trimmedName,
      phone: normalizedPhone,
      professions: List.unmodifiable(resolvedProfessions),
    );

    final application = JobApplication(
      id: appId,
      jobId: trimmedJobId,
      jobType: ApplicationJobType.daily,
      applicantUid: trimmedApplicant,
      employerUid: trimmedEmployer,
      jobTitle: trimmedTitle,
      applicantName: trimmedName,
      cvSnapshot: null,
      applicantSnapshot: snapshot,
      status: ApplicationStatus.pending,
      employerMessage: null,
      createdAt: now,
      shareConsentAt: shareConsentAt,
      respondedAt: null,
    );

    final appPayload = application.toMap()..remove('id');
    batch.set(_applicationsRef.doc(appId), appPayload);

    _queueNotification(
      batch: batch,
      toUid: trimmedEmployer,
      title: 'Yeni Günlük İş Başvurusu',
      subtitle: trimmedTitle,
      message: '$trimmedName günlük iş ilanınıza başvurdu.',
      createdAt: now,
    );

    await batch.commit();
    return application;
  }

  @override
  Future<Set<String>> getAppliedJobIds(String applicantUid) async {
    final trimmedUid = applicantUid.trim();
    if (trimmedUid.isEmpty) return const <String>{};

    final snapshot = await _applicationsRef
        .where('applicantUid', isEqualTo: trimmedUid)
        .orderBy('createdAt', descending: true)
        .limit(100)
        .get();

    final ids = <String>{};
    for (final doc in snapshot.docs) {
      final jobId = (doc.data()['jobId'] as String? ?? '').trim();
      if (jobId.isNotEmpty) {
        ids.add(jobId);
      }
    }
    return Set.unmodifiable(ids);
  }

  @override
  Future<ApplicationsPage> fetchMyApplications({
    required String applicantUid,
    Object? lastDoc,
    int limit = ApplicationsRepository.defaultPageSize,
  }) {
    final trimmedUid = applicantUid.trim();
    if (trimmedUid.isEmpty) {
      return Future.value((
        items: const <JobApplication>[],
        lastDoc: null,
        hasMore: false,
      ));
    }

    final query = _applicationsRef
        .where('applicantUid', isEqualTo: trimmedUid)
        .orderBy('createdAt', descending: true);

    return _runPagedQuery(query, lastDoc: lastDoc, limit: limit);
  }

  @override
  Future<ApplicationsPage> fetchJobApplicants({
    required String employerUid,
    required String jobId,
    ApplicationStatus? status,
    Object? lastDoc,
    int limit = ApplicationsRepository.defaultPageSize,
  }) {
    final trimmedEmployer = employerUid.trim();
    final trimmedJobId = jobId.trim();
    if (trimmedEmployer.isEmpty || trimmedJobId.isEmpty) {
      return Future.value((
        items: const <JobApplication>[],
        lastDoc: null,
        hasMore: false,
      ));
    }

    Query<Map<String, dynamic>> query = _applicationsRef
        .where('employerUid', isEqualTo: trimmedEmployer)
        .where('jobId', isEqualTo: trimmedJobId);

    if (status != null) {
      query = query.where('status', isEqualTo: status.value);
    }

    query = query.orderBy('createdAt', descending: true);
    return _runPagedQuery(query, lastDoc: lastDoc, limit: limit);
  }

  @override
  Future<int> countJobApplicants({
    required String employerUid,
    required String jobId,
  }) async {
    final trimmedEmployer = employerUid.trim();
    final trimmedJobId = jobId.trim();
    if (trimmedEmployer.isEmpty || trimmedJobId.isEmpty) return 0;

    final aggregate = await _applicationsRef
        .where('employerUid', isEqualTo: trimmedEmployer)
        .where('jobId', isEqualTo: trimmedJobId)
        .count()
        .get();

    return aggregate.count ?? 0;
  }

  @override
  Future<JobApplication> respondToApplication({
    required String appId,
    required ApplicationStatus status,
    required String employerMessage,
  }) async {
    if (status == ApplicationStatus.pending) {
      throw const ValidationFailure(
        'Başvuru yanıtı yalnızca Onay veya Red olabilir.',
      );
    }

    final messageError = AppValidators.validateRequired(
      employerMessage,
      fieldName: AppStrings.employerFeedbackLabel,
    );
    if (messageError != null) {
      throw ValidationFailure(messageError);
    }

    final trimmedAppId = appId.trim();
    if (trimmedAppId.isEmpty) {
      throw const NotFoundFailure(AppStrings.errorNotFound);
    }

    final doc = await _applicationsRef.doc(trimmedAppId).get();
    if (!doc.exists || doc.data() == null) {
      throw const NotFoundFailure(AppStrings.errorNotFound);
    }

    final existing = JobApplication.fromMap(doc.data()!, id: doc.id);
    final trimmedMessage = employerMessage.trim();
    final now = DateTime.now();

    final batch = _firestore.batch();
    batch.update(_applicationsRef.doc(trimmedAppId), {
      'status': status.value,
      'employerMessage': trimmedMessage,
      'respondedAt': now,
    });

    final title = status == ApplicationStatus.approved
        ? 'Başvurunuz Onaylandı'
        : 'Başvurunuz Reddedildi';

    _queueNotification(
      batch: batch,
      toUid: existing.applicantUid,
      title: title,
      subtitle: existing.jobTitle,
      message: trimmedMessage,
      createdAt: now,
    );

    await batch.commit();

    return existing.copyWith(
      status: status,
      employerMessage: trimmedMessage,
      respondedAt: now,
    );
  }

  void _validateCommonApplyParams({
    required String jobId,
    required String applicantUid,
    required String employerUid,
    required String jobTitle,
  }) {
    if (jobId.isEmpty || jobTitle.isEmpty) {
      throw const ValidationFailure(AppStrings.errorNotFound);
    }
    if (applicantUid.isEmpty) {
      throw const AuthFailure(AppStrings.errorUnauthenticated);
    }
    if (employerUid.isEmpty) {
      throw const ValidationFailure(AppStrings.errorGeneric);
    }
    if (applicantUid == employerUid) {
      throw const PermissionFailure(AppStrings.errorPermissionDenied);
    }
  }

  void _queueNotification({
    required WriteBatch batch,
    required String toUid,
    required String title,
    required String subtitle,
    required String message,
    required DateTime createdAt,
  }) {
    final notifRef = _notificationsRef.doc();
    batch.set(notifRef, {
      'toUid': toUid,
      'title': title,
      'subtitle': subtitle,
      'message': message,
      'createdAt': createdAt,
      'read': false,
    });
  }

  Future<ApplicationsPage> _runPagedQuery(
    Query<Map<String, dynamic>> baseQuery, {
    required Object? lastDoc,
    required int limit,
  }) async {
    final effectiveLimit =
        limit <= 0 ? ApplicationsRepository.defaultPageSize : limit;
    var query = baseQuery;
    if (lastDoc is DocumentSnapshot<Map<String, dynamic>>) {
      query = query.startAfterDocument(lastDoc);
    }

    final snapshot = await query.limit(effectiveLimit).get();
    final docs = snapshot.docs;
    final items = docs
        .map((doc) => JobApplication.fromMap(doc.data(), id: doc.id))
        .toList(growable: false);

    return (
      items: items,
      lastDoc: docs.isNotEmpty ? docs.last : lastDoc,
      hasMore: docs.length == effectiveLimit,
    );
  }
}
