import '../models/job_posting.dart';
import '../models/job_status.dart';
import '../models/job_type.dart';

/// Sayfalamalı normal iş ilanı sorgu sonucu.
typedef JobsPage = ({
  List<JobPosting> items,
  Object? lastDoc,
  bool hasMore,
});

/// Normal iş ilanları (`jobs`) okuma, sayfalama ve yönetim soyut repository arayüzü.
///
/// `JobsCubit` yalnızca bu arayüze bağımlıdır; Firestore erişimi ve
/// `startAfterDocument` imleç yönetimi somut implementasyonda tutulur.
abstract interface class JobsRepository {
  static const int defaultPageSize = 15;

  /// Yeni normal iş ilanı oluşturur (`tags = [profession, subProfession]`, `status = 'open'`).
  Future<JobPosting> createJob({
    required String ownerUid,
    required String title,
    required String subtitle,
    required String description,
    required String salaryRange,
    required String profession,
    required String subProfession,
    required JobType jobType,
  });

  /// Mevcut ilanın yalnızca düzenlenebilir alanlarını günceller.
  ///
  /// `profession`, `subProfession`, `jobType` ve `tags` alanları kilitlidir;
  /// değiştirilmeye çalışılırsa [ValidationFailure] fırlatır.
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
  });

  /// İlan durumunu `open` veya `closed` olarak günceller.
  Future<void> setJobStatus(String jobId, JobStatus status);

  /// İş arayanın `interestKeys` anahtarlarına göre açık ilanları sayfalı getirir.
  Future<JobsPage> fetchFeed({
    required List<String> interestKeys,
    Object? lastDoc,
    int limit = defaultPageSize,
  });

  /// İş verenin kendi normal ilanlarını opsiyonel çalışma tipi filtresiyle sayfalı getirir.
  Future<JobsPage> fetchEmployerJobs({
    required String ownerUid,
    JobType? jobType,
    Object? lastDoc,
    int limit = defaultPageSize,
  });

  /// Belirtilen normal iş ilanını tek `get()` çağrısıyla getirir.
  Future<JobPosting?> getJobById(String jobId);
}
