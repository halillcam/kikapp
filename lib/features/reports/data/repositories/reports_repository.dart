import '../models/job_report.dart';
import '../models/report_job_type.dart';

/// İlan şikayet (`reports/{jobId}_{reporterUid}`) oluşturma soyut repository arayüzü.
///
/// `ReportsCubit` yalnızca bu arayüze bağımlıdır.
abstract interface class ReportsRepository {
  /// Seçilen ilan için tek seferlik şikayet kaydı oluşturur.
  Future<JobReport> submitReport({
    required String jobId,
    required ReportJobType jobType,
    required String reporterUid,
    required String reason,
    String? note,
  });
}
