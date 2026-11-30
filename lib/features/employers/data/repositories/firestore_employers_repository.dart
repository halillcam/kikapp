import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../auth/data/models/app_user.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../cv/data/models/user_cv.dart';
import 'employers_repository.dart';

/// [EmployersRepository] arayüzünün Cloud Firestore implementasyonu.
///
/// Spark kota kurallarına uygun olarak `get()` + `limit(15)` +
/// `startAfterDocument` kullanır; `firestore.indexes.json` içindeki
/// `users` bileşik indeksleriyle birebir uyumludur.
class FirestoreEmployersRepository implements EmployersRepository {
  FirestoreEmployersRepository({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _firestore.collection('users');

  CollectionReference<Map<String, dynamic>> get _cvsRef =>
      _firestore.collection('cvs');

  @override
  Future<ConsentedJobSeekersPage> fetchConsentedJobSeekers({
    Object? lastDoc,
    int limit = EmployersRepository.defaultPageSize,
    String? professionFilter,
  }) async {
    final effectiveLimit =
        limit <= 0 ? EmployersRepository.defaultPageSize : limit;

    Query<Map<String, dynamic>> query = _usersRef
        .where('role', isEqualTo: UserRole.jobSeeker.value)
        .where('consentListing.accepted', isEqualTo: true);

    final trimmedProfession = professionFilter?.trim();
    if (trimmedProfession != null && trimmedProfession.isNotEmpty) {
      query = query.where('professions', arrayContains: trimmedProfession);
    } else {
      query = query.orderBy('fullName');
    }

    if (lastDoc is DocumentSnapshot<Map<String, dynamic>>) {
      query = query.startAfterDocument(lastDoc);
    }

    final snapshot = await query.limit(effectiveLimit).get();
    final docs = snapshot.docs;
    final items = docs
        .map((doc) => AppUser.fromMap(doc.data(), uid: doc.id))
        .toList(growable: false);

    return (
      items: items,
      lastDoc: docs.isNotEmpty ? docs.last : lastDoc,
      hasMore: docs.length == effectiveLimit,
    );
  }

  @override
  Future<UserCv?> getJobSeekerCv(String uid) async {
    final trimmedUid = uid.trim();
    if (trimmedUid.isEmpty) return null;

    final doc = await _cvsRef.doc(trimmedUid).get();
    if (!doc.exists || doc.data() == null) return null;
    return UserCv.fromMap(doc.data()!, uid: doc.id);
  }
}
