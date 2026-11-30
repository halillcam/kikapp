import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/validators.dart';
import '../models/user_cv.dart';
import 'cv_repository.dart';

/// [CvRepository] arayüzünün Cloud Firestore implementasyonu.
///
/// `cvs/{uid}` dokümanını tek `get()` çağrısıyla okur ve kayıt/güncelleme
/// sırasında `users/{uid}` ile ad-soyad/telefon tutarlılığını atomik
/// `WriteBatch` kullanarak korur.
class FirestoreCvRepository implements CvRepository {
  FirestoreCvRepository({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _cvsRef =>
      _firestore.collection('cvs');

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _firestore.collection('users');

  @override
  Future<UserCv?> getCv(String uid) async {
    final doc = await _cvsRef.doc(uid).get();
    if (!doc.exists || doc.data() == null) return null;
    return UserCv.fromMap(doc.data()!, uid: doc.id);
  }

  @override
  Future<bool> hasCv(String uid) async {
    final doc = await _cvsRef.doc(uid).get();
    return doc.exists;
  }

  @override
  Future<UserCv> saveCv(UserCv cv) async {
    if (cv.son3Is.length > UserCv.maxWorkExperiences) {
      throw const ValidationFailure(
        'En fazla ${UserCv.maxWorkExperiences} iş deneyimi ekleyebilirsiniz.',
      );
    }

    final now = DateTime.now();
    final normalizedPhone = AppValidators.normalizeTurkishPhone(cv.telefon);
    final normalizedCv = cv.copyWith(
      ad: cv.ad.trim(),
      soyad: cv.soyad.trim(),
      telefon: normalizedPhone,
      mail: cv.mail.trim(),
      son3Is: List.unmodifiable(cv.son3Is),
      updatedAt: now,
    );

    final userDoc = await _usersRef.doc(cv.uid).get();
    final batch = _firestore.batch();
    batch.set(_cvsRef.doc(cv.uid), normalizedCv.toMap());

    if (userDoc.exists) {
      final userData = userDoc.data() ?? const <String, dynamic>{};
      final currentFullName = (userData['fullName'] as String? ?? '').trim();
      final currentPhone = (userData['phone'] as String? ?? '').trim();
      final nextFullName = normalizedCv.fullName;

      if (currentFullName != nextFullName || currentPhone != normalizedPhone) {
        batch.update(_usersRef.doc(cv.uid), {
          'fullName': nextFullName,
          'phone': normalizedPhone,
          'updatedAt': now,
        });
      }
    }

    await batch.commit();
    return normalizedCv;
  }
}
