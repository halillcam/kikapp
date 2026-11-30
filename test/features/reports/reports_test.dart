import 'package:flutter_test/flutter_test.dart';
import 'package:kikapp/core/constants/strings.dart';
import 'package:kikapp/core/errors/failures.dart';
import 'package:kikapp/features/reports/cubit/reports_cubit.dart';
import 'package:kikapp/features/reports/cubit/reports_state.dart';
import 'package:kikapp/features/reports/data/models/job_report.dart';
import 'package:kikapp/features/reports/data/models/report_job_type.dart';
import 'package:kikapp/features/reports/data/repositories/reports_repository.dart';

class _FakeReportsRepository implements ReportsRepository {
  final List<JobReport> reports = [];
  int submitCalls = 0;

  @override
  Future<JobReport> submitReport({
    required String jobId,
    required ReportJobType jobType,
    required String reporterUid,
    required String reason,
    String? note,
  }) async {
    submitCalls += 1;
    final report = JobReport(
      id: JobReport.buildId(jobId, reporterUid),
      jobId: jobId.trim(),
      jobType: jobType,
      reporterUid: reporterUid.trim(),
      reason: reason.trim(),
      note: note?.trim().isEmpty ?? true ? null : note!.trim(),
      createdAt: DateTime.utc(2026, 11, 30, 12),
    );
    reports.add(report);
    return report;
  }
}

void main() {
  group('JobReport model', () {
    test('builds deterministic id, validates note length (max 300) and round-trips',
        () {
      expect(JobReport.buildId('j1', 'u1'), 'j1_u1');
      expect(ReportJobType.fromValue('normal'), ReportJobType.normal);
      expect(ReportJobType.fromValue('daily'), ReportJobType.daily);
      expect(() => ReportJobType.fromValue('invalid'), throwsFormatException);

      final tooLongNote = 'a' * 301;
      expect(
        JobReport.validate(
          jobId: 'j1',
          reporterUid: 'u1',
          reason: AppStrings.reportReasons.first,
          note: tooLongNote,
        ),
        AppStrings.validationReportNoteTooLong,
      );

      final validNote = 'a' * 300;
      expect(
        JobReport.validate(
          jobId: 'j1',
          reporterUid: 'u1',
          reason: AppStrings.reportReasons.first,
          note: validNote,
        ),
        isNull,
      );

      final report = JobReport(
        id: 'j1_u1',
        jobId: 'j1',
        jobType: ReportJobType.daily,
        reporterUid: 'u1',
        reason: AppStrings.reportReasons.first,
        note: 'Şüpheli ilan açıklaması.',
        createdAt: DateTime.utc(2026, 11, 30),
      );
      expect(JobReport.fromMap(report.toMap(), id: 'j1_u1'), equals(report));
    });
  });

  group('ReportsCubit', () {
    late _FakeReportsRepository repo;
    late ReportsCubit cubit;

    setUp(() {
      repo = _FakeReportsRepository();
      cubit = ReportsCubit(reportsRepository: repo);
    });

    tearDown(() => cubit.close());

    test('validates reason/note, submits report and blocks duplicate report in session',
        () async {
      final emptyReasonOk = await cubit.submitReport(
        jobId: 'j1',
        jobType: ReportJobType.normal,
        reporterUid: 'u1',
        reason: '   ',
      );
      expect(emptyReasonOk, isFalse);
      expect(cubit.state, isA<ReportsError>());

      final longNoteOk = await cubit.submitReport(
        jobId: 'j1',
        jobType: ReportJobType.normal,
        reporterUid: 'u1',
        reason: AppStrings.reportReasons.first,
        note: 'x' * 301,
      );
      expect(longNoteOk, isFalse);
      expect((cubit.state as ReportsError).failure, isA<ValidationFailure>());

      final ok = await cubit.submitReport(
        jobId: 'j1',
        jobType: ReportJobType.normal,
        reporterUid: 'u1',
        reason: AppStrings.reportReasons.first,
        note: 'Gerçek dışı ücret bilgisi.',
      );
      expect(ok, isTrue);
      expect(cubit.state, isA<ReportsSuccess>());
      expect(cubit.hasReported('j1', 'u1'), isTrue);
      expect(repo.submitCalls, 1);

      cubit.reset();
      expect(cubit.state, isA<ReportsInitial>());
      expect(cubit.hasReported('j1', 'u1'), isTrue);

      final duplicateOk = await cubit.submitReport(
        jobId: 'j1',
        jobType: ReportJobType.normal,
        reporterUid: 'u1',
        reason: AppStrings.reportReasons.last,
      );
      expect(duplicateOk, isFalse);
      expect(cubit.state, isA<ReportsError>());
      expect(repo.submitCalls, 1);
    });
  });
}
