import '../../../../core/constants/strings.dart';
import '../../../../core/errors/failures.dart';
import 'profession_catalog.dart';

/// İş arayan meslek ve alt kategori seçimi iş kurallarını yöneten saf yardımcı sınıf.
///
/// Kurallar:
/// - En fazla 2 ana meslek seçilebilir (alt kategoriler bu sayıya dahil değildir).
/// - Bir meslek kaldırıldığında o mesleğe ait alt kategoriler otomatik silinir.
/// - `interestKeys` türetme: alt kategori seçilen meslek için seçili alt kategori ID'leri,
///   alt kategori seçilmeyen meslek için meslek ID'si yazılır.
/// - Firestore `arrayContainsAny` limiti gereği en fazla 30 anahtar üretilebilir.
abstract final class InterestKeysBuilder {
  static const int maxProfessions = 2;
  static const int maxInterestKeys = 30;

  /// Verilen [subProfessionId]'nin [professionId] mesleğine ait olup olmadığını döner.
  static bool belongsToProfession(
    String subProfessionId,
    String professionId, {
    ProfessionCatalog? catalog,
  }) {
    final catalogMatch = catalog
            ?.findProfession(professionId)
            ?.subs
            .any((sub) => sub.id == subProfessionId) ??
        false;
    return catalogMatch || subProfessionId.startsWith('$professionId.');
  }

  /// [professionId] kaldırıldığında ona bağlı alt kategorileri listeden temizler.
  static List<String> removeSubProfessionsFor({
    required String professionId,
    required List<String> selectedSubProfessions,
    ProfessionCatalog? catalog,
  }) {
    return selectedSubProfessions
        .where(
          (subId) => !belongsToProfession(subId, professionId, catalog: catalog),
        )
        .toList(growable: false);
  }

  /// Seçili mesleklere ait olmayan tüm alt kategorileri temizler ve tekilleştirir.
  static List<String> sanitizeSubProfessions({
    required List<String> selectedProfessions,
    required List<String> selectedSubProfessions,
    ProfessionCatalog? catalog,
  }) {
    final result = <String>[];
    for (final subId in selectedSubProfessions) {
      final belongsToSelected = selectedProfessions.any(
        (profId) => belongsToProfession(subId, profId, catalog: catalog),
      );
      if (belongsToSelected && !result.contains(subId)) {
        result.add(subId);
      }
    }
    return List.unmodifiable(result);
  }

  /// Seçili meslek ve alt kategorilerden Firestore sorgusu için `interestKeys` üretir.
  static List<String> build({
    required List<String> selectedProfessions,
    required List<String> selectedSubProfessions,
    ProfessionCatalog? catalog,
    bool enforceLimits = true,
  }) {
    final uniqueProfessions = <String>[];
    for (final profId in selectedProfessions) {
      final trimmed = profId.trim();
      if (trimmed.isNotEmpty && !uniqueProfessions.contains(trimmed)) {
        uniqueProfessions.add(trimmed);
      }
    }

    if (enforceLimits && uniqueProfessions.length > maxProfessions) {
      throw const ValidationFailure(AppStrings.maxProfessionsReached);
    }

    final sanitizedSubs = sanitizeSubProfessions(
      selectedProfessions: uniqueProfessions,
      selectedSubProfessions: selectedSubProfessions,
      catalog: catalog,
    );

    final keys = <String>[];
    for (final profId in uniqueProfessions) {
      final matchingSubs = sanitizedSubs
          .where((subId) => belongsToProfession(subId, profId, catalog: catalog))
          .toList(growable: false);

      if (matchingSubs.isEmpty) {
        if (!keys.contains(profId)) {
          keys.add(profId);
        }
      } else {
        for (final subId in matchingSubs) {
          if (!keys.contains(subId)) {
            keys.add(subId);
          }
        }
      }
    }

    if (enforceLimits && keys.length > maxInterestKeys) {
      throw const ValidationFailure(
        'En fazla $maxInterestKeys alt kategori seçebilirsiniz.',
      );
    }

    return List.unmodifiable(keys);
  }
}
