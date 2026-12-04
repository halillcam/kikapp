import '../../../jobs/data/models/job_status.dart';
import '../models/daily_job.dart';

/// Sayfalamalı günlük iş ilanı sorgu sonucu.
typedef DailyJobsPage = ({
  List<DailyJob> items,
  Object? lastDoc,
  bool hasMore,
});

/// Günlük işler (`dailyJobs`) okuma, sayfalama ve yönetim soyut repository arayüzü.
///
/// `DailyJobsCubit` yalnızca bu arayüze bağımlıdır.
abstract interface class DailyJobsRepository {
  static const int defaultPageSize = 15;
  static const int defaultDeltaLimit = 50;

  /// Yeni günlük iş ilanı oluşturur (`tags = [profession, subProfession]`, `dailyBudget` zorunlu).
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
  });

  /// Mevcut günlük iş ilanının yalnızca düzenlenebilir alanlarını günceller.
  ///
  /// `profession`, `subProfession` ve `tags` kilitlidir; değiştirilmeye çalışılırsa
  /// [ValidationFailure] fırlatır.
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
  });

  /// Günlük iş ilanının durumunu `open` veya `closed` olarak günceller.
  Future<void> setDailyJobStatus(String jobId, JobStatus status);

  /// Açık günlük işleri sayfalı getirir.
  ///
  /// [interestKeys] boş değilse `tags arrayContainsAny` filtresi uygular;
  /// `null` veya boş ise tüm açık günlük işleri `createdAt desc` sıralar.
  Future<DailyJobsPage> fetchFeed({
    List<String>? interestKeys,
    Object? lastDoc,
    int limit = defaultPageSize,
  });

  /// [since] zamanından sonra değişen/kapatılan günlük işleri (delta sync) getirir.
  Future<List<DailyJob>> fetchFeedUpdates({
    List<String>? interestKeys,
    required DateTime since,
    int limit = defaultDeltaLimit,
  });

  /// İş verenin kendi günlük iş ilanlarını sayfalı getirir.
  Future<DailyJobsPage> fetchEmployerDailyJobs({
    required String ownerUid,
    Object? lastDoc,
    int limit = defaultPageSize,
  });

  /// İş verenin [since] zamanından sonra değişen kendi günlük iş ilanlarını getirir.
  Future<List<DailyJob>> fetchEmployerDailyJobUpdates({
    required String ownerUid,
    required DateTime since,
    int limit = defaultDeltaLimit,
  });

  /// Belirtilen günlük iş ilanını tek `get()` çağrısıyla getirir.
  Future<DailyJob?> getDailyJobById(String jobId);
}
