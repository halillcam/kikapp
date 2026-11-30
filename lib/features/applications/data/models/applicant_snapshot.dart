import 'package:equatable/equatable.dart';

/// Günlük iş başvurusunda `applications/{id}.applicantSnapshot` altında
/// saklanan denormalize başvuran özet bilgisi.
///
/// İş veren `users/{uid}` dokümanını okumak zorunda kalmadan başvuranın
/// ad soyad, telefon ve meslek bilgilerini doğrudan başvuru kaydından görür.
class ApplicantSnapshot extends Equatable {
  const ApplicantSnapshot({
    required this.fullName,
    required this.phone,
    this.professions = const [],
  });

  final String fullName;
  final String phone;
  final List<String> professions;

  factory ApplicantSnapshot.fromMap(Map<String, dynamic> map) {
    final rawProfessions = map['professions'];
    final parsedProfessions = rawProfessions is List
        ? rawProfessions
            .whereType<String>()
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList(growable: false)
        : const <String>[];

    return ApplicantSnapshot(
      fullName: (map['fullName'] as String? ?? '').trim(),
      phone: (map['phone'] as String? ?? '').trim(),
      professions: List.unmodifiable(parsedProfessions),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fullName': fullName.trim(),
      'phone': phone.trim(),
      'professions': List<String>.from(professions),
    };
  }

  ApplicantSnapshot copyWith({
    String? fullName,
    String? phone,
    List<String>? professions,
  }) {
    return ApplicantSnapshot(
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      professions: professions ?? this.professions,
    );
  }

  @override
  List<Object?> get props => [fullName, phone, professions];
}
