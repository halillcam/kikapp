import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../data/models/app_notification.dart';

/// Bildirim ekranı (24) ve alt menü rozeti sayacı state tanımı.
class NotificationsState extends Equatable {
  const NotificationsState({
    this.notifications = const [],
    this.lastDoc,
    this.hasMore = false,
    this.hasLoaded = false,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.unreadCount = 0,
    this.selectedNotification,
    this.failure,
  });

  final List<AppNotification> notifications;
  final Object? lastDoc;
  final bool hasMore;
  final bool hasLoaded;
  final bool isLoading;
  final bool isLoadingMore;
  final int unreadCount;
  final AppNotification? selectedNotification;
  final Failure? failure;

  bool get hasUnread => unreadCount > 0;

  NotificationsState copyWith({
    List<AppNotification>? notifications,
    Object? lastDoc = _notifStateUnset,
    bool? hasMore,
    bool? hasLoaded,
    bool? isLoading,
    bool? isLoadingMore,
    int? unreadCount,
    Object? selectedNotification = _notifStateUnset,
    Object? failure = _notifStateUnset,
  }) {
    return NotificationsState(
      notifications: notifications ?? this.notifications,
      lastDoc: identical(lastDoc, _notifStateUnset) ? this.lastDoc : lastDoc,
      hasMore: hasMore ?? this.hasMore,
      hasLoaded: hasLoaded ?? this.hasLoaded,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      unreadCount: unreadCount ?? this.unreadCount,
      selectedNotification: identical(selectedNotification, _notifStateUnset)
          ? this.selectedNotification
          : selectedNotification as AppNotification?,
      failure: identical(failure, _notifStateUnset)
          ? this.failure
          : failure as Failure?,
    );
  }

  @override
  List<Object?> get props => [
        notifications,
        lastDoc,
        hasMore,
        hasLoaded,
        isLoading,
        isLoadingMore,
        unreadCount,
        selectedNotification,
        failure,
      ];
}

const Object _notifStateUnset = Object();
