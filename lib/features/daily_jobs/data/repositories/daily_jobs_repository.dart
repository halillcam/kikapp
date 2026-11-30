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

  /// İş verenin kendi günlük iş ilanlarını sayfalı getirir.
  Future<DailyJobsPage> fetchEmployerDailyJobs({
    required String ownerUid,
    Object? lastDoc,
    int limit = defaultPageSize,
  });

  /// Belirtilen günlük iş ilanını tek `get()` çağrısıyla getirir.
  Future<DailyJob?> getDailyJobById(String jobId);
}
