import 'package:equatable/equatable.dart';

import '../../../auth/data/models/listing_consent.dart';
import '../../../cv/data/models/user_cv.dart';
import 'applicant_snapshot.dart';
import 'application_job_type.dart';
import 'application_status.dart';

/// KİK App iş başvurusu veri modeli (`applications/{jobId}_{applicantUid}`).
///
/// Çift başvuruyu önlemek için doküman kimliği her zaman `{jobId}_{applicantUid}`
/// biçimindedir. Normal ilanlarda `cvSnapshot`, günlük işlerde `applicantSnapshot`
/// taşır; her iki türde de başvuru anındaki paylaşım onayı (`shareConsentAt`)
/// zorunludur.
class JobApplication extends Equatable {
  const JobApplication({
    required this.id,
    required this.jobId,
    required this.jobType,
    required this.applicantUid,
    required this.employerUid,
    required this.jobTitle,
    required this.applicantName,
    this.cvSnapshot,
    this.applicantSnapshot,
    this.status = ApplicationStatus.pending,
    this.employerMessage,
    this.createdAt,
    this.shareConsentAt,
    this.respondedAt,
  });

  final String id;
  final String jobId;
  final ApplicationJobType jobType;
  final String applicantUid;
  final String employerUid;
  final String jobTitle;
  final String applicantName;
  final Map<String, dynamic>? cvSnapshot;
  final ApplicantSnapshot? applicantSnapshot;
  final ApplicationStatus status;
  final String? employerMessage;
  final DateTime? createdAt;
  final DateTime? shareConsentAt;
  final DateTime? respondedAt;

  bool get isPending => status == ApplicationStatus.pending;
  bool get isApproved => status == ApplicationStatus.approved;
  bool get isRejected => status == ApplicationStatus.rejected;
  bool get isNormal => jobType == ApplicationJobType.normal;
  bool get isDaily => jobType == ApplicationJobType.daily;

  /// Normal iş başvurusunda saklanan `cvSnapshot` haritasını [UserCv] olarak çözer.
  UserCv? get parsedCvSnapshot {
    if (cvSnapshot == null) return null;
    return UserCv.fromMap(cvSnapshot!, uid: applicantUid);
  }

  /// Çift başvuruyu engelleyen deterministik Firestore doküman ID'si üretir.
  static String buildId(String jobId, String applicantUid) {
    return '${jobId.trim()}_${applicantUid.trim()}';
  }

  factory JobApplication.fromMap(Map<String, dynamic> map, {String? id}) {
    final resolvedId = (id ?? map['id'] as String? ?? '').trim();

    Map<String, dynamic>? parsedCv;
    final rawCv = map['cvSnapshot'];
    if (rawCv is Map<String, dynamic>) {
      parsedCv = Map<String, dynamic>.unmodifiable(rawCv);
    } else if (rawCv is Map) {
      parsedCv = Map<String, dynamic>.unmodifiable(
        Map<String, dynamic>.from(rawCv),
      );
    }

    ApplicantSnapshot? parsedApplicant;
    final rawApplicant = map['applicantSnapshot'];
    if (rawApplicant is Map<String, dynamic>) {
      parsedApplicant = ApplicantSnapshot.fromMap(rawApplicant);
    } else if (rawApplicant is Map) {
      parsedApplicant = ApplicantSnapshot.fromMap(
        Map<String, dynamic>.from(rawApplicant),
      );
    }

    final rawMessage = map['employerMessage'] as String?;
    final trimmedMessage = rawMessage?.trim();

    return JobApplication(
      id: resolvedId,
      jobId: (map['jobId'] as String? ?? '').trim(),
      jobType: ApplicationJobType.tryFromValue(map['jobType'] as String?) ??
          ApplicationJobType.normal,
      applicantUid: (map['applicantUid'] as String? ?? '').trim(),
      employerUid: (map['employerUid'] as String? ?? '').trim(),
      jobTitle: (map['jobTitle'] as String? ?? '').trim(),
      applicantName: (map['applicantName'] as String? ?? '').trim(),
      cvSnapshot: parsedCv,
      applicantSnapshot: parsedApplicant,
      status: ApplicationStatus.tryFromValue(map['status'] as String?) ??
          ApplicationStatus.pending,
      employerMessage:
          (trimmedMessage == null || trimmedMessage.isEmpty) ? null : trimmedMessage,
      createdAt: parseModelDateTime(map['createdAt']),
      shareConsentAt: parseModelDateTime(map['shareConsentAt']),
      respondedAt: parseModelDateTime(map['respondedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'jobId': jobId.trim(),
      'jobType': jobType.value,
      'applicantUid': applicantUid.trim(),
      'employerUid': employerUid.trim(),
      'jobTitle': jobTitle.trim(),
      'applicantName': applicantName.trim(),
      'cvSnapshot': cvSnapshot,
      'applicantSnapshot': applicantSnapshot?.toMap(),
      'status': status.value,
      'employerMessage': employerMessage,
      'createdAt': createdAt,
      'shareConsentAt': shareConsentAt,
      'respondedAt': respondedAt,
    };
  }

  JobApplication copyWith({
    String? id,
    String? jobId,
    ApplicationJobType? jobType,
    String? applicantUid,
    String? employerUid,
    String? jobTitle,
    String? applicantName,
    Object? cvSnapshot = _appUnset,
    Object? applicantSnapshot = _appUnset,
    ApplicationStatus? status,
    Object? employerMessage = _appUnset,
    Object? createdAt = _appUnset,
    Object? shareConsentAt = _appUnset,
    Object? respondedAt = _appUnset,
  }) {
    return JobApplication(
      id: id ?? this.id,
      jobId: jobId ?? this.jobId,
      jobType: jobType ?? this.jobType,
      applicantUid: applicantUid ?? this.applicantUid,
      employerUid: employerUid ?? this.employerUid,
      jobTitle: jobTitle ?? this.jobTitle,
      applicantName: applicantName ?? this.applicantName,
      cvSnapshot: identical(cvSnapshot, _appUnset)
          ? this.cvSnapshot
          : cvSnapshot as Map<String, dynamic>?,
      applicantSnapshot: identical(applicantSnapshot, _appUnset)
          ? this.applicantSnapshot
          : applicantSnapshot as ApplicantSnapshot?,
      status: status ?? this.status,
      employerMessage: identical(employerMessage, _appUnset)
          ? this.employerMessage
          : employerMessage as String?,
      createdAt: identical(createdAt, _appUnset)
          ? this.createdAt
          : createdAt as DateTime?,
      shareConsentAt: identical(shareConsentAt, _appUnset)
          ? this.shareConsentAt
          : shareConsentAt as DateTime?,
      respondedAt: identical(respondedAt, _appUnset)
          ? this.respondedAt
          : respondedAt as DateTime?,
    );
  }

  @override
  List<Object?> get props => [
        id,
        jobId,
        jobType,
        applicantUid,
        employerUid,
        jobTitle,
        applicantName,
        cvSnapshot,
        applicantSnapshot,
        status,
        employerMessage,
        createdAt,
        shareConsentAt,
        respondedAt,
      ];
}

const Object _appUnset = Object();
