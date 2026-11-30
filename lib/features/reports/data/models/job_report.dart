import 'package:equatable/equatable.dart';

import '../../../../core/constants/strings.dart';
import '../../../../core/utils/validators.dart';
import '../../../auth/data/models/listing_consent.dart';
import 'report_job_type.dart';

/// KİK App ilan şikayet veri modeli (`reports/{jobId}_{reporterUid}`).
///
/// Her kullanıcı bir ilanı yalnızca bir kez şikayet edebilir; doküman kimliği
/// `{jobId}_{reporterUid}` olarak üretilir. `reports` koleksiyonu yalnızca
/// create izinlidir (okuma sadece admin konsolundan yapılır).
class JobReport extends Equatable {
  const JobReport({
    required this.id,
    required this.jobId,
    required this.jobType,
    required this.reporterUid,
    required this.reason,
    this.note,
    this.createdAt,
  });

  static const int maxNoteLength = AppValidators.maxReportNoteLength;

  final String id;
  final String jobId;
  final ReportJobType jobType;
  final String reporterUid;
  final String reason;
  final String? note;
  final DateTime? createdAt;

  /// Tekrarlı şikayeti önleyen deterministik doküman ID'si üretir.
  static String buildId(String jobId, String reporterUid) {
    return '${jobId.trim()}_${reporterUid.trim()}';
  }

  /// Şikayet alanlarını doğrular (`reason` zorunlu, `note` en fazla 300 karakter).
  static String? validate({
    required String jobId,
    required String reporterUid,
    required String reason,
    String? note,
  }) {
    if (jobId.trim().isEmpty) {
      return AppStrings.errorNotFound;
    }
    if (reporterUid.trim().isEmpty) {
      return AppStrings.errorUnauthenticated;
    }
    return AppValidators.validateRequired(reason, fieldName: 'Şikayet Sebebi') ??
        AppValidators.validateReportNote(note);
  }

  factory JobReport.fromMap(Map<String, dynamic> map, {String? id}) {
    final resolvedId = (id ?? map['id'] as String? ?? '').trim();
    final rawNote = map['note'] as String?;
    final trimmedNote = rawNote?.trim();

    return JobReport(
      id: resolvedId,
      jobId: (map['jobId'] as String? ?? '').trim(),
      jobType: ReportJobType.tryFromValue(map['jobType'] as String?) ??
          ReportJobType.normal,
      reporterUid: (map['reporterUid'] as String? ?? '').trim(),
      reason: (map['reason'] as String? ?? '').trim(),
      note: (trimmedNote == null || trimmedNote.isEmpty) ? null : trimmedNote,
      createdAt: parseModelDateTime(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    final trimmedNote = note?.trim();
    return {
      'id': id,
      'jobId': jobId.trim(),
      'jobType': jobType.value,
      'reporterUid': reporterUid.trim(),
      'reason': reason.trim(),
      'note': (trimmedNote == null || trimmedNote.isEmpty) ? null : trimmedNote,
      'createdAt': createdAt,
    };
  }

  @override
  List<Object?> get props => [
        id,
        jobId,
        jobType,
        reporterUid,
        reason,
        note,
        createdAt,
      ];
}
