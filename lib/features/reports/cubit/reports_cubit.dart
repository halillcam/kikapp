import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/error_mapper.dart';
import '../../../core/errors/failures.dart';
import '../data/models/job_report.dart';
import '../data/models/report_job_type.dart';
import '../data/repositories/reports_repository.dart';
import 'reports_state.dart';

/// KİK App ilan şikayet etme (`reports`) iş mantığı Cubit'i.
///
/// Sebep ve max 300 karakter not doğrulamasını, `{jobId}_{reporterUid}`
/// tekil şikayet gönderimini ve aynı oturumdaki çift gönderim korumasını yönetir.
class ReportsCubit extends Cubit<ReportsState> {
  ReportsCubit({required ReportsRepository reportsRepository})
      : _repository = reportsRepository,
        super(const ReportsInitial());

  final ReportsRepository _repository;
  final Set<String> _submittedReportIds = <String>{};

  /// Kullanıcının bu oturumda ilgili ilanı zaten şikayet edip etmediğini döner.
  bool hasReported(String jobId, String reporterUid) {
    return _submittedReportIds.contains(
      JobReport.buildId(jobId, reporterUid),
    );
  }

  /// Seçilen ilan için şikayet gönderir.
  Future<bool> submitReport({
    required String jobId,
    required ReportJobType jobType,
    required String reporterUid,
    required String reason,
    String? note,
  }) async {
    final reportId = JobReport.buildId(jobId, reporterUid);
    if (_submittedReportIds.contains(reportId)) {
      emit(
        const ReportsError(
          ValidationFailure('Bu ilanı zaten şikayet ettiniz.'),
        ),
      );
      return false;
    }

    final validationError = JobReport.validate(
      jobId: jobId,
      reporterUid: reporterUid,
      reason: reason,
      note: note,
    );
    if (validationError != null) {
      emit(ReportsError(ValidationFailure(validationError)));
      return false;
    }

    emit(const ReportsSubmitting());
    try {
      final report = await _repository.submitReport(
        jobId: jobId,
        jobType: jobType,
        reporterUid: reporterUid,
        reason: reason,
        note: note,
      );
      _submittedReportIds.add(report.id);
      emit(ReportsSuccess(report));
      return true;
    } catch (error) {
      emit(ReportsError(ErrorMapper.map(error)));
      return false;
    }
  }

  /// Bottom sheet kapatıldığında state'i sıfırlar (oturum çift şikayet kaydı korunur).
  void reset() {
    emit(const ReportsInitial());
  }
}
