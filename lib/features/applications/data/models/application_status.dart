import '../../../../core/constants/strings.dart';

/// İş başvurusunun değerlendirme durumunu temsil eder (`applications/{id}.status`).
///
/// Başvuru ilk oluşturulduğunda her zaman `pending` olur; yalnızca ilgili
/// ilanın iş vereni tarafından zorunlu geri bildirim mesajıyla `approved`
/// veya `rejected` durumuna geçirilebilir.
enum ApplicationStatus {
  pending('pending', AppStrings.applicationStatusPending),
  approved('approved', AppStrings.applicationStatusApproved),
  rejected('rejected', AppStrings.applicationStatusRejected);

  const ApplicationStatus(this.value, this.displayName);

  final String value;
  final String displayName;

  bool get isPending => this == ApplicationStatus.pending;
  bool get isResponded => !isPending;

  /// Firestore dize değerinden [ApplicationStatus] çözer.
  static ApplicationStatus fromValue(String? raw) {
    for (final status in ApplicationStatus.values) {
      if (status.value == raw) return status;
    }
    throw FormatException('Geçersiz başvuru durumu: $raw');
  }

  /// Firestore dize değerini güvenli biçimde çözer; tanınmazsa `null` döner.
  static ApplicationStatus? tryFromValue(String? raw) {
    for (final status in ApplicationStatus.values) {
      if (status.value == raw) return status;
    }
    return null;
  }
}
