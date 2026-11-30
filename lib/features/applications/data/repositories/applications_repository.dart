import '../models/application_status.dart';
import '../models/job_application.dart';

/// Sayfalamalı başvuru sorgu sonucu.
typedef ApplicationsPage = ({
  List<JobApplication> items,
  Object? lastDoc,
  bool hasMore,
});

/// Başvurular (`applications`) oluşturma, listeleme, sayma ve yanıt verme
/// soyut repository arayüzü.
///
/// `ApplicationsCubit` yalnızca bu arayüze bağımlıdır; atomik `WriteBatch`
/// işlemleri ve Firestore sorguları somut implementasyonda yürütülür.
abstract interface class ApplicationsRepository {
  static const int defaultPageSize = 15;

  /// Normal iş ilanına başvurur.
  ///
  /// Kullanıcının `cvs/{applicantUid}` dokümanını doğrular, `cvSnapshot` ve
  /// `shareConsentAt` ile `{jobId}_{applicantUid}` dokümanını oluşturur ve
  /// aynı `WriteBatch` içinde iş verene bildirim yazar.
  Future<JobApplication> applyToNormalJob({
    required String jobId,
    required String applicantUid,
    required String employerUid,
    required String jobTitle,
    required DateTime shareConsentAt,
    String? fallbackApplicantName,
  });

  /// Günlük iş ilanına başvurur (CV gerekmez).
  ///
  /// Eksik veya değişmiş `fullName`/`phone` varsa `users/{uid}` (ve varsa
  /// `cvs/{uid}`) dokümanlarını günceller, `applicantSnapshot` + `shareConsentAt`
  /// ile `{jobId}_{applicantUid}` yazar ve aynı `WriteBatch` içinde iş verene
  /// bildirim ekler.
  Future<JobApplication> applyToDailyJob({
    required String jobId,
    required String applicantUid,
    required String employerUid,
    required String jobTitle,
    required String fullName,
    required String phone,
    List<String> professions = const [],
    required DateTime shareConsentAt,
  });

  /// İş arayanın daha önce başvurduğu tüm ilan kimliklerini tek okumayla döndürür.
  Future<Set<String>> getAppliedJobIds(String applicantUid);

  /// İş arayanın kendi başvurularını (`createdAt desc`) sayfalı getirir.
  Future<ApplicationsPage> fetchMyApplications({
    required String applicantUid,
    Object? lastDoc,
    int limit = defaultPageSize,
  });

  /// İş verenin belirli bir ilanına gelen başvuruları sayfalı getirir.
  Future<ApplicationsPage> fetchJobApplicants({
    required String employerUid,
    required String jobId,
    ApplicationStatus? status,
    Object? lastDoc,
    int limit = defaultPageSize,
  });

  /// İş verenin ilgili ilanına gelen toplam başvuru sayısını `count().get()` ile döner.
  Future<int> countJobApplicants({
    required String employerUid,
    required String jobId,
  });

  /// İş veren adına başvuruyu `approved` veya `rejected` olarak yanıtlar.
  ///
  /// Zorunlu geri bildirim mesajını kaydeder ve aynı `WriteBatch` içinde
  /// iş arayana bildirim dokümanı yazar.
  Future<JobApplication> respondToApplication({
    required String appId,
    required ApplicationStatus status,
    required String employerMessage,
  });
}
