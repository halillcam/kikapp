import 'package:equatable/equatable.dart';

import '../../../auth/data/models/listing_consent.dart';

/// KİK App uygulama içi bildirim veri modeli (`notifications/{notifId}`).
///
/// İş verene yeni başvuru, iş arayana ise başvurunun onay/red geri bildirimi
/// iletilirken başvuru `WriteBatch` içinde oluşturulur.
class AppNotification extends Equatable {
  const AppNotification({
    required this.id,
    required this.toUid,
    required this.title,
    this.subtitle = '',
    this.message = '',
    this.createdAt,
    this.read = false,
  });

  final String id;
  final String toUid;
  final String title;
  final String subtitle;
  final String message;
  final DateTime? createdAt;
  final bool read;

  bool get isUnread => !read;

  factory AppNotification.fromMap(Map<String, dynamic> map, {String? id}) {
    final resolvedId = (id ?? map['id'] as String? ?? '').trim();
    return AppNotification(
      id: resolvedId,
      toUid: (map['toUid'] as String? ?? '').trim(),
      title: (map['title'] as String? ?? '').trim(),
      subtitle: (map['subtitle'] as String? ?? '').trim(),
      message: (map['message'] as String? ?? '').trim(),
      createdAt: parseModelDateTime(map['createdAt']),
      read: map['read'] == true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'toUid': toUid.trim(),
      'title': title.trim(),
      'subtitle': subtitle.trim(),
      'message': message.trim(),
      'createdAt': createdAt,
      'read': read,
    };
  }

  AppNotification copyWith({
    String? id,
    String? toUid,
    String? title,
    String? subtitle,
    String? message,
    Object? createdAt = _notifUnset,
    bool? read,
  }) {
    return AppNotification(
      id: id ?? this.id,
      toUid: toUid ?? this.toUid,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      message: message ?? this.message,
      createdAt: identical(createdAt, _notifUnset)
          ? this.createdAt
          : createdAt as DateTime?,
      read: read ?? this.read,
    );
  }

  @override
  List<Object?> get props => [
        id,
        toUid,
        title,
        subtitle,
        message,
        createdAt,
        read,
      ];
}

const Object _notifUnset = Object();
