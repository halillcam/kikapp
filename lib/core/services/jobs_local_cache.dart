import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../features/daily_jobs/data/models/daily_job.dart';
import '../../features/jobs/data/models/job_posting.dart';
import '../../features/jobs/data/models/job_type.dart';

/// Lokal cache'te saklanan ilan listesi ve son senkronizasyon zaman damgası.
class CachedJobList<T> {
  const CachedJobList({
    required this.items,
    required this.lastSyncedAt,
    this.hasMore = false,
  });

  final List<T> items;
  final DateTime? lastSyncedAt;
  final bool hasMore;
}

/// İş ilanları (`jobs` ve `dailyJobs`) için şifreli kalıcı cihaz cache arayüzü.
///
/// Spark okuma kotasını korumak için iş arayan feed (`interestKeys` anahtarlı)
/// ve iş veren `İlanlarım` (`ownerUid` anahtarlı) verilerini cihazda şifreli
/// depolamada saklar; sonraki açılışlarda yalnızca `updatedAt > lastSyncedAt`
/// delta kontrolü atılır.
abstract interface class JobsLocalCache {
  static const String keyPrefix = 'kik_cache_v1_';
  static const int maxCachedItems = 100;

  /// İş arayan normal ilanlar feed anahtarı (`interestKeys` sıralı & tekil).
  static String normalFeedKey(List<String> interestKeys) {
    final normalized = normalizeKeys(interestKeys);
    return '${keyPrefix}jobs_feed:${normalized.join(',')}';
  }

  /// İş veren normal ilanlar sekme anahtarı (`ownerUid` + `jobType`).
  static String employerNormalKey(String ownerUid, JobType jobType) {
    return '${keyPrefix}jobs_emp:${ownerUid.trim()}:${jobType.value}';
  }

  /// İş arayan günlük işler feed anahtarı (`interestKeys` boşsa `all`).
  static String dailyFeedKey(List<String>? interestKeys) {
    final normalized = normalizeKeys(interestKeys ?? const []);
    final suffix = normalized.isEmpty ? 'all' : normalized.join(',');
    return '${keyPrefix}daily_feed:$suffix';
  }

  /// İş veren günlük işler anahtarı (`ownerUid`).
  static String employerDailyKey(String ownerUid) {
    return '${keyPrefix}daily_emp:${ownerUid.trim()}';
  }

  /// Anahtar listesini kırpılmış, tekil ve deterministik sıralı biçime indirger.
  static List<String> normalizeKeys(List<String> raw) {
    final unique = raw
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    return List<String>.unmodifiable(unique);
  }

  Future<CachedJobList<JobPosting>?> readNormalJobs(String cacheKey);

  Future<void> writeNormalJobs(
    String cacheKey,
    CachedJobList<JobPosting> entry,
  );

  Future<CachedJobList<DailyJob>?> readDailyJobs(String cacheKey);

  Future<void> writeDailyJobs(
    String cacheKey,
    CachedJobList<DailyJob> entry,
  );

  /// Uygulamadaki tüm KİK ilan cache kayıtlarını temizler (örn. çıkışta).
  Future<void> clearAll();
}

/// [JobsLocalCache] arayüzünün `FlutterSecureStorage` (Android Keystore AES /
/// iOS Keychain) tabanlı şifreli kalıcı JSON implementasyonu.
class SecureJobsLocalCache implements JobsLocalCache {
  const SecureJobsLocalCache({
    FlutterSecureStorage? storage,
  }) : _secureStorage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _secureStorage;

