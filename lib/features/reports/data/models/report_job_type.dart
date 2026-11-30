/// Şikayet edilen ilanın türünü temsil eder (`normal` | `daily`).
enum ReportJobType {
  normal('normal'),
  daily('daily');

  const ReportJobType(this.value);

  final String value;

  /// Firestore dize değerinden [ReportJobType] çözer.
  static ReportJobType fromValue(String? raw) {
    for (final type in ReportJobType.values) {
      if (type.value == raw) return type;
    }
    throw FormatException('Geçersiz şikayet ilan türü: $raw');
  }

  /// Firestore dize değerini güvenli biçimde çözer; tanınmazsa `null` döner.
  static ReportJobType? tryFromValue(String? raw) {
    for (final type in ReportJobType.values) {
      if (type.value == raw) return type;
    }
    return null;
  }
}
