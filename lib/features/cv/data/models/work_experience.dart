import 'package:equatable/equatable.dart';

import '../../../../core/constants/strings.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../auth/data/models/listing_consent.dart';

/// CV içerisindeki tek bir iş deneyimi kaydını temsil eder (`cvs/{uid}.son3Is[]`).
///
/// Başlangıç (`startDate`) ve bitiş (`endDate`) tarihleri ile "Halen çalışıyorum"
/// (`isCurrent`) durumunu taşır; `duration` metni tarihlerden otomatik türetilir.
/// Eski kayıtlarda yalnızca `duration` metni varsa geriye dönük uyumlu çalışır.
class WorkExperience extends Equatable {
  const WorkExperience({
    required this.profession,
    this.subProfession,
    required this.company,
    this.duration = '',
    this.skills = '',
    this.startDate,
    this.endDate,
    this.isCurrent = false,
  });

  final String profession;
  final String? subProfession;
  final String company;
  final String duration;
  final String skills;
  final DateTime? startDate;
  final DateTime? endDate;
  final bool isCurrent;

  /// Görüntülenecek çalışma süresi metni; `duration` boşsa tarihlerden türetilir.
  String get displayDuration {
    if (duration.trim().isNotEmpty) return duration.trim();
    return buildDurationText(
      startDate: startDate,
      endDate: endDate,
      isCurrent: isCurrent,
    );
  }

  /// Eski format kayıt mı? (`startDate` yok ama kayıtlı `duration` metni var.)
  bool get isLegacyDurationOnly =>
      startDate == null && duration.trim().isNotEmpty;

  /// Seçilen başlangıç/bitiş tarihlerinden ve "Halen çalışıyorum" bilgisinden
  /// Türkçe çalışma süresi metni üretir.
  ///
  /// Örnekler:
  /// - `01.03.2022 - 15.06.2024 (2 yıl 3 ay)`
  /// - `01.03.2022 - Halen (1 yıl 4 ay)`
  static String buildDurationText({
    required DateTime? startDate,
    DateTime? endDate,
    bool isCurrent = false,
    String fallbackDuration = '',
    DateTime? now,
  }) {
    if (startDate == null) {
      return fallbackDuration.trim();
    }

    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final startLabel = AppDateFormatter.formatDate(start);

    final DateTime? effectiveEnd;
    final String endLabel;
    if (isCurrent) {
      final ref = (now ?? DateTime.now()).toLocal();
      effectiveEnd = DateTime(ref.year, ref.month, ref.day);
      endLabel = AppStrings.cvOngoingShort;
    } else if (endDate != null) {
      effectiveEnd = DateTime(endDate.year, endDate.month, endDate.day);
      endLabel = AppDateFormatter.formatDate(effectiveEnd);
    } else {
      return startLabel;
    }

    final rangeText = '$startLabel - $endLabel';
    final elapsedText = _formatElapsedSpan(start, effectiveEnd);
    if (elapsedText.isEmpty) return rangeText;
    return '$rangeText ($elapsedText)';
  }

  static String _formatElapsedSpan(DateTime start, DateTime end) {
    if (end.isBefore(start)) return '';

    var totalMonths = (end.year - start.year) * 12 + (end.month - start.month);
    if (end.day < start.day) {
      totalMonths -= 1;
    }
    if (totalMonths < 0) totalMonths = 0;

    final years = totalMonths ~/ 12;
    final months = totalMonths % 12;

    if (years > 0 && months > 0) {
      return '$years yıl $months ay';
    }
    if (years > 0) {
      return '$years yıl';
    }
    if (months > 0) {
      return '$months ay';
    }

    final days = end.difference(start).inDays;
    if (days > 0) {
      return '$days gün';
    }
    return '';
  }

  static String? _formatIsoDate(DateTime? date) {
    if (date == null) return null;
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime? _parseDateOnly(dynamic raw) {
    final parsed = parseModelDateTime(raw);
    if (parsed == null) return null;
    final local = parsed.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  factory WorkExperience.fromMap(Map<String, dynamic> map) {
    final rawSub = map['subProfession'] as String?;
    final trimmedSub = rawSub?.trim();
    final isCurrent = map['isCurrent'] == true;
    final startDate = _parseDateOnly(map['startDate']);
    final endDate = isCurrent ? null : _parseDateOnly(map['endDate']);
    final rawDuration = (map['duration'] as String? ?? '').trim();
    final resolvedDuration = rawDuration.isNotEmpty
        ? rawDuration
        : buildDurationText(
            startDate: startDate,
            endDate: endDate,
            isCurrent: isCurrent,
          );

    return WorkExperience(
      profession: (map['profession'] as String? ?? '').trim(),
      subProfession:
          (trimmedSub == null || trimmedSub.isEmpty) ? null : trimmedSub,
      company: (map['company'] as String? ?? '').trim(),
      duration: resolvedDuration,
      skills: (map['skills'] as String? ?? '').trim(),
      startDate: startDate,
      endDate: endDate,
      isCurrent: isCurrent,
    );
  }

  Map<String, dynamic> toMap() {
    final resolvedDuration = startDate != null && duration.trim().isEmpty
        ? buildDurationText(
            startDate: startDate,
            endDate: isCurrent ? null : endDate,
            isCurrent: isCurrent,
          )
        : duration.trim();

    return {
      'profession': profession.trim(),
      'subProfession': subProfession?.trim().isEmpty ?? true
          ? null
          : subProfession!.trim(),
      'company': company.trim(),
      'duration': resolvedDuration,
      'skills': skills.trim(),
      'startDate': _formatIsoDate(startDate),
      'endDate': isCurrent ? null : _formatIsoDate(endDate),
      'isCurrent': isCurrent,
    };
  }

  WorkExperience copyWith({
    String? profession,
    Object? subProfession = _workExpUnset,
    String? company,
    String? duration,
    String? skills,
    Object? startDate = _workExpUnset,
    Object? endDate = _workExpUnset,
    bool? isCurrent,
  }) {
    final nextCurrent = isCurrent ?? this.isCurrent;
    return WorkExperience(
      profession: profession ?? this.profession,
      subProfession: identical(subProfession, _workExpUnset)
          ? this.subProfession
          : subProfession as String?,
      company: company ?? this.company,
      duration: duration ?? this.duration,
      skills: skills ?? this.skills,
      startDate: identical(startDate, _workExpUnset)
          ? this.startDate
          : startDate as DateTime?,
      endDate: nextCurrent
          ? null
          : (identical(endDate, _workExpUnset)
              ? this.endDate
              : endDate as DateTime?),
      isCurrent: nextCurrent,
    );
  }

  @override
  List<Object?> get props => [
        profession,
        subProfession,
        company,
        duration,
        skills,
        startDate,
        endDate,
        isCurrent,
      ];
}

const Object _workExpUnset = Object();
