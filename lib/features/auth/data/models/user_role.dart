import '../../../../core/constants/strings.dart';

/// KİK App kullanıcı rollerini temsil eder.
///
/// Firestore `users/{uid}.role` alanı ve `firebase/firestore.rules` kuralları
/// ile birebir uyumlu sabit dize değerleri üretir.
enum UserRole {
  jobSeeker('jobSeeker', AppStrings.roleJobSeeker),
  employer('employer', AppStrings.roleEmployer),
  campaignPartner('campaignPartner', AppStrings.roleCampaignPartner);

  const UserRole(this.value, this.displayName);

  final String value;
  final String displayName;

  /// Kayıt ekranından seçilebilen roller (kampanyacı yalnızca konsoldan açılır).
  bool get isSelfRegistrable =>
      this == UserRole.jobSeeker || this == UserRole.employer;

  /// Firestore dize değerinden [UserRole] döndürür; tanınmayan değerde hata fırlatır.
  static UserRole fromValue(String? raw) {
    for (final role in UserRole.values) {
      if (role.value == raw) return role;
    }
    throw FormatException('Geçersiz kullanıcı rolü: $raw');
  }

  /// Firestore dize değerini güvenli biçimde çözer; geçersizse `null` döner.
  static UserRole? tryFromValue(String? raw) {
    for (final role in UserRole.values) {
      if (role.value == raw) return role;
    }
    return null;
  }
}
