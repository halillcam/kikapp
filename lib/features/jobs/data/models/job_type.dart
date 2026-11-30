import '../../../../core/constants/strings.dart';

/// Normal iş ilanlarının çalışma tipini temsil eder (`jobs/{jobId}.jobType`).
///
/// İlan yayınlandıktan sonra çalışma tipi kilitlenir ve güncellenemez;
/// iş veren `İlanlarım` ekranında (23) sekmeleri ayırmak için kullanılır.
enum JobType {
  partTime('partTime', AppStrings.partTimeLabel),
  fullTime('fullTime', AppStrings.fullTimeLabel);

  const JobType(this.value, this.displayName);

  final String value;
  final String displayName;

  /// Firestore dize değerinden [JobType] çözer; geçersiz değerde hata fırlatır.
  static JobType fromValue(String? raw) {
    for (final type in JobType.values) {
      if (type.value == raw) return type;
    }
    throw FormatException('Geçersiz çalışma tipi: $raw');
  }

  /// Firestore dize değerini güvenli biçimde çözer; tanınmazsa `null` döner.
  static JobType? tryFromValue(String? raw) {
    for (final type in JobType.values) {
      if (type.value == raw) return type;
    }
    return null;
  }
}
