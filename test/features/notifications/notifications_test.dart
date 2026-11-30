import 'package:flutter_test/flutter_test.dart';
import 'package:kikapp/features/notifications/cubit/notifications_cubit.dart';
import 'package:kikapp/features/notifications/data/models/app_notification.dart';
import 'package:kikapp/features/notifications/data/repositories/notifications_repository.dart';

class _FakeNotificationsRepository implements NotificationsRepository {
  final List<AppNotification> items = [];
  int fetchCalls = 0;
  int markReadCalls = 0;

  @override
  Future<NotificationsPage> fetchNotifications({
    required String uid,
    Object? lastDoc,
    int limit = NotificationsRepository.defaultPageSize,
  }) async {
    fetchCalls += 1;
    final filtered =
        items.where((n) => n.toUid == uid).toList(growable: false);
    final start = lastDoc is int ? lastDoc : 0;
    final pageItems = filtered.skip(start).take(limit).toList(growable: false);
    final nextCursor = start + pageItems.length;
    return (
      items: pageItems,
      lastDoc: nextCursor,
      hasMore: pageItems.length == limit && nextCursor < filtered.length,
    );
  }

  @override
  Future<int> getUnreadCount(String uid) async {
    return items.where((n) => n.toUid == uid && !n.read).length;
  }

  @override
  Future<void> markAsRead(String notifId) async {
    markReadCalls += 1;
    final index = items.indexWhere((n) => n.id == notifId);
    if (index != -1) {
      items[index] = items[index].copyWith(read: true);
    }
  }
}

void main() {
  group('AppNotification model', () {
    test('round-trips via map', () {
      final notif = AppNotification(
        id: 'n1',
        toUid: 'u1',
        title: 'Yeni Başvuru',
        subtitle: 'Garson İlanı',
        message: 'Ahmet başvurdu.',
        createdAt: DateTime.utc(2026, 11, 30, 10),
        read: false,
      );

      expect(notif.isUnread, isTrue);
      expect(AppNotification.fromMap(notif.toMap(), id: 'n1'), equals(notif));
    });
  });

  group('NotificationsCubit', () {
    late _FakeNotificationsRepository repo;
    late NotificationsCubit cubit;

    setUp(() {
      repo = _FakeNotificationsRepository();
      cubit = NotificationsCubit(notificationsRepository: repo);
    });

    tearDown(() => cubit.close());

    test('loads paginated notifications, tracks unreadCount and marks read without duplicate writes',
        () async {
      for (var i = 1; i <= 18; i++) {
        repo.items.add(
          AppNotification(
            id: 'n$i',
            toUid: 'u1',
            title: 'Bildirim $i',
            subtitle: 'Alt $i',
            message: 'Detay $i',
            createdAt: DateTime.utc(2026, 11, 30, 10, i),
            read: i > 5,
          ),
        );
      }

      await cubit.loadNotifications('u1');
      expect(cubit.state.notifications, hasLength(15));
      expect(cubit.state.hasMore, isTrue);
      expect(cubit.state.unreadCount, 5);
      expect(cubit.state.hasUnread, isTrue);

      // Tekrar çağrıda gereksiz okuma yapılmaz.
      await cubit.loadNotifications('u1');
      expect(repo.fetchCalls, 1);

      await cubit.loadMore('u1');
      expect(cubit.state.notifications, hasLength(18));
      expect(cubit.state.hasMore, isFalse);

      await cubit.selectNotification(cubit.state.notifications.first);
      expect(cubit.state.notifications.first.read, isTrue);
      expect(cubit.state.unreadCount, 4);
      expect(repo.markReadCalls, 1);

      // Zaten okunmuş bildirimi tekrar işaretlemede yazma atılmaz.
      await cubit.markAsRead('n1');
      expect(repo.markReadCalls, 1);
    });
  });
}
