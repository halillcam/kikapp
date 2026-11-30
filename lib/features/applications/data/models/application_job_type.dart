/// Başvurunun ait olduğu ilan türünü temsil eder (`normal` | `daily`).
///
/// Normal ilan başvurularında `cvSnapshot`, günlük iş başvurularında ise
/// `applicantSnapshot` zorunludur.
enum ApplicationJobType {
  normal('normal'),
  daily('daily');

  const ApplicationJobType(this.value);

  final String value;

  /// Firestore dize değerinden [ApplicationJobType] çözer.
  static ApplicationJobType fromValue(String? raw) {
    for (final type in ApplicationJobType.values) {
      if (type.value == raw) return type;
    }
    throw FormatException('Geçersiz başvuru ilan türü: $raw');
  }

  /// Firestore dize değerini güvenli biçimde çözer; tanınmazsa `null` döner.
  static ApplicationJobType? tryFromValue(String? raw) {
    for (final type in ApplicationJobType.values) {
      if (type.value == raw) return type;
    }
    return null;
  }
}
