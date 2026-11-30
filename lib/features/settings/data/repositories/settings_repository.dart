import '../../../auth/data/models/listing_consent.dart';
import '../models/app_settings.dart';

/// Ayarlar ekranı (bildirim tercihi, açık rıza gizlilik ayarı, çıkış yap)
/// için soyut repository arayüzü.
abstract interface class SettingsRepository {
  /// Kullanıcının ayar tercihlerini ve gizlilik durumunu yükler.
  Future<AppSettings> loadSettings(String uid);

  /// Bildirim tercihini günceller (lokal + kullanıcı bayrağı).
  Future<bool> setNotificationsEnabled({
    required String uid,
    required bool enabled,
  });

  /// İş arayanın kayıtlı iş arayanlar listesinde görünme açık rızasını açar/kapatır.
  ///
  /// Her değişiklikte `accepted`, `acceptedAt` ve `version` alanlarını günceller.
  Future<ListingConsent> updateListingConsent({
    required String uid,
    required bool accepted,
  });

  /// Kullanıcı oturumunu sonlandırır.
  Future<void> signOut();
}
