import '../models/app_notification.dart';

/// Sayfalamalı bildirim sorgu sonucu.
typedef NotificationsPage = ({
  List<AppNotification> items,
  Object? lastDoc,
  bool hasMore,
});

/// Uygulama içi bildirimler (`notifications`) okuma, sayma ve okundu işaretleme
/// soyut repository arayüzü.
///
/// `NotificationsCubit` yalnızca bu arayüze bağımlıdır.
abstract interface class NotificationsRepository {
  static const int defaultPageSize = 15;

  /// Kullanıcının bildirimlerini en yeniden eskiye sayfalı getirir.
  Future<NotificationsPage> fetchNotifications({
    required String uid,
    Object? lastDoc,
    int limit = defaultPageSize,
  });

  /// Kullanıcının okunmamış bildirim sayısını `count().get()` ile döner.
  Future<int> getUnreadCount(String uid);

  /// Belirtilen bildirimi okundu (`read = true`) olarak işaretler.
  Future<void> markAsRead(String notifId);
}
