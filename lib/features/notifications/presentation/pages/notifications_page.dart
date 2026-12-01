import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../cubit/notifications_cubit.dart';
import '../../cubit/notifications_state.dart';
import '../../data/models/app_notification.dart';
import '../widgets/notification_tile.dart';
import 'notification_detail_page.dart';

/// Uygulama içi bildirimler ekranı (Ekran 24 — Stitch "Bildirimler" tasarımı).
///
/// Spark kota kurallarına uygun olarak `get()` + pull-to-refresh + `limit(15)`
/// sayfalama ile çalışır; bildirimleri "BUGÜN" ve "DAHA ÖNCE" başlıkları altında
/// gruplar ve açılan bildirimi otomatik okundu işaretler.
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({
    super.key,
    required this.uid,
  });

  final String uid;

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  @override
  void initState() {
    super.initState();
    context.read<NotificationsCubit>().loadNotifications(widget.uid);
  }

  bool _isToday(DateTime? date) {
    if (date == null) return false;
    final now = DateTime.now();
    final local = date.toLocal();
    return local.year == now.year &&
        local.month == now.month &&
        local.day == now.day;
  }

  List<_NotificationListEntry> _buildEntries(List<AppNotification> items) {
    final todayItems = <AppNotification>[];
    final earlierItems = <AppNotification>[];

    for (final item in items) {
      if (_isToday(item.createdAt)) {
        todayItems.add(item);
      } else {
        earlierItems.add(item);
      }
    }

    final entries = <_NotificationListEntry>[];
    if (todayItems.isNotEmpty) {
      entries.add(
        const _NotificationListEntry.header(
          AppStrings.notificationsSectionToday,
        ),
      );
      entries.addAll(todayItems.map(_NotificationListEntry.item));
    }
    if (earlierItems.isNotEmpty) {
      entries.add(
        const _NotificationListEntry.header(
          AppStrings.notificationsSectionEarlier,
        ),
      );
      entries.addAll(earlierItems.map(_NotificationListEntry.item));
    }
    return entries;
  }

  Future<void> _openNotification(AppNotification notification) async {
    final cubit = context.read<NotificationsCubit>();
    await cubit.selectNotification(notification);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NotificationDetailPage(notification: notification),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.notificationsTitle),
        automaticallyImplyLeading: false,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(AppPaddings.dividerThickness),
          child: Divider(),
        ),
      ),
      body: BlocBuilder<NotificationsCubit, NotificationsState>(
        builder: (context, state) {
          if (state.isLoading && !state.hasLoaded) {
            return const LoadingView();
          }

          if (state.failure != null && state.notifications.isEmpty) {
            return ErrorView(
              message: state.failure!.message,
              onRetry: () => context
                  .read<NotificationsCubit>()
                  .loadNotifications(widget.uid, refresh: true),
            );
          }

          if (state.notifications.isEmpty) {
            return RefreshIndicator(
              onRefresh: () => context
                  .read<NotificationsCubit>()
                  .loadNotifications(widget.uid, refresh: true),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: AppPaddings.xxxl),
                  EmptyStateView(
                    icon: Icons.notifications_none_outlined,
                    title: AppStrings.emptyNotificationsTitle,
                    subtitle: AppStrings.emptyNotificationsSubtitle,
                  ),
                ],
              ),
            );
          }

          final entries = _buildEntries(state.notifications);
          final itemCount = entries.length + (state.isLoadingMore ? 1 : 0);

          return NotificationListener<ScrollNotification>(
            onNotification: (scrollInfo) {
              if (scrollInfo.metrics.pixels >=
                      scrollInfo.metrics.maxScrollExtent - 160 &&
                  state.hasMore &&
                  !state.isLoadingMore) {
                context.read<NotificationsCubit>().loadMore(widget.uid);
              }
              return false;
            },
            child: RefreshIndicator(
              onRefresh: () => context
                  .read<NotificationsCubit>()
                  .loadNotifications(widget.uid, refresh: true),
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: itemCount,
                itemBuilder: (context, index) {
                  if (index >= entries.length) {
                    return const LoadingView(isCompact: true);
                  }

                  final entry = entries[index];
                  if (entry.header != null) {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppPaddings.lg,
                        AppPaddings.lg,
                        AppPaddings.lg,
                        AppPaddings.xs,
                      ),
                      child: Text(
                        entry.header!,
                        style: AppStyles.sectionLabel,
                      ),
                    );
                  }

                  final notif = entry.notification!;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      NotificationTile(
                        notification: notif,
                        onTap: () => _openNotification(notif),
                      ),
                      const Divider(
                        indent: AppPaddings.lg,
                        endIndent: AppPaddings.lg,
                      ),
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _NotificationListEntry {
  const _NotificationListEntry.header(this.header) : notification = null;
  const _NotificationListEntry.item(this.notification) : header = null;

  final String? header;
  final AppNotification? notification;
}
