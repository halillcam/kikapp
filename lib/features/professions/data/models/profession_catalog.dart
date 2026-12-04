import 'package:equatable/equatable.dart';

import '../../../../core/config/fallback_professions.dart';
import 'profession.dart';
import 'sub_profession.dart';

/// `config/professions` dokümanını temsil eden önbellekli meslek kataloğu modeli.
///
/// Sürüm (`version`) takibi yaparak uygulama açılışında tek okuma ile yüklenir;
/// çevrimdışı veya hata durumunda [FallbackProfessions] yedeğinden üretilir.
class ProfessionCatalog extends Equatable {
  const ProfessionCatalog({
    required this.version,
    required this.items,
  });

  final int version;
  final List<Profession> items;

  factory ProfessionCatalog.fromMap(Map<String, dynamic> map) {
    final rawVersion = map['version'];
    final version = rawVersion is int
        ? rawVersion
        : int.tryParse(rawVersion?.toString() ?? '') ?? 1;

    final rawItems = map['items'];
    final parsedItems = <Profession>[];
    if (rawItems is List) {
      for (final item in rawItems) {
        if (item is Map<String, dynamic>) {
          final profession = Profession.fromMap(item);
          if (profession.id.isNotEmpty) parsedItems.add(profession);
        } else if (item is Map) {
          final profession = Profession.fromMap(
            Map<String, dynamic>.from(item),
          );
          if (profession.id.isNotEmpty) parsedItems.add(profession);
        }
      }
    }

    return ProfessionCatalog(version: version, items: parsedItems);
  }

  /// Gömülü [FallbackProfessions] listesini [ProfessionCatalog] olarak döndürür.
  factory ProfessionCatalog.fromFallback() {
    return ProfessionCatalog(
      version: FallbackProfessions.version,
      items: FallbackProfessions.items
          .map(
            (p) => Profession(
              id: p.id,
              name: p.name,
              requiresSkills: p.requiresSkills,
              subs: p.subs
                  .map((s) => SubProfession(id: s.id, name: s.name))
                  .toList(growable: false),
            ),
          )
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'version': version,
      'items': items.map((p) => p.toMap()).toList(growable: false),
    };
  }

  Profession? findProfession(String id) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  SubProfession? findSubProfession(String subId) {
    for (final item in items) {
      for (final sub in item.subs) {
        if (sub.id == subId) return sub;
      }
    }
    return null;
  }

  @override
  List<Object?> get props => [version, items];
}
