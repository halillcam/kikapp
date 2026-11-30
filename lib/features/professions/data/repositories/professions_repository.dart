import '../models/profession_catalog.dart';

/// Meslek kataloğu okuma ve iş arayan meslek tercihlerini kaydetme soyut repository arayüzü.
///
/// `ProfessionsCubit` yalnızca bu arayüze bağımlıdır; Firestore erişimi ve
/// bellek içi önbellekleme somut implementasyonda yönetilir.
abstract interface class ProfessionsRepository {
  /// `config/professions` kataloğunu getirir.
  ///
  /// Bellek önbelleğinde kayıtlı katalog varsa [forceRefresh] `true` olmadıkça
  /// yeniden Firestore okuması yapmaz; hata/çevrimdışı durumda fallback döner.
  Future<ProfessionCatalog> getCatalog({bool forceRefresh = false});

  /// İş arayanın seçtiği meslek, alt kategori ve türetilmiş `interestKeys`
  /// alanlarını `users/{uid}` dokümanına kaydeder.
  Future<void> saveUserProfessions({
    required String uid,
    required List<String> professions,
    required List<String> subProfessions,
    required List<String> interestKeys,
  });
}
