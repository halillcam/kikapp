import '../models/user_cv.dart';

/// İş arayan özgeçmiş (`cvs/{uid}`) okuma, varlık kontrolü ve kaydetme
/// soyut repository arayüzü.
///
/// `CvCubit` yalnızca bu arayüze bağımlıdır.
abstract interface class CvRepository {
  /// Kullanıcının CV dokümanını getirir; henüz oluşturulmamışsa `null` döner.
  Future<UserCv?> getCv(String uid);

  /// Kullanıcının kayıtlı bir CV dokümanı olup olmadığını kontrol eder.
  Future<bool> hasCv(String uid);

  /// CV dokümanını kaydeder veya günceller.
  ///
  /// `son3Is` uzunluğu en fazla 3 olabilir; `users/{uid}.fullName` veya
  /// `users/{uid}.phone` alanları değişmişse aynı `WriteBatch` içinde eşitlenir.
  Future<UserCv> saveCv(UserCv cv);
}
