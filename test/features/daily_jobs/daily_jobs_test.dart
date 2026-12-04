import 'package:flutter_test/flutter_test.dart';
import 'package:kikapp/core/errors/failures.dart';
import 'package:kikapp/features/daily_jobs/cubit/daily_jobs_cubit.dart';
import 'package:kikapp/features/daily_jobs/cubit/daily_jobs_state.dart';
import 'package:kikapp/features/daily_jobs/data/models/daily_job.dart';
import 'package:kikapp/features/daily_jobs/data/repositories/daily_jobs_repository.dart';
import 'package:kikapp/features/jobs/data/models/job_status.dart';

class _FakeDailyJobsRepository implements DailyJobsRepository {
  final List<DailyJob> jobs = [];
  int _nextId = 1;
  int fetchFeedCalls = 0;
  int fetchFeedUpdatesCalls = 0;
  int fetchEmployerCalls = 0;
  int fetchEmployerUpdatesCalls = 0;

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
    final job = DailyJob(
      id: 'daily_${_nextId++}',
      ownerUid: ownerUid.trim(),
      title: title.trim(),
      profession: profession.trim(),
      subProfession: subProfession.trim(),
      tags: DailyJob.buildTags(profession, subProfession),
      dailyBudget: dailyBudget,
      location: location.trim(),
      timeRange: timeRange.trim(),
      requirements: DailyJob.sanitizeRequirements(requirements),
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
    final updated = currentJob.copyWithEditable(
      title: title.trim(),
      dailyBudget: dailyBudget,
      location: location.trim(),
      timeRange: timeRange.trim(),
      requirements: DailyJob.sanitizeRequirements(requirements),
      requiresSkills: requiresSkills,
      requiredSkills: requiredSkills,
      updatedAt: DateTime.utc(2026, 11, 30, 15, 0),
    );
    final index = jobs.indexWhere((j) => j.id == currentJob.id);
    if (index != -1) jobs[index] = updated;
    return updated;
  }

  @override
  Future<void> setDailyJobStatus(String jobId, JobStatus status) async {
    final index = jobs.indexWhere((j) => j.id == jobId);
    if (index != -1) {
      jobs[index] = jobs[index].copyWithEditable(status: status);
    }
  }

