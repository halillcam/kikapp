import '../../../../core/constants/strings.dart';

/// İş ilanlarının ve günlük işlerin yayın durumunu temsil eder (`open` | `closed`).
///
/// Açık ilanlar iş arayan akışında listelenir; kapalı ilanlar listeden gizlenir
/// ancak mevcut başvurular korunur ve iş veren yanıt vermeye devam edebilir.
enum JobStatus {
  open('open', AppStrings.jobStatusOpen),
  closed('closed', AppStrings.jobStatusClosed);

  const JobStatus(this.value, this.displayName);

  final String value;
  final String displayName;

  /// Firestore dize değerinden [JobStatus] çözer; bilinmeyen değerde `open` yerine hata fırlatır.
  static JobStatus fromValue(String? raw) {
    for (final status in JobStatus.values) {
      if (status.value == raw) return status;
    }
    throw FormatException('Geçersiz ilan durumu: $raw');
  }

  /// Firestore dize değerini güvenli biçimde çözer; tanınmazsa `null` döner.
  static JobStatus? tryFromValue(String? raw) {
    for (final status in JobStatus.values) {
      if (status.value == raw) return status;
    }
    return null;
  }
}
