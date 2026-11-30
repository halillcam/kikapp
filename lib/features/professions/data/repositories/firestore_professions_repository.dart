import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/strings.dart';
import '../../../../core/errors/failures.dart';
import '../models/interest_keys_builder.dart';
import '../models/profession_catalog.dart';
import 'professions_repository.dart';

/// [ProfessionsRepository] arayüzünün Cloud Firestore implementasyonu.
///
/// Firebase Spark kota kuralları gereği `config/professions` dokümanını tek
/// `get()` çağrısıyla okur, `version` kontrolüyle bellekte önbellekler ve
/// ağ/erişim hatasında [ProfessionCatalog.fromFallback] yedeğine düşer.
class FirestoreProfessionsRepository implements ProfessionsRepository {
  FirestoreProfessionsRepository({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  ProfessionCatalog? _cachedCatalog;
  bool _loadedFromRemote = false;

  /// Bellekte önbelleklenen son katalog (varsa).
  ProfessionCatalog? get cachedCatalog => _cachedCatalog;

  @override
  Future<ProfessionCatalog> getCatalog({bool forceRefresh = false}) async {
    if (_cachedCatalog != null && !forceRefresh) {
      return _cachedCatalog!;
    }

    try {
      final snapshot =
          await _firestore.collection('config').doc('professions').get();
      final data = snapshot.data();

      if (snapshot.exists && data != null) {
        final remoteCatalog = ProfessionCatalog.fromMap(data);
        if (remoteCatalog.items.isNotEmpty) {
          if (_cachedCatalog == null ||
              !_loadedFromRemote ||
              remoteCatalog.version != _cachedCatalog!.version) {
            _cachedCatalog = remoteCatalog;
            _loadedFromRemote = true;
          }
          return _cachedCatalog!;
        }
      }
    } catch (_) {
      // Çevrimdışı veya Firestore hatasında gömülü yedek listeye düşülür.
    }

    _cachedCatalog ??= ProfessionCatalog.fromFallback();
    return _cachedCatalog!;
  }

  @override
  Future<void> saveUserProfessions({
    required String uid,
    required List<String> professions,
    required List<String> subProfessions,
    required List<String> interestKeys,
  }) async {
    if (professions.isEmpty) {
      throw const ValidationFailure('En az bir meslek seçmelisiniz.');
    }
    if (professions.length > InterestKeysBuilder.maxProfessions) {
      throw const ValidationFailure(AppStrings.maxProfessionsReached);
    }
    if (interestKeys.length > InterestKeysBuilder.maxInterestKeys) {
      throw const ValidationFailure(
        'En fazla ${InterestKeysBuilder.maxInterestKeys} alt kategori seçebilirsiniz.',
      );
    }

    await _firestore.collection('users').doc(uid).update({
      'professions': professions,
      'subProfessions': subProfessions,
      'interestKeys': interestKeys,
      'updatedAt': DateTime.now(),
    });
  }
}