  @override
  Future<DailyJobsPage> fetchFeed({
    List<String>? interestKeys,
    Object? lastDoc,
    int limit = DailyJobsRepository.defaultPageSize,
  }) async {
    fetchFeedCalls += 1;
    final keys = interestKeys ?? const <String>[];
    final filtered = jobs.where((job) {
      if (!job.isOpen) return false;
      if (keys.isEmpty) return true;
      return job.tags.any((tag) => keys.contains(tag));
    }).toList(growable: false);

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
  Future<List<DailyJob>> fetchFeedUpdates({
    List<String>? interestKeys,
    required DateTime since,
    int limit = DailyJobsRepository.defaultDeltaLimit,
  }) async {
    fetchFeedUpdatesCalls += 1;
    final keys = interestKeys ?? const <String>[];
    return jobs.where((job) {
      if (keys.isNotEmpty && !job.tags.any((tag) => keys.contains(tag))) {
        return false;
      }
      final ts = job.updatedAt ?? job.createdAt;
      return ts != null && ts.isAfter(since);
    }).toList(growable: false);
  }

  @override
  Future<DailyJobsPage> fetchEmployerDailyJobs({
    required String ownerUid,
    Object? lastDoc,
    int limit = DailyJobsRepository.defaultPageSize,
  }) async {
    fetchEmployerCalls += 1;
    final filtered =
        jobs.where((job) => job.ownerUid == ownerUid).toList(growable: false);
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
  Future<List<DailyJob>> fetchEmployerDailyJobUpdates({
    required String ownerUid,
    required DateTime since,
    int limit = DailyJobsRepository.defaultDeltaLimit,
  }) async {
    fetchEmployerUpdatesCalls += 1;
    return jobs.where((job) {
      if (job.ownerUid != ownerUid) return false;
      final ts = job.updatedAt ?? job.createdAt;
      return ts != null && ts.isAfter(since);
    }).toList(growable: false);
  }

  @override
  Future<DailyJob?> getDailyJobById(String jobId) async {
    for (final job in jobs) {
      if (job.id == jobId) return job;
    }
    return null;
  }
}

void main() {
  group('DailyJob model', () {
    test('round-trips via map and validates budget and requirements', () {
      expect(DailyJob.validateDailyBudget(null), isNotNull);
      expect(DailyJob.validateDailyBudget(0), isNotNull);
      expect(DailyJob.validateDailyBudget(-100), isNotNull);
      expect(DailyJob.validateDailyBudget(1500), isNull);

      final job = DailyJob(
        id: 'd1',
        ownerUid: 'emp1',
        title: 'Günlük Moto Kurye',
        profession: 'kurye_lojistik',
        subProfession: 'kurye_lojistik.moto_kurye',
        tags: DailyJob.buildTags(
          'kurye_lojistik',
          'kurye_lojistik.moto_kurye',
        ),
        dailyBudget: 1800,
        location: 'Beşiktaş, İstanbul',
        timeRange: '10:00 - 18:00',
        requirements: const ['Kendi motoru', 'Kask', 'A2 ehliyet'],
        status: JobStatus.open,
        createdAt: DateTime.utc(2026, 11, 30),
      );

      final roundTripped = DailyJob.fromMap(job.toMap(), id: 'd1');
      expect(roundTripped, equals(job));
      expect(job.areAllRequirementsMet({0, 1}), isFalse);
      expect(job.areAllRequirementsMet({0, 1, 2}), isTrue);
    });
  });

  group('DailyJobsCubit', () {
    late _FakeDailyJobsRepository repo;
    late DailyJobsCubit cubit;

    setUp(() {
      repo = _FakeDailyJobsRepository();
      cubit = DailyJobsCubit(dailyJobsRepository: repo);
    });

    tearDown(() => cubit.close());

    test('fetches all open daily jobs when interestKeys is null and paginates',
        () async {
      for (var i = 1; i <= 18; i++) {
        repo.jobs.add(
          DailyJob(
            id: 'd$i',
            ownerUid: 'emp1',
            title: 'Günlük İş $i',
            profession: i.isEven ? 'boyaci' : 'kurye_lojistik',
            subProfession:
                i.isEven ? 'boyaci.ic_cephe' : 'kurye_lojistik.moto_kurye',
            tags: i.isEven
                ? const ['boyaci', 'boyaci.ic_cephe']
                : const ['kurye_lojistik', 'kurye_lojistik.moto_kurye'],
            dailyBudget: 1200,
            status: JobStatus.open,
          ),
        );
      }

      await cubit.loadFeed();
      expect(cubit.state.feedJobs, hasLength(15));
      expect(cubit.state.feedHasMore, isTrue);

      await cubit.loadMoreFeed();
      expect(cubit.state.feedJobs, hasLength(18));
      expect(cubit.state.feedHasMore, isFalse);

      // Meslek filtresi verildiğinde yalnızca eşleşenler gelir.
      await cubit.loadFeed(interestKeys: const ['boyaci.ic_cephe']);
      expect(cubit.state.feedJobs, hasLength(9));
      expect(
        cubit.state.feedJobs.every((j) => j.profession == 'boyaci'),
        isTrue,
      );
    });

    test('blocks apply button until all requirements are checked', () async {
      final job = await cubit.createDailyJob(
        ownerUid: 'emp1',
        title: 'Acil Kurye',
        profession: 'kurye_lojistik',
        subProfession: 'kurye_lojistik.moto_kurye',
        dailyBudget: 2000,
        location: 'Şişli',
        timeRange: '09:00 - 17:00',
        requirements: const ['Motor', 'Kask', ''],
      );

      expect(job, isNotNull);
      expect(job!.requirements, const ['Motor', 'Kask']);
      expect(cubit.state.canApplyToSelectedJob, isFalse);

      cubit.toggleRequirement(0);
      expect(cubit.state.isRequirementChecked(0), isTrue);
      expect(cubit.state.canApplyToSelectedJob, isFalse);

      cubit.toggleRequirement(1);
      expect(cubit.state.canApplyToSelectedJob, isTrue);

      // Tek bir tik kaldırılırsa tekrar pasif olur.
      cubit.toggleRequirement(0);
      expect(cubit.state.canApplyToSelectedJob, isFalse);

      cubit.setAllRequirementsChecked(true);
      expect(cubit.state.canApplyToSelectedJob, isTrue);

      // İlan kapatılırsa başvuru pasif olur.
      await cubit.setDailyJobStatus(job.id, JobStatus.closed);
      expect(cubit.state.canApplyToSelectedJob, isFalse);
    });

    test('validates mandatory dailyBudget and locks category on update',
        () async {
      final invalid = await cubit.createDailyJob(
        ownerUid: 'emp1',
        title: 'Bütçesiz İş',
        profession: 'temizlik_bakim',
        subProfession: 'temizlik_bakim.ev_temizligi',
        dailyBudget: 0,
      );
      expect(invalid, isNull);
      expect(cubit.state.failure, isA<ValidationFailure>());

      final created = await cubit.createDailyJob(
        ownerUid: 'emp1',
        title: 'Ofis Temizliği',
        profession: 'temizlik_bakim',
        subProfession: 'temizlik_bakim.ofis_temizligi',
        dailyBudget: 1500,
      );
      expect(created, isNotNull);

      final lockedAttempt = await cubit.updateDailyJob(
        currentJob: created!,
        title: 'Güncel Başlık',
        dailyBudget: 1700,
        location: 'Ataşehir',
        timeRange: '08:00 - 16:00',
        requirements: const [],
        profession: 'boyaci',
      );
      expect(lockedAttempt, isNull);
      expect(cubit.state.failure, isA<ValidationFailure>());

      final updated = await cubit.updateDailyJob(
        currentJob: created,
        title: 'Ofis Detaylı Temizlik',
        dailyBudget: 1900,
        location: 'Ataşehir',
        timeRange: '08:00 - 16:00',
        requirements: const ['Referans'],
      );
      expect(updated?.dailyBudget, 1900);
      expect(cubit.state.actionSuccess, DailyJobsActionSuccess.updated);
    });
  });
}
