import '../../../../core/config/subscription_plans.dart';
import '../../../auth/data/models/app_user.dart';

/// Kullanıcı profili okuma, güncelleme, e-posta değiştirme ve iş veren abonelik
/// aktivasyonu için soyut repository arayüzü.
///
/// `ProfileCubit` yalnızca bu arayüze bağımlıdır.
abstract interface class ProfileRepository {
  /// Firestore `users/{uid}` dokümanından kullanıcı profilini okur.
  Future<AppUser> getUserProfile(String uid);

  /// İş arayanın ad-soyad ve telefon bilgisini günceller.
  ///
  /// Kullanıcının `cvs/{uid}` dokümanı varsa `ad`, `soyad` ve `telefon`
  /// alanlarını aynı atomik `WriteBatch` içinde senkronize eder.
  Future<AppUser> updateJobSeekerInfo({
    required String uid,
    required String fullName,
    String? phone,
  });

  /// İş verenin yetkili ad-soyad, firma ünvanı ve iletişim bilgisini günceller.
  Future<AppUser> updateEmployerInfo({
    required String uid,
    required String fullName,
    required String companyTitle,
    required String contactInfo,
  });

  /// Yeni e-posta adresine doğrulama bağlantısı gönderir (`verifyBeforeUpdateEmail`).
  ///
  /// Kullanıcı bağlantıyı onaylayana kadar mevcut e-posta adresi değişmez.
  Future<void> requestEmailChange(String newEmail);

  /// Satın alınabilir abonelik planlarını döndürür.
  Future<List<SubscriptionPlan>> getAvailablePlans();

  /// Seçilen abonelik planını [PaymentService] üzerinden satın alır ve
  /// başarılıysa `users/{uid}` abonelik alanlarını günceller.
  Future<AppUser> activateEmployerSubscription({
    required String uid,
    required SubscriptionPlan plan,
  });
}
