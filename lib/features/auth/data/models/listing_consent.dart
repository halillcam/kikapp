import 'package:equatable/equatable.dart';

import '../../../../core/constants/strings.dart';

/// Firestore Timestamp, ISO-8601 metin, milisaniye ve [DateTime] değerlerini
/// saf Dart katmanında güvenli biçimde [DateTime] nesnesine çevirir.
DateTime? parseModelDateTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
  try {
    final converted = (value as dynamic).toDate();
    if (converted is DateTime) return converted;
  } catch (_) {
    // Desteklenmeyen zaman türü yoksayılır.
  }
  return null;
}

/// İş arayanın kayıtlı iş arayanlar listesinde görünme açık rıza kaydı.
///
/// `users/{uid}.consentListing` altında saklanır; kayıt sırasında ve Ayarlar
/// ekranındaki gizlilik anahtarı her değiştiğinde güncellenir.
class ListingConsent extends Equatable {
  const ListingConsent({
    required this.accepted,
    this.acceptedAt,
    this.version = AppStrings.consentListingVersion,
  });

  final bool accepted;
  final DateTime? acceptedAt;
  final String version;

  factory ListingConsent.fromMap(Map<String, dynamic> map) {
    final rawVersion = map['version'] as String?;
    return ListingConsent(
      accepted: map['accepted'] == true,
      acceptedAt: parseModelDateTime(map['acceptedAt']),
      version: (rawVersion == null || rawVersion.trim().isEmpty)
          ? AppStrings.consentListingVersion
          : rawVersion,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'accepted': accepted,
      'acceptedAt': acceptedAt,
      'version': version,
    };
  }

  ListingConsent copyWith({
    bool? accepted,
    Object? acceptedAt = _consentUnset,
    String? version,
  }) {
    return ListingConsent(
      accepted: accepted ?? this.accepted,
      acceptedAt: identical(acceptedAt, _consentUnset)
          ? this.acceptedAt
          : acceptedAt as DateTime?,
      version: version ?? this.version,
    );
  }

  @override
  List<Object?> get props => [accepted, acceptedAt, version];
}

const Object _consentUnset = Object();
