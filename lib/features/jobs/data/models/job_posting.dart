import 'package:equatable/equatable.dart';

import '../../../../core/constants/strings.dart';
import '../../../../core/utils/validators.dart';
import '../../../auth/data/models/listing_consent.dart';
import 'job_status.dart';
import 'job_type.dart';

/// KİK App normal iş ilanı veri modeli (`jobs/{jobId}`).
///
/// İş veren tarafından `partTime` veya `fullTime` çalışma tipiyle oluşturulur.
/// `tags` alanı her zaman `[profession, subProfession]` biçimindedir; ilan
/// yayınlandıktan sonra `profession`, `subProfession`, `jobType` ve `tags`
/// alanları kilitlenir ve güncellenemez.
class JobPosting extends Equatable {
  const JobPosting({
    required this.id,
    required this.ownerUid,
    required this.title,
    this.subtitle = '',
    this.description = '',
    this.salaryRange = '',
    required this.profession,
    required this.subProfession,
    required this.tags,
    required this.jobType,
    this.requiresSkills = false,
    this.requiredSkills = '',
    this.status = JobStatus.open,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String ownerUid;
  final String title;
  final String subtitle;
  final String description;
  final String salaryRange;
  final String profession;
  final String subProfession;
  final List<String> tags;
  final JobType jobType;
  final bool requiresSkills;
  final String requiredSkills;
  final JobStatus status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isOpen => status == JobStatus.open;
  bool get isClosed => status == JobStatus.closed;

  /// Güvenlik kurallarıyla uyumlu 2 elemanlı `[profession, subProfession]` dizisi üretir.
  static List<String> buildTags(String profession, String subProfession) {
    return List<String>.unmodifiable([
      profession.trim(),
      subProfession.trim(),
    ]);
  }

  /// İlan oluşturma girdi alanlarını doğrular; hata varsa Türkçe mesaj döner.
  static String? validateCreate({
    required String ownerUid,
    required String title,
    required String description,
    required String profession,
    required String subProfession,
  }) {
    if (ownerUid.trim().isEmpty) {
      return AppStrings.errorUnauthenticated;
    }
    return AppValidators.validateRequired(title, fieldName: 'İlan Başlığı') ??
        AppValidators.validateRequired(
          description,
          fieldName: 'İlan Açıklaması',
        ) ??
        AppValidators.validateRequired(profession, fieldName: 'Meslek') ??
        AppValidators.validateRequired(
          subProfession,
          fieldName: 'Alt Kategori',
        );
  }

  /// İlan düzenlemede düzenlenebilir alanları doğrular; hata varsa Türkçe mesaj döner.
  static String? validateUpdate({
    required String title,
    required String description,
  }) {
    return AppValidators.validateRequired(title, fieldName: 'İlan Başlığı') ??
        AppValidators.validateRequired(
          description,
          fieldName: 'İlan Açıklaması',
        );
  }

  /// Kilitli kategori ve çalışma tipi alanlarının [other] ile aynı olup olmadığını kontrol eder.
  bool hasSameLockedFields(JobPosting other) {
    if (profession != other.profession ||
        subProfession != other.subProfession ||
        jobType != other.jobType ||
        tags.length != other.tags.length) {
      return false;
    }
    for (var i = 0; i < tags.length; i++) {
      if (tags[i] != other.tags[i]) return false;
    }
    return true;
  }

  /// İki etiket listesinin sıra ve içerik açısından eşitliğini denetler.
  static bool areTagsEqual(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].trim() != b[i].trim()) return false;
    }
    return true;
  }

  factory JobPosting.fromMap(Map<String, dynamic> map, {String? id}) {
    final resolvedId = (id ?? map['id'] as String? ?? '').trim();
    final profession = (map['profession'] as String? ?? '').trim();
    final subProfession = (map['subProfession'] as String? ?? '').trim();
    final parsedTags = _parseStringList(map['tags']);

    return JobPosting(
      id: resolvedId,
      ownerUid: (map['ownerUid'] as String? ?? '').trim(),
      title: (map['title'] as String? ?? '').trim(),
      subtitle: (map['subtitle'] as String? ?? '').trim(),
      description: (map['description'] as String? ?? '').trim(),
      salaryRange: (map['salaryRange'] as String? ?? '').trim(),
      profession: profession,
      subProfession: subProfession,
      tags: parsedTags.isEmpty &&
              profession.isNotEmpty &&
              subProfession.isNotEmpty
          ? buildTags(profession, subProfession)
          : parsedTags,
      jobType: JobType.tryFromValue(map['jobType'] as String?) ??
          JobType.fullTime,
      requiresSkills: map['requiresSkills'] == true,
      requiredSkills: (map['requiredSkills'] as String? ?? '').trim(),
      status: JobStatus.tryFromValue(map['status'] as String?) ??
          JobStatus.open,
      createdAt: parseModelDateTime(map['createdAt']),
      updatedAt: parseModelDateTime(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'ownerUid': ownerUid.trim(),
      'title': title.trim(),
      'subtitle': subtitle.trim(),
      'description': description.trim(),
      'salaryRange': salaryRange.trim(),
      'profession': profession.trim(),
      'subProfession': subProfession.trim(),
      'tags': List<String>.from(tags),
      'jobType': jobType.value,
      'requiresSkills': requiresSkills,
      'requiredSkills': requiresSkills ? requiredSkills.trim() : '',
      'status': status.value,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  /// Lokal JSON cache için tarih alanları ISO-8601 metnine çevrilmiş harita üretir.
  Map<String, dynamic> toJsonMap() {
    return {
      ...toMap(),
      'createdAt': createdAt?.toUtc().toIso8601String(),
      'updatedAt': updatedAt?.toUtc().toIso8601String(),
    };
  }

  /// Kilitli kategori ve tip alanlarını koruyarak yalnızca düzenlenebilir alanları günceller.
  JobPosting copyWithEditable({
    String? title,
    String? subtitle,
    String? description,
    String? salaryRange,
    bool? requiresSkills,
    String? requiredSkills,
    JobStatus? status,
    Object? updatedAt = _jobUnset,
  }) {
    final nextRequiresSkills = requiresSkills ?? this.requiresSkills;
    return JobPosting(
      id: id,
      ownerUid: ownerUid,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      description: description ?? this.description,
      salaryRange: salaryRange ?? this.salaryRange,
      profession: profession,
      subProfession: subProfession,
      tags: tags,
      jobType: jobType,
      requiresSkills: nextRequiresSkills,
      requiredSkills: nextRequiresSkills
          ? (requiredSkills ?? this.requiredSkills)
          : '',
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: identical(updatedAt, _jobUnset)
          ? this.updatedAt
          : updatedAt as DateTime?,
    );
  }

  JobPosting copyWith({
    String? id,
    String? ownerUid,
    String? title,
    String? subtitle,
    String? description,
    String? salaryRange,
    String? profession,
    String? subProfession,
    List<String>? tags,
    JobType? jobType,
    bool? requiresSkills,
    String? requiredSkills,
    JobStatus? status,
    Object? createdAt = _jobUnset,
    Object? updatedAt = _jobUnset,
  }) {
    final nextRequiresSkills = requiresSkills ?? this.requiresSkills;
    return JobPosting(
      id: id ?? this.id,
      ownerUid: ownerUid ?? this.ownerUid,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      description: description ?? this.description,
      salaryRange: salaryRange ?? this.salaryRange,
      profession: profession ?? this.profession,
      subProfession: subProfession ?? this.subProfession,
      tags: tags ?? this.tags,
      jobType: jobType ?? this.jobType,
      requiresSkills: nextRequiresSkills,
      requiredSkills: nextRequiresSkills
          ? (requiredSkills ?? this.requiredSkills)
          : '',
      status: status ?? this.status,
      createdAt: identical(createdAt, _jobUnset)
          ? this.createdAt
          : createdAt as DateTime?,
      updatedAt: identical(updatedAt, _jobUnset)
          ? this.updatedAt
          : updatedAt as DateTime?,
    );
  }

  static List<String> _parseStringList(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<String>()
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }

  @override
  List<Object?> get props => [
        id,
        ownerUid,
        title,
        subtitle,
        description,
        salaryRange,
        profession,
        subProfession,
        tags,
        jobType,
        requiresSkills,
        requiredSkills,
        status,
        createdAt,
        updatedAt,
      ];
}

const Object _jobUnset = Object();
