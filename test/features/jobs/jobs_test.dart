import 'package:flutter_test/flutter_test.dart';
import 'package:kikapp/core/errors/failures.dart';
import 'package:kikapp/features/jobs/cubit/jobs_cubit.dart';
import 'package:kikapp/features/jobs/cubit/jobs_state.dart';
import 'package:kikapp/features/jobs/data/models/job_posting.dart';
import 'package:kikapp/features/jobs/data/models/job_status.dart';
import 'package:kikapp/features/jobs/data/models/job_type.dart';
import 'package:kikapp/features/jobs/data/repositories/jobs_repository.dart';

class _FakeJobsRepository implements JobsRepository {
  final List<JobPosting> jobs = [];
  int fetchFeedCalls = 0;
  int fetchFeedUpdatesCalls = 0;
  int fetchEmployerCalls = 0;
  int fetchEmployerUpdatesCalls = 0;
  int _nextId = 1;
  Object? errorToThrow;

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
    bool requiresSkills = false,
    String requiredSkills = '',
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    final job = JobPosting(
      id: 'job_${_nextId++}',
      ownerUid: ownerUid.trim(),
      title: title.trim(),
      subtitle: subtitle.trim(),
      description: description.trim(),
      salaryRange: salaryRange.trim(),
      profession: profession.trim(),
      subProfession: subProfession.trim(),
      tags: JobPosting.buildTags(profession, subProfession),
      jobType: jobType,
      requiresSkills: requiresSkills,
      requiredSkills: requiresSkills ? requiredSkills.trim() : '',
      status: JobStatus.open,
      createdAt: DateTime.utc(2026, 11, 30, 12, _nextId),
      updatedAt: DateTime.utc(2026, 11, 30, 12, _nextId),
    );
    jobs.insert(0, job);
    return job;
  }

  @override
  Future<JobPosting> updateJob({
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
    if (errorToThrow != null) throw errorToThrow!;
    final updated = currentJob.copyWithEditable(
      title: title.trim(),
      subtitle: subtitle.trim(),
      description: description.trim(),
      salaryRange: salaryRange.trim(),
      requiresSkills: requiresSkills,
      requiredSkills: requiredSkills,
      updatedAt: DateTime.utc(2026, 11, 30, 15, 0),
    );
    final index = jobs.indexWhere((j) => j.id == currentJob.id);
    if (index != -1) jobs[index] = updated;
    return updated;
  }

  @override
  Future<void> setJobStatus(String jobId, JobStatus status) async {
    if (errorToThrow != null) throw errorToThrow!;
    final index = jobs.indexWhere((j) => j.id == jobId);
    if (index != -1) {
      jobs[index] = jobs[index].copyWithEditable(status: status);
    }
  }

  @override
  Future<JobsPage> fetchFeed({
    required List<String> interestKeys,
    Object? lastDoc,
    int limit = JobsRepository.defaultPageSize,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    fetchFeedCalls += 1;
    if (interestKeys.isEmpty) {
      return (items: const <JobPosting>[], lastDoc: null, hasMore: false);
    }

    final filtered = jobs
        .where(
          (job) =>
              job.isOpen &&
              job.tags.any((tag) => interestKeys.contains(tag)),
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
  Future<List<JobPosting>> fetchFeedUpdates({
    required List<String> interestKeys,
    required DateTime since,
    int limit = JobsRepository.defaultDeltaLimit,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    fetchFeedUpdatesCalls += 1;
    return jobs.where((job) {
      if (!job.tags.any((tag) => interestKeys.contains(tag))) return false;
      final ts = job.updatedAt ?? job.createdAt;
      return ts != null && ts.isAfter(since);
    }).toList(growable: false);
  }

  @override
  Future<JobsPage> fetchEmployerJobs({
    required String ownerUid,
    JobType? jobType,
    Object? lastDoc,
    int limit = JobsRepository.defaultPageSize,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    fetchEmployerCalls += 1;
    final filtered = jobs
        .where(
          (job) =>
              job.ownerUid == ownerUid &&
              (jobType == null || job.jobType == jobType),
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
  Future<List<JobPosting>> fetchEmployerJobUpdates({
    required String ownerUid,
    JobType? jobType,
    required DateTime since,
    int limit = JobsRepository.defaultDeltaLimit,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    fetchEmployerUpdatesCalls += 1;
    return jobs.where((job) {
      if (job.ownerUid != ownerUid) return false;
      if (jobType != null && job.jobType != jobType) return false;
      final ts = job.updatedAt ?? job.createdAt;
      return ts != null && ts.isAfter(since);
    }).toList(growable: false);
  }

  @override
  Future<JobPosting?> getJobById(String jobId) async {
    if (errorToThrow != null) throw errorToThrow!;
    for (final job in jobs) {
      if (job.id == jobId) return job;
    }
    return null;
  }
}

void main() {
  group('JobPosting & Enums', () {
    test('round-trips via map and validates locked fields & tags', () {
      expect(JobType.fromValue('partTime'), JobType.partTime);
      expect(JobType.fromValue('fullTime'), JobType.fullTime);
      expect(() => JobType.fromValue('intern'), throwsFormatException);

      expect(JobStatus.fromValue('open'), JobStatus.open);
      expect(JobStatus.fromValue('closed'), JobStatus.closed);
      expect(() => JobStatus.fromValue('archived'), throwsFormatException);

      final job = JobPosting(
        id: 'j1',
        ownerUid: 'emp1',
        title: 'Flutter Geliştirici',
        subtitle: 'Uzaktan çalışma imkanı',
        description: 'BLoC ve Firebase bilen ekip arkadaşı.',
        salaryRange: '50.000 - 70.000 TL',
        profession: 'yazilim_gelistirici',
        subProfession: 'yazilim_gelistirici.mobil',
        tags: JobPosting.buildTags(
          'yazilim_gelistirici',
          'yazilim_gelistirici.mobil',
        ),
        jobType: JobType.fullTime,
        status: JobStatus.open,
        createdAt: DateTime.utc(2026, 11, 30, 10),
        updatedAt: DateTime.utc(2026, 11, 30, 11),
      );

      final roundTripped = JobPosting.fromMap(job.toMap(), id: 'j1');
      expect(roundTripped, equals(job));
      expect(
        job.hasSameLockedFields(
          job.copyWithEditable(title: 'Yeni Başlık'),
        ),
        isTrue,
      );
      expect(
        job.hasSameLockedFields(job.copyWith(jobType: JobType.partTime)),
        isFalse,
      );
    });
  });

  group('JobsCubit', () {
    late _FakeJobsRepository repo;
    late JobsCubit cubit;

    setUp(() {
      repo = _FakeJobsRepository();
      cubit = JobsCubit(jobsRepository: repo);
    });

    tearDown(() => cubit.close());

    test('loads feed with pagination, caches repeated loads and refreshes',
        () async {
      for (var i = 1; i <= 20; i++) {
        repo.jobs.add(
          JobPosting(
            id: 'j$i',
            ownerUid: 'emp1',
            title: 'İlan $i',
            subtitle: 'Alt $i',
            description: 'Açıklama $i',
            salaryRange: '30.000 TL',
            profession: 'yazilim_gelistirici',
            subProfession: 'yazilim_gelistirici.mobil',
            tags: const ['yazilim_gelistirici', 'yazilim_gelistirici.mobil'],
            jobType: JobType.fullTime,
            status: JobStatus.open,
          ),
        );
      }
      repo.jobs.add(
        const JobPosting(
          id: 'closed_job',
          ownerUid: 'emp1',
          title: 'Kapalı İlan',
          description: 'Görünmemeli',
          profession: 'yazilim_gelistirici',
          subProfession: 'yazilim_gelistirici.mobil',
          tags: ['yazilim_gelistirici', 'yazilim_gelistirici.mobil'],
          jobType: JobType.fullTime,
          status: JobStatus.closed,
        ),
      );

      await cubit.loadFeed(interestKeys: const ['yazilim_gelistirici.mobil']);
      expect(cubit.state.feedJobs, hasLength(15));
      expect(cubit.state.feedHasMore, isTrue);
      expect(repo.fetchFeedCalls, 1);

      // Aynı anahtarlarla tekrar yüklemede Spark kotası için yeniden sorgu atılmaz.
      await cubit.loadFeed(interestKeys: const ['yazilim_gelistirici.mobil']);
      expect(repo.fetchFeedCalls, 1);

      await cubit.loadMoreFeed();
      expect(cubit.state.feedJobs, hasLength(20));
      expect(cubit.state.feedHasMore, isFalse);

      await cubit.refreshFeed();
      expect(cubit.state.feedJobs, hasLength(15));
      expect(repo.fetchFeedCalls, 3);
    });

    test('separates employer partTime/fullTime buckets and enforces locked fields on update',
        () async {
      final createdPartTime = await cubit.createJob(
        ownerUid: 'emp1',
        title: 'Hafta Sonu Barista',
        subtitle: 'Kadıköy şube',
        description: 'Kahve hazırlama ve servis.',
        salaryRange: '15.000 TL',
        profession: 'yeme_icme_servis',
        subProfession: 'yeme_icme_servis.barista',
        jobType: JobType.partTime,
      );

      expect(createdPartTime, isNotNull);
      expect(
        createdPartTime!.tags,
        const ['yeme_icme_servis', 'yeme_icme_servis.barista'],
      );
      expect(cubit.state.actionSuccess, JobsActionSuccess.created);
      expect(cubit.state.employerJobsFor(JobType.partTime), hasLength(1));
      expect(cubit.state.employerJobsFor(JobType.fullTime), isEmpty);

      // Kategori/tip değiştirme denemesi reddedilir.
      final rejected = await cubit.updateJob(
        currentJob: createdPartTime,
        title: 'Güncel Başlık',
        subtitle: 'Alt',
        description: 'Güncel açıklama.',
        salaryRange: '18.000 TL',
        jobType: JobType.fullTime,
      );
      expect(rejected, isNull);
      expect(cubit.state.failure, isA<ValidationFailure>());

      final updated = await cubit.updateJob(
        currentJob: createdPartTime,
        title: 'Kıdemli Barista',
        subtitle: 'Moda şube',
        description: 'Espressso ve filtre kahve deneyimi.',
        salaryRange: '20.000 TL',
      );
      expect(updated?.title, 'Kıdemli Barista');
      expect(updated?.jobType, JobType.partTime);
      expect(cubit.state.actionSuccess, JobsActionSuccess.updated);

      // İlanı feed'e yükle ve sonra kapat -> feed'den düşer, iş veren listesinde kalır.
      await cubit.loadFeed(interestKeys: const ['yeme_icme_servis']);
      expect(cubit.state.feedJobs, hasLength(1));

      final statusOk = await cubit.setJobStatus(
        createdPartTime.id,
        JobStatus.closed,
      );
      expect(statusOk, isTrue);
      expect(cubit.state.feedJobs, isEmpty);
      expect(
        cubit.state.employerJobsFor(JobType.partTime).first.status,
        JobStatus.closed,
      );

      await cubit.loadEmployerJobs(ownerUid: 'emp1', jobType: JobType.partTime);
      expect(repo.fetchEmployerCalls, 1);
      await cubit.loadEmployerJobs(ownerUid: 'emp1', jobType: JobType.partTime);
      expect(repo.fetchEmployerCalls, 1);
    });

    test('emits NotFoundFailure when job detail does not exist', () async {
      final result = await cubit.loadJobDetail('missing_id');
      expect(result, isNull);
      expect(cubit.state.failure, isA<NotFoundFailure>());
    });
  });
}
