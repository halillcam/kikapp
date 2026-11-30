import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/strings.dart';
import '../../../../core/errors/failures.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../auth/data/models/listing_consent.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import '../../../auth/data/repositories/firebase_auth_repository.dart';
import '../models/app_settings.dart';
import 'settings_repository.dart';

/// [SettingsRepository] arayüzünün Cloud Firestore ve [AuthRepository] kullanan
/// üretim implementasyonu.
///
/// Ayarlar ekranında (25) bildirim tercihini lokal/Firestore bayrağı olarak
/// yönetir, iş arayan `consentListing` tercihini tarih ve sürüm damgasıyla
/// günceller ve oturumu kapatır.
class FirebaseSettingsRepository implements SettingsRepository {
  FirebaseSettingsRepository({
    FirebaseFirestore? firestore,
    AuthRepository? authRepository,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _authRepository = authRepository ??
            FirebaseAuthRepository(firestore: firestore);

  final FirebaseFirestore _firestore;
  final AuthRepository _authRepository;

  final Map<String, bool> _localNotificationsCache = {};

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _firestore.collection('users');

  @override
  Future<AppSettings> loadSettings(String uid) async {
    final doc = await _usersRef.doc(uid).get();
    if (!doc.exists || doc.data() == null) {
      throw const NotFoundFailure(AppStrings.errorUserNotFound);
    }

    final user = AppUser.fromMap(doc.data()!, uid: doc.id);
    final notificationsEnabled =
        _localNotificationsCache[uid] ?? user.notificationsEnabled;
    _localNotificationsCache[uid] = notificationsEnabled;

    return AppSettings(
      uid: user.uid,
      role: user.role,
      notificationsEnabled: notificationsEnabled,
      consentListing: user.consentListing,
    );
  }

  @override
  Future<bool> setNotificationsEnabled({
    required String uid,
    required bool enabled,
  }) async {
    _localNotificationsCache[uid] = enabled;
    await _usersRef.doc(uid).update({
      'notificationsEnabled': enabled,
      'updatedAt': DateTime.now(),
    });
    return enabled;
  }

  @override
  Future<ListingConsent> updateListingConsent({
    required String uid,
    required bool accepted,
  }) async {
    final doc = await _usersRef.doc(uid).get();
    if (!doc.exists || doc.data() == null) {
      throw const NotFoundFailure(AppStrings.errorUserNotFound);
    }

    final user = AppUser.fromMap(doc.data()!, uid: doc.id);
    if (user.role != UserRole.jobSeeker) {
      throw const PermissionFailure(AppStrings.errorPermissionDenied);
    }

    final now = DateTime.now();
    final updatedConsent = ListingConsent(
      accepted: accepted,
      acceptedAt: now,
      version: AppStrings.consentListingVersion,
    );

    await _usersRef.doc(uid).update({
      'consentListing': updatedConsent.toMap(),
      'updatedAt': now,
    });

    return updatedConsent;
  }

  @override
  Future<void> signOut() {
    return _authRepository.signOut();
  }
}
