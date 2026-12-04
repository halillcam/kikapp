import 'package:equatable/equatable.dart';

import '../../../../core/constants/strings.dart';
import '../../../../core/utils/validators.dart';
import '../../../auth/data/models/listing_consent.dart';
import '../../../jobs/data/models/job_status.dart';

/// KİK App günlük iş ilanı veri modeli (`dailyJobs/{jobId}`).
///
/// CV gerektirmeyen kısa süreli/günlük işleri temsil eder. `dailyBudget` alanı
/// zorunludur; iş arayanın başvurabilmesi için `requirements` listesindeki
/// tüm gereksinimleri beyan olarak işaretlemesi gerekir.
class DailyJob extends Equatable {
  const DailyJob({
    required this.id,
    required this.ownerUid,
    required this.title,
    required this.profession,
    required this.subProfession,
    required this.tags,
    required this.dailyBudget,
    this.location = '',
    this.timeRange = '',
    this.requirements = const [],
    this.requiresSkills = false,
    this.requiredSkills = '',
    this.status = JobStatus.open,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String ownerUid;
  final String title;
  final String profession;
  final String subProfession;
  final List<String> tags;
  final double dailyBudget;
  final String location;
  final String timeRange;
  final List<String> requirements;
  final bool requiresSkills;
  final String requiredSkills;
  final JobStatus status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isOpen => status == JobStatus.open;
  bool get isClosed => status == JobStatus.closed;
  bool get hasRequirements => requirements.isNotEmpty;

  /// Güvenlik kurallarıyla uyumlu 2 elemanlı `[profession, subProfession]` dizisi üretir.
  static List<String> buildTags(String profession, String subProfession) {
    return List<String>.unmodifiable([
      profession.trim(),
      subProfession.trim(),
    ]);
  }

  /// Gereksinim listesini boş satırlardan temizler.
  static List<String> sanitizeRequirements(List<String> raw) {
    return raw
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }

  /// Günlük iş oluşturma alanlarını doğrular; hata varsa Türkçe mesaj döner.
  static String? validateCreate({
    required String ownerUid,
    required String title,
    required String profession,
    required String subProfession,
    required double? dailyBudget,
  }) {
    if (ownerUid.trim().isEmpty) {
      return AppStrings.errorUnauthenticated;
    }
    final textError = AppValidators.validateRequired(
          title,
          fieldName: 'İlan Başlığı',
        ) ??
        AppValidators.validateRequired(profession, fieldName: 'Meslek') ??
        AppValidators.validateRequired(
          subProfession,
          fieldName: 'Alt Kategori',
        );
    if (textError != null) return textError;

    return validateDailyBudget(dailyBudget);
  }

  /// Günlük iş güncelleme alanlarını doğrular; hata varsa Türkçe mesaj döner.
  static String? validateUpdate({
    required String title,
    required double? dailyBudget,
  }) {
    return AppValidators.validateRequired(title, fieldName: 'İlan Başlığı') ??
        validateDailyBudget(dailyBudget);
  }

  /// Zorunlu günlük bütçenin pozitif ve geçerli sayı olduğunu denetler.
  static String? validateDailyBudget(double? dailyBudget) {
    if (dailyBudget == null) {
      return AppStrings.validationFieldRequired(AppStrings.dailyBudgetLabel);
    }
    if (dailyBudget.isNaN || dailyBudget.isInfinite || dailyBudget <= 0) {
      return AppStrings.validationInvalidNumber;
    }
    return null;
  }

  /// Tüm gereksinim indekslerinin işaretlenip işaretlenmediğini kontrol eder.
  bool areAllRequirementsMet(Set<int> checkedIndices) {
    if (requirements.isEmpty) return true;
    for (var i = 0; i < requirements.length; i++) {
      if (!checkedIndices.contains(i)) return false;
    }
    return true;
  }

  /// Kilitli kategori ve etiketlerin [other] ile aynı olup olmadığını denetler.
  bool hasSameLockedFields(DailyJob other) {
    return profession == other.profession &&
        subProfession == other.subProfession &&
        areTagsEqual(tags, other.tags);
  }

  /// İki etiket listesinin içerik ve sıra eşitliğini kontrol eder.
  static bool areTagsEqual(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].trim() != b[i].trim()) return false;
    }
    return true;
  }

  factory DailyJob.fromMap(Map<String, dynamic> map, {String? id}) {
    final resolvedId = (id ?? map['id'] as String? ?? '').trim();
    final profession = (map['profession'] as String? ?? '').trim();
    final subProfession = (map['subProfession'] as String? ?? '').trim();
    final parsedTags = _parseStringList(map['tags']);

    return DailyJob(
      id: resolvedId,
      ownerUid: (map['ownerUid'] as String? ?? '').trim(),
      title: (map['title'] as String? ?? '').trim(),
      profession: profession,
      subProfession: subProfession,
      tags: parsedTags.isEmpty &&
              profession.isNotEmpty &&
              subProfession.isNotEmpty
          ? buildTags(profession, subProfession)
          : parsedTags,
      dailyBudget: _parseBudget(map['dailyBudget']),
      location: (map['location'] as String? ?? '').trim(),
      timeRange: (map['timeRange'] as String? ?? '').trim(),
      requirements: _parseStringList(map['requirements']),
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
      'profession': profession.trim(),
      'subProfession': subProfession.trim(),
      'tags': List<String>.from(tags),
      'dailyBudget': dailyBudget,
      'location': location.trim(),
      'timeRange': timeRange.trim(),
      'requirements': List<String>.from(requirements),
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

  /// Kilitli kategori ve etiketleri koruyarak yalnızca düzenlenebilir alanları günceller.
  DailyJob copyWithEditable({
    String? title,
    double? dailyBudget,
    String? location,
    String? timeRange,
    List<String>? requirements,
    bool? requiresSkills,
    String? requiredSkills,
    JobStatus? status,
    Object? updatedAt = _dailyJobUnset,
  }) {
    final nextRequiresSkills = requiresSkills ?? this.requiresSkills;
    return DailyJob(
      id: id,
      ownerUid: ownerUid,
      title: title ?? this.title,
      profession: profession,
      subProfession: subProfession,
      tags: tags,
      dailyBudget: dailyBudget ?? this.dailyBudget,
      location: location ?? this.location,
      timeRange: timeRange ?? this.timeRange,
      requirements: requirements ?? this.requirements,
      requiresSkills: nextRequiresSkills,
      requiredSkills: nextRequiresSkills
          ? (requiredSkills ?? this.requiredSkills)
          : '',
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: identical(updatedAt, _dailyJobUnset)
          ? this.updatedAt
          : updatedAt as DateTime?,
    );
  }

  DailyJob copyWith({
    String? id,
    String? ownerUid,
    String? title,
    String? profession,
    String? subProfession,
    List<String>? tags,
    double? dailyBudget,
    String? location,
    String? timeRange,
    List<String>? requirements,
    bool? requiresSkills,
    String? requiredSkills,
    JobStatus? status,
    Object? createdAt = _dailyJobUnset,
    Object? updatedAt = _dailyJobUnset,
  }) {
    final nextRequiresSkills = requiresSkills ?? this.requiresSkills;
    return DailyJob(
      id: id ?? this.id,
      ownerUid: ownerUid ?? this.ownerUid,
      title: title ?? this.title,
      profession: profession ?? this.profession,
      subProfession: subProfession ?? this.subProfession,
      tags: tags ?? this.tags,
      dailyBudget: dailyBudget ?? this.dailyBudget,
      location: location ?? this.location,
      timeRange: timeRange ?? this.timeRange,
      requirements: requirements ?? this.requirements,
      requiresSkills: nextRequiresSkills,
      requiredSkills: nextRequiresSkills
          ? (requiredSkills ?? this.requiredSkills)
          : '',
      status: status ?? this.status,
      createdAt: identical(createdAt, _dailyJobUnset)
          ? this.createdAt
          : createdAt as DateTime?,
      updatedAt: identical(updatedAt, _dailyJobUnset)
          ? this.updatedAt
          : updatedAt as DateTime?,
    );
  }

  static double _parseBudget(dynamic raw) {
    if (raw is num) return raw.toDouble();
    if (raw is String) {
      return double.tryParse(raw.trim().replaceAll(',', '.')) ?? 0;
    }
    return 0;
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
        profession,
        subProfession,
        tags,
        dailyBudget,
        location,
        timeRange,
        requirements,
        requiresSkills,
        requiredSkills,
        status,
        createdAt,
        updatedAt,
      ];
}

const Object _dailyJobUnset = Object();
