import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/error_mapper.dart';
import '../data/models/app_notification.dart';
import '../data/repositories/notifications_repository.dart';
import 'notifications_state.dart';

/// KİK App uygulama içi bildirimler (`notifications`) Cubit'i.
///
/// Bildirim listesinin sayfalı okunmasını, `count().get()` ile alt menü
/// okunmamış rozeti sayacını ve bildirim açıldığında okundu işaretlenmesini
/// yönetir.
class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit({required NotificationsRepository notificationsRepository})
      : _repository = notificationsRepository,
        super(const NotificationsState());

  final NotificationsRepository _repository;

  /// Bildirim listesinin ilk sayfasını ve güncel okunmamış sayacını yükler.
  Future<void> loadNotifications(
    String uid, {
    bool refresh = false,
  }) async {
    if (!refresh && state.hasLoaded) return;
    if (state.isLoading) return;

    emit(state.copyWith(isLoading: true, failure: null));
    try {
      final page = await _repository.fetchNotifications(uid: uid);
      final unreadCount = await _repository.getUnreadCount(uid);

      emit(
        state.copyWith(
          notifications: List.unmodifiable(page.items),
          lastDoc: page.lastDoc,
          hasMore: page.hasMore,
          hasLoaded: true,
          isLoading: false,
          isLoadingMore: false,
          unreadCount: unreadCount,
          failure: null,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          isLoading: false,
          failure: ErrorMapper.map(error),
        ),
      );
    }
  }

  /// Bildirim listesinin bir sonraki sayfasını yükler (`limit(15)`).
  Future<void> loadMore(String uid) async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;

    emit(state.copyWith(isLoadingMore: true, failure: null));
    try {
      final page = await _repository.fetchNotifications(
        uid: uid,
        lastDoc: state.lastDoc,
      );
      emit(
        state.copyWith(
          notifications: _mergeUniqueById(state.notifications, page.items),
          lastDoc: page.lastDoc,
          hasMore: page.hasMore,
          isLoadingMore: false,
          failure: null,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          isLoadingMore: false,
          failure: ErrorMapper.map(error),
        ),
      );
    }
  }

  /// Yalnızca okunmamış bildirim sayacını `count().get()` ile yeniler.
  Future<int> refreshUnreadCount(String uid) async {
    try {
      final count = await _repository.getUnreadCount(uid);
      emit(state.copyWith(unreadCount: count, failure: null));
      return count;
    } catch (error) {
      emit(state.copyWith(failure: ErrorMapper.map(error)));
      return state.unreadCount;
    }
  }

  /// Belirtilen bildirimi okundu olarak işaretler ve sayacı yerelde günceller.
  Future<bool> markAsRead(String notifId) async {
    final targetIndex = state.notifications.indexWhere(
      (item) => item.id == notifId,
    );
    if (targetIndex != -1 && state.notifications[targetIndex].read) {
      return true;
    }

    try {
      await _repository.markAsRead(notifId);
      final updatedList = state.notifications
          .map(
            (item) => item.id == notifId ? item.copyWith(read: true) : item,
          )
          .toList(growable: false);

      final nextUnread = state.unreadCount > 0 ? state.unreadCount - 1 : 0;
      final updatedSelected = state.selectedNotification?.id == notifId
          ? state.selectedNotification!.copyWith(read: true)
          : state.selectedNotification;

      emit(
        state.copyWith(
          notifications: List.unmodifiable(updatedList),
          unreadCount: nextUnread,
          selectedNotification: updatedSelected,
          failure: null,
        ),
      );
      return true;
    } catch (error) {
      emit(state.copyWith(failure: ErrorMapper.map(error)));
      return false;
    }
  }

  /// Bildirim detayını seçer; okunmamışsa otomatik okundu olarak işaretler.
  Future<void> selectNotification(AppNotification notification) async {
    emit(state.copyWith(selectedNotification: notification, failure: null));
    if (notification.isUnread) {
      await markAsRead(notification.id);
    }
  }

  /// Oturum değiştiğinde bildirim önbelleğini sıfırlar.
  void reset() => emit(const NotificationsState());

  List<AppNotification> _mergeUniqueById(
    List<AppNotification> existing,
    List<AppNotification> incoming,
  ) {
    final seenIds = existing.map((item) => item.id).toSet();
    final merged = List<AppNotification>.from(existing);
    for (final item in incoming) {
      if (seenIds.add(item.id)) {
        merged.add(item);
      }
    }
    return List.unmodifiable(merged);
  }
}
