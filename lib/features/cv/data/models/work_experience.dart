import 'package:equatable/equatable.dart';

/// CV içerisindeki tek bir iş deneyimi kaydını temsil eder (`cvs/{uid}.son3Is[]`).
///
/// İş arayanın son 3 iş deneyimi girişi ve güncellemesinde (`CvCubit`),
/// ayrıca Faz 3 normal iş başvurularındaki `cvSnapshot` içinde kullanılır.
class WorkExperience extends Equatable {
  const WorkExperience({
    required this.profession,
    this.subProfession,
    required this.company,
    this.duration = '',
    this.skills = '',
  });

  final String profession;
  final String? subProfession;
  final String company;
  final String duration;
  final String skills;

  factory WorkExperience.fromMap(Map<String, dynamic> map) {
    final rawSub = map['subProfession'] as String?;
    final trimmedSub = rawSub?.trim();
    return WorkExperience(
      profession: (map['profession'] as String? ?? '').trim(),
      subProfession: (trimmedSub == null || trimmedSub.isEmpty) ? null : trimmedSub,
      company: (map['company'] as String? ?? '').trim(),
      duration: (map['duration'] as String? ?? '').trim(),
      skills: (map['skills'] as String? ?? '').trim(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'profession': profession.trim(),
      'subProfession': subProfession?.trim().isEmpty ?? true
          ? null
          : subProfession!.trim(),
      'company': company.trim(),
      'duration': duration.trim(),
      'skills': skills.trim(),
    };
  }

  WorkExperience copyWith({
    String? profession,
    Object? subProfession = _workExpUnset,
    String? company,
    String? duration,
    String? skills,
  }) {
    return WorkExperience(
      profession: profession ?? this.profession,
      subProfession: identical(subProfession, _workExpUnset)
          ? this.subProfession
          : subProfession as String?,
      company: company ?? this.company,
      duration: duration ?? this.duration,
      skills: skills ?? this.skills,
    );
  }

  @override
  List<Object?> get props => [
        profession,
        subProfession,
        company,
        duration,
        skills,
      ];
}

const Object _workExpUnset = Object();
