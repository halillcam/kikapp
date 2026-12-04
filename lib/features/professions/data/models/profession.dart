import 'package:equatable/equatable.dart';

import 'sub_profession.dart';

/// Ana meslek kategorisi veri modeli.
///
/// Sabit slug `id`, görünen Türkçe `name`, program/paket bilgisi gerektirip
/// gerektirmediğini belirten `requiresSkills` ve alt kategori listesi (`subs`) taşır.
class Profession extends Equatable {
  const Profession({
    required this.id,
    required this.name,
    this.requiresSkills = false,
    this.subs = const [],
  });

  final String id;
  final String name;
  final bool requiresSkills;
  final List<SubProfession> subs;

  factory Profession.fromMap(Map<String, dynamic> map) {
    final rawSubs = map['subs'];
    final parsedSubs = <SubProfession>[];
    if (rawSubs is List) {
      for (final item in rawSubs) {
        if (item is Map<String, dynamic>) {
          final sub = SubProfession.fromMap(item);
          if (sub.id.isNotEmpty) parsedSubs.add(sub);
        } else if (item is Map) {
          final sub = SubProfession.fromMap(Map<String, dynamic>.from(item));
          if (sub.id.isNotEmpty) parsedSubs.add(sub);
        }
      }
    }

    return Profession(
      id: (map['id'] as String? ?? '').trim(),
      name: (map['name'] as String? ?? '').trim(),
      requiresSkills: map['requiresSkills'] == true,
      subs: parsedSubs,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'requiresSkills': requiresSkills,
      'subs': subs.map((s) => s.toMap()).toList(growable: false),
    };
  }

  @override
  List<Object?> get props => [id, name, requiresSkills, subs];
}
