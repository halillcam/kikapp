import 'package:equatable/equatable.dart';

import '../../../core/errors/failures.dart';
import '../data/models/interest_keys_builder.dart';
import '../data/models/profession.dart';
import '../data/models/profession_catalog.dart';
import '../data/models/sub_profession.dart';

/// Meslek ve alt kategori seçimi akışının state tanımları.
sealed class ProfessionsState extends Equatable {
  const ProfessionsState();

  @override
  List<Object?> get props => [];
}

/// Katalog henüz yüklenmemişken başlangıç state'i.
final class ProfessionsInitial extends ProfessionsState {
  const ProfessionsInitial();
}

/// Meslek kataloğu yüklenirken yayılır.
final class ProfessionsLoading extends ProfessionsState {
  const ProfessionsLoading();
}

/// Meslek kataloğu ve kullanıcının aktif seçimlerini tutan çalışma state'i.
final class ProfessionsLoaded extends ProfessionsState {
  const ProfessionsLoaded({
    required this.catalog,
    this.selectedProfessions = const [],
    this.selectedSubProfessions = const [],
    this.interestKeys = const [],
    this.isSaving = false,
    this.isSaved = false,
    this.failure,
  });

  final ProfessionCatalog catalog;
  final List<String> selectedProfessions;
  final List<String> selectedSubProfessions;
  final List<String> interestKeys;
  final bool isSaving;
  final bool isSaved;
  final Failure? failure;

  bool get isMaxProfessionsReached =>
      selectedProfessions.length >= InterestKeysBuilder.maxProfessions;

  int get selectedCount => selectedProfessions.length;

  bool get canSave => selectedProfessions.isNotEmpty && !isSaving;

  bool isProfessionSelected(String professionId) =>
      selectedProfessions.contains(professionId);

  bool isSubProfessionSelected(String subProfessionId) =>
      selectedSubProfessions.contains(subProfessionId);

  List<SubProfession> subProfessionsFor(String professionId) {
    final Profession? profession = catalog.findProfession(professionId);
    return profession?.subs ?? const [];
  }

  ProfessionsLoaded copyWith({
    ProfessionCatalog? catalog,
    List<String>? selectedProfessions,
    List<String>? selectedSubProfessions,
    List<String>? interestKeys,
    bool? isSaving,
    bool? isSaved,
    Object? failure = _professionsUnset,
  }) {
    return ProfessionsLoaded(
      catalog: catalog ?? this.catalog,
      selectedProfessions: selectedProfessions ?? this.selectedProfessions,
      selectedSubProfessions:
          selectedSubProfessions ?? this.selectedSubProfessions,
      interestKeys: interestKeys ?? this.interestKeys,
      isSaving: isSaving ?? this.isSaving,
      isSaved: isSaved ?? this.isSaved,
      failure: identical(failure, _professionsUnset)
          ? this.failure
          : failure as Failure?,
    );
  }

  @override
  List<Object?> get props => [
        catalog,
        selectedProfessions,
        selectedSubProfessions,
        interestKeys,
        isSaving,
        isSaved,
        failure,
      ];
}

/// Katalog yüklenirken beklenmeyen bir hata oluşursa yayılır.
final class ProfessionsError extends ProfessionsState {
  const ProfessionsError(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}

const Object _professionsUnset = Object();