  @override
  Future<CachedJobList<JobPosting>?> readNormalJobs(String cacheKey) async {
    try {
      final raw = await _secureStorage.read(key: cacheKey);
      if (raw == null || raw.isEmpty) return null;

      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;

      final rawItems = decoded['items'];
      if (rawItems is! List) return null;

      final items = <JobPosting>[];
      for (final item in rawItems) {
        if (item is Map<String, dynamic>) {
          items.add(JobPosting.fromMap(item));
        } else if (item is Map) {
          items.add(JobPosting.fromMap(Map<String, dynamic>.from(item)));
        }
      }

      final syncedRaw = decoded['lastSyncedAt'] as String?;
      final lastSyncedAt =
          syncedRaw != null ? DateTime.tryParse(syncedRaw) : null;
      final hasMore = decoded['hasMore'] == true;

      return CachedJobList<JobPosting>(
        items: List<JobPosting>.unmodifiable(items),
        lastSyncedAt: lastSyncedAt,
        hasMore: hasMore,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> writeNormalJobs(
    String cacheKey,
    CachedJobList<JobPosting> entry,
  ) async {
    try {
      final capped = entry.items.take(JobsLocalCache.maxCachedItems);
      final payload = <String, dynamic>{
        'lastSyncedAt': entry.lastSyncedAt?.toUtc().toIso8601String(),
        'hasMore': entry.hasMore,
        'items': capped.map((job) => job.toJsonMap()).toList(growable: false),
      };
      await _secureStorage.write(key: cacheKey, value: jsonEncode(payload));
    } catch (_) {
      // Cihaz depolama yazma hatası uygulama akışını kesmez.
    }
  }

  @override
  Future<CachedJobList<DailyJob>?> readDailyJobs(String cacheKey) async {
    try {
      final raw = await _secureStorage.read(key: cacheKey);
      if (raw == null || raw.isEmpty) return null;

      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;

      final rawItems = decoded['items'];
      if (rawItems is! List) return null;

      final items = <DailyJob>[];
      for (final item in rawItems) {
        if (item is Map<String, dynamic>) {
          items.add(DailyJob.fromMap(item));
        } else if (item is Map) {
          items.add(DailyJob.fromMap(Map<String, dynamic>.from(item)));
        }
      }

      final syncedRaw = decoded['lastSyncedAt'] as String?;
      final lastSyncedAt =
          syncedRaw != null ? DateTime.tryParse(syncedRaw) : null;
      final hasMore = decoded['hasMore'] == true;

      return CachedJobList<DailyJob>(
        items: List<DailyJob>.unmodifiable(items),
        lastSyncedAt: lastSyncedAt,
        hasMore: hasMore,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> writeDailyJobs(
    String cacheKey,
    CachedJobList<DailyJob> entry,
  ) async {
    try {
      final capped = entry.items.take(JobsLocalCache.maxCachedItems);
      final payload = <String, dynamic>{
        'lastSyncedAt': entry.lastSyncedAt?.toUtc().toIso8601String(),
        'hasMore': entry.hasMore,
        'items': capped.map((job) => job.toJsonMap()).toList(growable: false),
      };
      await _secureStorage.write(key: cacheKey, value: jsonEncode(payload));
    } catch (_) {
      // Cihaz depolama yazma hatası uygulama akışını kesmez.
    }
  }

  @override
  Future<void> clearAll() async {
    try {
      final all = await _secureStorage.readAll();
      for (final key in all.keys) {
        if (key.startsWith(JobsLocalCache.keyPrefix)) {
          await _secureStorage.delete(key: key);
        }
      }
    } catch (_) {
      // Temizleme hatası sessizce yoksayılır.
    }
  }
}

/// Birim ve widget testleri için bellek içi [JobsLocalCache] implementasyonu.
class InMemoryJobsLocalCache implements JobsLocalCache {
  final Map<String, CachedJobList<JobPosting>> _normalStore = {};
  final Map<String, CachedJobList<DailyJob>> _dailyStore = {};

  int clearCount = 0;

  @override
  Future<CachedJobList<JobPosting>?> readNormalJobs(String cacheKey) async {
    return _normalStore[cacheKey];
  }

  @override
  Future<void> writeNormalJobs(
    String cacheKey,
    CachedJobList<JobPosting> entry,
  ) async {
    _normalStore[cacheKey] = CachedJobList<JobPosting>(
      items: List<JobPosting>.unmodifiable(
        entry.items.take(JobsLocalCache.maxCachedItems),
      ),
      lastSyncedAt: entry.lastSyncedAt,
      hasMore: entry.hasMore,
    );
  }

  @override
  Future<CachedJobList<DailyJob>?> readDailyJobs(String cacheKey) async {
    return _dailyStore[cacheKey];
  }

  @override
  Future<void> writeDailyJobs(
    String cacheKey,
    CachedJobList<DailyJob> entry,
  ) async {
    _dailyStore[cacheKey] = CachedJobList<DailyJob>(
      items: List<DailyJob>.unmodifiable(
        entry.items.take(JobsLocalCache.maxCachedItems),
      ),
      lastSyncedAt: entry.lastSyncedAt,
      hasMore: entry.hasMore,
    );
  }

  @override
  Future<void> clearAll() async {
    clearCount++;
    _normalStore.clear();
    _dailyStore.clear();
  }
}
