import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/errors/failures.dart';
import '../models/job_report.dart';
import '../models/report_job_type.dart';
import 'reports_repository.dart';

/// [ReportsRepository] arayüzünün Cloud Firestore implementasyonu.
///
/// `reports` koleksiyonunda `allow read: if false;` kuralı bulunduğundan
/// ön okuma (`get()`) yapmadan doğrudan `reports/{jobId}_{reporterUid}`
/// dokümanını oluşturur; ikinci gönderim sunucu kuralı tarafından engellenir.
class FirestoreReportsRepository implements ReportsRepository {
  FirestoreReportsRepository({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _reportsRef =>
      _firestore.collection('reports');

  @override
  Future<JobReport> submitReport({
    required String jobId,
    required ReportJobType jobType,
    required String reporterUid,
    required String reason,
    String? note,
  }) async {
    final validationError = JobReport.validate(
      jobId: jobId,
      reporterUid: reporterUid,
      reason: reason,
      note: note,
    );
    if (validationError != null) {
      throw ValidationFailure(validationError);
    }

    final trimmedJobId = jobId.trim();
    final trimmedReporter = reporterUid.trim();
    final trimmedReason = reason.trim();
    final trimmedNote = note?.trim();
    final resolvedNote =
        (trimmedNote == null || trimmedNote.isEmpty) ? null : trimmedNote;
    final reportId = JobReport.buildId(trimmedJobId, trimmedReporter);
    final now = DateTime.now();

    final report = JobReport(
      id: reportId,
      jobId: trimmedJobId,
      jobType: jobType,
      reporterUid: trimmedReporter,
      reason: trimmedReason,
      note: resolvedNote,
      createdAt: now,
    );

    final payload = report.toMap()..remove('id');
    await _reportsRef.doc(reportId).set(payload);
    return report;
  }
}
