import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/strings.dart';
import '../../../../core/errors/failures.dart';
import '../models/job_posting.dart';
import '../models/job_status.dart';
import '../models/job_type.dart';
import 'jobs_repository.dart';

/// [JobsRepository] arayüzünün Cloud Firestore implementasyonu.
///
/// Spark kota kurallarına uygun olarak yalnızca `get()` ve `limit(15)` +
/// `startAfterDocument` sayfalama kullanır; `snapshots()` kullanmaz.
class FirestoreJobsRepository implements JobsRepository {
  FirestoreJobsRepository({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _jobsRef =>
      _firestore.collection('jobs');

  @override
  Future<JobPosting> createJob({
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
      throw ValidationFailure(validationError);
    }

    final docRef = _jobsRef.doc();
    final now = DateTime.now();
    final trimmedProfession = profession.trim();
    final trimmedSubProfession = subProfession.trim();
    final job = JobPosting(
      id: docRef.id,
      ownerUid: ownerUid.trim(),
      title: title.trim(),
      subtitle: subtitle.trim(),
      description: description.trim(),
      salaryRange: salaryRange.trim(),
      profession: trimmedProfession,
      subProfession: trimmedSubProfession,
      tags: JobPosting.buildTags(trimmedProfession, trimmedSubProfession),
      jobType: jobType,
      status: JobStatus.open,
      createdAt: now,
      updatedAt: now,
    );

    final payload = job.toMap()..remove('id');
    await docRef.set(payload);
    return job;
  }

  @override
  Future<JobPosting> updateJob({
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
      throw const ValidationFailure(AppStrings.editJobCategoryLockedNote);
    }

    final validationError = JobPosting.validateUpdate(
      title: title,
      description: description,
    );
    if (validationError != null) {
      throw ValidationFailure(validationError);
    }

    final now = DateTime.now();
    final trimmedTitle = title.trim();
    final trimmedSubtitle = subtitle.trim();
    final trimmedDescription = description.trim();
    final trimmedSalary = salaryRange.trim();

    await _jobsRef.doc(currentJob.id).update({
      'title': trimmedTitle,
      'subtitle': trimmedSubtitle,
      'description': trimmedDescription,
      'salaryRange': trimmedSalary,
      'updatedAt': now,
    });

    return currentJob.copyWithEditable(
      title: trimmedTitle,
      subtitle: trimmedSubtitle,
      description: trimmedDescription,
      salaryRange: trimmedSalary,
      updatedAt: now,
    );
  }

  @override
  Future<void> setJobStatus(String jobId, JobStatus status) async {
    if (jobId.trim().isEmpty) {
      throw const ValidationFailure(AppStrings.errorNotFound);
    }

    await _jobsRef.doc(jobId.trim()).update({
      'status': status.value,
      'updatedAt': DateTime.now(),
    });
  }

  @override
  Future<JobsPage> fetchFeed({
    required List<String> interestKeys,
    Object? lastDoc,
    int limit = JobsRepository.defaultPageSize,
  }) async {
    final cleanedKeys = interestKeys
        .map((key) => key.trim())
        .where((key) => key.isNotEmpty)
        .toSet()
        .take(30)
        .toList(growable: false);

    if (cleanedKeys.isEmpty) {
      return (
        items: const <JobPosting>[],
        lastDoc: null,
        hasMore: false,
      );
    }

    final query = _jobsRef
        .where('tags', arrayContainsAny: cleanedKeys)
        .where('status', isEqualTo: JobStatus.open.value)
        .orderBy('createdAt', descending: true);

    return _runPagedQuery(query, lastDoc: lastDoc, limit: limit);
  }

  @override
  Future<JobsPage> fetchEmployerJobs({
    required String ownerUid,
    JobType? jobType,
    Object? lastDoc,
    int limit = JobsRepository.defaultPageSize,
  }) async {
    final trimmedOwner = ownerUid.trim();
    if (trimmedOwner.isEmpty) {
      return (
        items: const <JobPosting>[],
        lastDoc: null,
        hasMore: false,
      );
    }

    Query<Map<String, dynamic>> query = _jobsRef.where(
      'ownerUid',
      isEqualTo: trimmedOwner,
    );
    if (jobType != null) {
      query = query.where('jobType', isEqualTo: jobType.value);
    }
    query = query.orderBy('createdAt', descending: true);

    return _runPagedQuery(query, lastDoc: lastDoc, limit: limit);
  }

  @override
  Future<JobPosting?> getJobById(String jobId) async {
    final trimmedId = jobId.trim();
    if (trimmedId.isEmpty) return null;
    final doc = await _jobsRef.doc(trimmedId).get();
    if (!doc.exists || doc.data() == null) return null;
    return JobPosting.fromMap(doc.data()!, id: doc.id);
  }

  Future<JobsPage> _runPagedQuery(
    Query<Map<String, dynamic>> baseQuery, {
    required Object? lastDoc,
    required int limit,
  }) async {
    final effectiveLimit =
        limit <= 0 ? JobsRepository.defaultPageSize : limit;
    var query = baseQuery;
    if (lastDoc is DocumentSnapshot<Map<String, dynamic>>) {
      query = query.startAfterDocument(lastDoc);
    }

    final snapshot = await query.limit(effectiveLimit).get();
    final docs = snapshot.docs;
    final items = docs
        .map((doc) => JobPosting.fromMap(doc.data(), id: doc.id))
        .toList(growable: false);

    return (
      items: items,
      lastDoc: docs.isNotEmpty ? docs.last : lastDoc,
      hasMore: docs.length == effectiveLimit,
    );
  }
}
