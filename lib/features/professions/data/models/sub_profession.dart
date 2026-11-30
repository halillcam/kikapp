import 'package:equatable/equatable.dart';

/// Meslek alt kategorisi veri modeli (`{meslekId}.{altId}`).
///
/// `config/professions` dokümanındaki her mesleğin `subs` listesinde yer alır;
/// meslek seçimi (`professions`), ilan oluşturma ve CV deneyim ekranlarında kullanılır.
class SubProfession extends Equatable {
  const SubProfession({
    required this.id,
    required this.name,
  });

  final String id;
  final String name;

  factory SubProfession.fromMap(Map<String, dynamic> map) {
    return SubProfession(
      id: (map['id'] as String? ?? '').trim(),
      name: (map['name'] as String? ?? '').trim(),
    );
  }

  Map<String, dynamic> toMap() => {'id': id, 'name': name};

  @override
  List<Object?> get props => [id, name];
}
