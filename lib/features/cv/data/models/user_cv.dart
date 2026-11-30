import 'package:equatable/equatable.dart';

import '../../../auth/data/models/listing_consent.dart';
import 'work_experience.dart';

/// İş arayanın elle girdiği özgeçmiş doküman modeli (`cvs/{uid}`).
///
/// En fazla 3 iş deneyimi (`son3Is`) içerir. `ad`, `soyad` ve `telefon`
/// alanları `users/{uid}` ile senkron tutulur; `toSnapshotMap()` çıktısı
/// Faz 3'te normal iş başvurularındaki `cvSnapshot` alanında kullanılır.
class UserCv extends Equatable {
  const UserCv({
    required this.uid,
    this.ad = '',
    this.soyad = '',
    this.telefon = '',
    this.mail = '',
    this.son3Is = const [],
    this.updatedAt,
  });

  static const int maxWorkExperiences = 3;

  final String uid;
  final String ad;
  final String soyad;
  final String telefon;
  final String mail;
  final List<WorkExperience> son3Is;
  final DateTime? updatedAt;

  /// Ad ve soyadı tek bir tam ad metninde birleştirir.
  String get fullName => [ad.trim(), soyad.trim()]
      .where((part) => part.isNotEmpty)
      .join(' ');

  /// Tam adı `ad` ve `soyad` bileşenlerine böler (son kelime soyad kabul edilir).
  static ({String ad, String soyad}) splitFullName(String fullName) {
    final words = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList(growable: false);
    if (words.isEmpty) return (ad: '', soyad: '');
    if (words.length == 1) return (ad: words.first, soyad: '');
    return (
      ad: words.sublist(0, words.length - 1).join(' '),
      soyad: words.last,
    );
  }

  factory UserCv.fromMap(Map<String, dynamic> map, {String? uid}) {
    final resolvedUid = (uid ?? map['uid'] as String? ?? '').trim();
    final rawJobs = map['son3Is'];
    final parsedJobs = <WorkExperience>[];
    if (rawJobs is List) {
      for (final item in rawJobs) {
        if (parsedJobs.length >= maxWorkExperiences) break;
        if (item is Map<String, dynamic>) {
          parsedJobs.add(WorkExperience.fromMap(item));
        } else if (item is Map) {
          parsedJobs.add(WorkExperience.fromMap(Map<String, dynamic>.from(item)));
        }
      }
    }

    return UserCv(
      uid: resolvedUid,
      ad: (map['ad'] as String? ?? '').trim(),
      soyad: (map['soyad'] as String? ?? '').trim(),
      telefon: (map['telefon'] as String? ?? '').trim(),
      mail: (map['mail'] as String? ?? '').trim(),
      son3Is: List.unmodifiable(parsedJobs),
      updatedAt: parseModelDateTime(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'ad': ad.trim(),
      'soyad': soyad.trim(),
      'telefon': telefon.trim(),
      'mail': mail.trim(),
      'son3Is': son3Is
          .take(maxWorkExperiences)
          .map((job) => job.toMap())
          .toList(growable: false),
      'updatedAt': updatedAt,
    };
  }

  /// Faz 3 normal iş başvurularında `applications/{id}.cvSnapshot` alanına
  /// gömülecek salt okunur özet haritasını üretir.
  Map<String, dynamic> toSnapshotMap() {
    return {
      'uid': uid,
      'ad': ad.trim(),
      'soyad': soyad.trim(),
      'fullName': fullName,
      'telefon': telefon.trim(),
      'mail': mail.trim(),
      'son3Is': son3Is
          .take(maxWorkExperiences)
          .map((job) => job.toMap())
          .toList(growable: false),
      'updatedAt': updatedAt,
    };
  }

  UserCv copyWith({
    String? uid,
    String? ad,
    String? soyad,
    String? telefon,
    String? mail,
    List<WorkExperience>? son3Is,
    Object? updatedAt = _cvUnset,
  }) {
    return UserCv(
      uid: uid ?? this.uid,
      ad: ad ?? this.ad,
      soyad: soyad ?? this.soyad,
      telefon: telefon ?? this.telefon,
      mail: mail ?? this.mail,
      son3Is: son3Is ?? this.son3Is,
      updatedAt: identical(updatedAt, _cvUnset)
          ? this.updatedAt
          : updatedAt as DateTime?,
    );
  }

  @override
  List<Object?> get props => [
        uid,
        ad,
        soyad,
        telefon,
        mail,
        son3Is,
        updatedAt,
      ];
}

const Object _cvUnset = Object();
