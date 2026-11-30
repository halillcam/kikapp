import '../../../auth/data/models/app_user.dart';
import '../../../cv/data/models/user_cv.dart';

/// Sayfalamalı kayıtlı iş arayanlar sorgu sonucu.
typedef ConsentedJobSeekersPage = ({
  List<AppUser> items,
  Object? lastDoc,
  bool hasMore,
});

/// Abone iş verenlerin açık rızalı iş arayan listesi ve CV okuma soyut
/// repository arayüzü.
///
/// `EmployersCubit` yalnızca bu arayüze bağımlıdır; abonelik yoksa Cubit
/// katmanında sorgu gönderilmez ve Firestore kuralları sunucuda ek koruma sağlar.
abstract interface class EmployersRepository {
  static const int defaultPageSize = 15;

  /// `role == 'jobSeeker'` ve `consentListing.accepted == true` koşullarını
  /// sağlayan iş arayanları opsiyonel meslek filtresiyle sayfalı getirir.
  Future<ConsentedJobSeekersPage> fetchConsentedJobSeekers({
    Object? lastDoc,
    int limit = defaultPageSize,
    String? professionFilter,
  });

  /// Seçilen iş arayanın `cvs/{uid}` dokümanını tek `get()` çağrısıyla okur.
  Future<UserCv?> getJobSeekerCv(String uid);
}
