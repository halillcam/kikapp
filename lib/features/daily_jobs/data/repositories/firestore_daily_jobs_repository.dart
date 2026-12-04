import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/strings.dart';
import '../../../../core/errors/failures.dart';
import '../../../jobs/data/models/job_status.dart';
import '../models/daily_job.dart';
import 'daily_jobs_repository.dart';

/// [DailyJobsRepository] arayüzünün Cloud Firestore implementasyonu.
///
/// Spark kota kuralları gereği `snapshots()` kullanmaz; tüm listelerde
/// `get()` + `limit(15)` + `startAfterDocument` sayfalama uygular.
class FirestoreDailyJobsRepository implements DailyJobsRepository {
  FirestoreDailyJobsRepository({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _dailyJobsRef =>
      _firestore.collection('dailyJobs');

  @override
  Future<DailyJob> createDailyJob({
    required String ownerUid,
    required String title,
    required String profession,
    required String subProfession,
    required double dailyBudget,
    String location = '',
    String timeRange = '',
    List<String> requirements = const [],
    bool requiresSkills = false,
    String requiredSkills = '',
  }) async {
    final validationError = DailyJob.validateCreate(
      ownerUid: ownerUid,
      title: title,
      profession: profession,
      subProfession: subProfession,
      dailyBudget: dailyBudget,
    );
    if (validationError != null) {
      throw ValidationFailure(validationError);
    }

    final docRef = _dailyJobsRef.doc();
    final now = DateTime.now();
    final trimmedProfession = profession.trim();
    final trimmedSubProfession = subProfession.trim();
    final normalizedRequiredSkills =
        requiresSkills ? requiredSkills.trim() : '';
    final job = DailyJob(
      id: docRef.id,
      ownerUid: ownerUid.trim(),
      title: title.trim(),
      profession: trimmedProfession,
      subProfession: trimmedSubProfession,
      tags: DailyJob.buildTags(trimmedProfession, trimmedSubProfession),
      dailyBudget: dailyBudget,
      location: location.trim(),
      timeRange: timeRange.trim(),
      requirements: DailyJob.sanitizeRequirements(requirements),
      requiresSkills: requiresSkills,
      requiredSkills: normalizedRequiredSkills,
      status: JobStatus.open,
      createdAt: now,
      updatedAt: now,
    );

    final payload = job.toMap()..remove('id');
    await docRef.set(payload);
    return job;
  }

  @override
  Future<DailyJob> updateDailyJob({
    required DailyJob currentJob,
    required String title,
    required double dailyBudget,
    required String location,
    required String timeRange,
    required List<String> requirements,
    bool? requiresSkills,
    String? requiredSkills,
    String? profession,
    String? subProfession,
    List<String>? tags,
  }) async {
    if ((profession != null && profession.trim() != currentJob.profession) ||
        (subProfession != null &&
            subProfession.trim() != currentJob.subProfession) ||
        (tags != null && !DailyJob.areTagsEqual(tags, currentJob.tags))) {
      throw const ValidationFailure(AppStrings.editJobCategoryLockedNote);
    }

    final validationError = DailyJob.validateUpdate(
      title: title,
      dailyBudget: dailyBudget,
    );
    if (validationError != null) {
      throw ValidationFailure(validationError);
    }

    final now = DateTime.now();
    final trimmedTitle = title.trim();
    final trimmedLocation = location.trim();
    final trimmedTimeRange = timeRange.trim();
    final sanitizedReqs = DailyJob.sanitizeRequirements(requirements);
    final nextRequiresSkills = requiresSkills ?? currentJob.requiresSkills;
    final nextRequiredSkills = nextRequiresSkills
        ? (requiredSkills ?? currentJob.requiredSkills).trim()
        : '';

    await _dailyJobsRef.doc(currentJob.id).update({
      'title': trimmedTitle,
      'dailyBudget': dailyBudget,
      'location': trimmedLocation,
      'timeRange': trimmedTimeRange,
      'requirements': sanitizedReqs,
      'requiresSkills': nextRequiresSkills,
      'requiredSkills': nextRequiredSkills,
      'updatedAt': now,
    });

    return currentJob.copyWithEditable(
      title: trimmedTitle,
      dailyBudget: dailyBudget,
      location: trimmedLocation,
      timeRange: trimmedTimeRange,
      requirements: sanitizedReqs,
      requiresSkills: nextRequiresSkills,
      requiredSkills: nextRequiredSkills,
      updatedAt: now,
    );
  }

  @override
  Future<void> setDailyJobStatus(String jobId, JobStatus status) async {
    if (jobId.trim().isEmpty) {
      throw const ValidationFailure(AppStrings.errorNotFound);
    }

    await _dailyJobsRef.doc(jobId.trim()).update({
      'status': status.value,
      'updatedAt': DateTime.now(),
    });
  }

  @override
  Future<DailyJobsPage> fetchFeed({
    List<String>? interestKeys,
    Object? lastDoc,
    int limit = DailyJobsRepository.defaultPageSize,
  }) async {
    final cleanedKeys = (interestKeys ?? const <String>[])
        .map((key) => key.trim())
        .where((key) => key.isNotEmpty)
        .toSet()
        .take(30)
        .toList(growable: false);

    Query<Map<String, dynamic>> query = _dailyJobsRef;
    if (cleanedKeys.isNotEmpty) {
      query = query.where('tags', arrayContainsAny: cleanedKeys);
    }
    query = query
        .where('status', isEqualTo: JobStatus.open.value)
        .orderBy('createdAt', descending: true);

    return _runPagedQuery(query, lastDoc: lastDoc, limit: limit);
  }

  @override
  Future<List<DailyJob>> fetchFeedUpdates({
    List<String>? interestKeys,
    required DateTime since,
    int limit = DailyJobsRepository.defaultDeltaLimit,
  }) async {
    final cleanedKeys = (interestKeys ?? const <String>[])
        .map((key) => key.trim())
        .where((key) => key.isNotEmpty)
        .toSet()
        .take(30)
        .toList(growable: false);

    final effectiveLimit =
        limit <= 0 ? DailyJobsRepository.defaultDeltaLimit : limit;
    Query<Map<String, dynamic>> query = _dailyJobsRef;
    if (cleanedKeys.isNotEmpty) {
      query = query.where('tags', arrayContainsAny: cleanedKeys);
    }
    // Kapatılan ilanların da iş arayan cache'inden düşebilmesi için status filtresi konmaz.
    final snapshot = await query
        .where('updatedAt', isGreaterThan: Timestamp.fromDate(since))
        .orderBy('updatedAt', descending: false)
        .limit(effectiveLimit)
        .get();

    return snapshot.docs
        .map((doc) => DailyJob.fromMap(doc.data(), id: doc.id))
        .toList(growable: false);
  }

  @override
  Future<DailyJobsPage> fetchEmployerDailyJobs({
    required String ownerUid,
    Object? lastDoc,
    int limit = DailyJobsRepository.defaultPageSize,
  }) async {
    final trimmedOwner = ownerUid.trim();
    if (trimmedOwner.isEmpty) {
      return (
        items: const <DailyJob>[],
        lastDoc: null,
        hasMore: false,
      );
    }

    final query = _dailyJobsRef
        .where('ownerUid', isEqualTo: trimmedOwner)
        .orderBy('createdAt', descending: true);

    return _runPagedQuery(query, lastDoc: lastDoc, limit: limit);
  }

  @override
  Future<List<DailyJob>> fetchEmployerDailyJobUpdates({
    required String ownerUid,
    required DateTime since,
    int limit = DailyJobsRepository.defaultDeltaLimit,
  }) async {
    final trimmedOwner = ownerUid.trim();
    if (trimmedOwner.isEmpty) return const [];

    final effectiveLimit =
        limit <= 0 ? DailyJobsRepository.defaultDeltaLimit : limit;
    final snapshot = await _dailyJobsRef
        .where('ownerUid', isEqualTo: trimmedOwner)
        .where('updatedAt', isGreaterThan: Timestamp.fromDate(since))
        .orderBy('updatedAt', descending: false)
        .limit(effectiveLimit)
        .get();

    return snapshot.docs
        .map((doc) => DailyJob.fromMap(doc.data(), id: doc.id))
        .toList(growable: false);
  }

  @override
  Future<DailyJob?> getDailyJobById(String jobId) async {
    final trimmedId = jobId.trim();
    if (trimmedId.isEmpty) return null;
    final doc = await _dailyJobsRef.doc(trimmedId).get();
    if (!doc.exists || doc.data() == null) return null;
    return DailyJob.fromMap(doc.data()!, id: doc.id);
  }

  Future<DailyJobsPage> _runPagedQuery(
    Query<Map<String, dynamic>> baseQuery, {
    required Object? lastDoc,
    required int limit,
  }) async {
    final effectiveLimit =
        limit <= 0 ? DailyJobsRepository.defaultPageSize : limit;
    var query = baseQuery;
    if (lastDoc is DocumentSnapshot<Map<String, dynamic>>) {
      query = query.startAfterDocument(lastDoc);
    }

    final snapshot = await query.limit(effectiveLimit).get();
    final docs = snapshot.docs;
    final items = docs
        .map((doc) => DailyJob.fromMap(doc.data(), id: doc.id))
        .toList(growable: false);

    return (
      items: items,
      lastDoc: docs.isNotEmpty ? docs.last : lastDoc,
      hasMore: docs.length == effectiveLimit,
    );
  }
}
