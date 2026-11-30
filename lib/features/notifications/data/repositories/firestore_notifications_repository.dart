import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/constants/strings.dart';
import '../../../../core/errors/failures.dart';
import '../models/app_notification.dart';
import 'notifications_repository.dart';

/// [NotificationsRepository] arayüzünün Cloud Firestore implementasyonu.
///
/// Spark kota kurallarına uygun olarak `get()`, `count().get()` ve
/// `limit(15)` + `startAfterDocument` kullanır; `snapshots()` kullanmaz.
class FirestoreNotificationsRepository implements NotificationsRepository {
  FirestoreNotificationsRepository({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _notificationsRef =>
      _firestore.collection('notifications');

  @override
  Future<NotificationsPage> fetchNotifications({
    required String uid,
    Object? lastDoc,
    int limit = NotificationsRepository.defaultPageSize,
  }) async {
    final trimmedUid = uid.trim();
    if (trimmedUid.isEmpty) {
      return (
        items: const <AppNotification>[],
        lastDoc: null,
        hasMore: false,
      );
    }

    final effectiveLimit =
        limit <= 0 ? NotificationsRepository.defaultPageSize : limit;
    Query<Map<String, dynamic>> query = _notificationsRef
        .where('toUid', isEqualTo: trimmedUid)
        .orderBy('createdAt', descending: true);

    if (lastDoc is DocumentSnapshot<Map<String, dynamic>>) {
      query = query.startAfterDocument(lastDoc);
    }

    final snapshot = await query.limit(effectiveLimit).get();
    final docs = snapshot.docs;
    final items = docs
        .map((doc) => AppNotification.fromMap(doc.data(), id: doc.id))
        .toList(growable: false);

    return (
      items: items,
      lastDoc: docs.isNotEmpty ? docs.last : lastDoc,
      hasMore: docs.length == effectiveLimit,
    );
  }

  @override
  Future<int> getUnreadCount(String uid) async {
    final trimmedUid = uid.trim();
    if (trimmedUid.isEmpty) return 0;

    final aggregate = await _notificationsRef
        .where('toUid', isEqualTo: trimmedUid)
        .where('read', isEqualTo: false)
        .count()
        .get();

    return aggregate.count ?? 0;
  }

  @override
  Future<void> markAsRead(String notifId) async {
    final trimmedId = notifId.trim();
    if (trimmedId.isEmpty) {
      throw const ValidationFailure(AppStrings.errorNotFound);
    }

    // Security rules yalnızca `read: true` değişimine izin verir.
    await _notificationsRef.doc(trimmedId).update({'read': true});
  }
}
