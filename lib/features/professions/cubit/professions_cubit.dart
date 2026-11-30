import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/strings.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/errors/failures.dart';
import '../data/models/interest_keys_builder.dart';
import '../data/repositories/professions_repository.dart';
import 'professions_state.dart';

/// İş arayan meslek ve alt kategori seçim ekranının iş mantığını yönetir.
///
/// En fazla 2 ana meslek seçimi, meslek kaldırıldığında bağlı alt kategorilerin
/// temizlenmesi, `interestKeys` türetilmesi (max 30 sınır kontrolü) ve
/// `users/{uid}` kaydını UI'dan bağımsız olarak yürütür.
class ProfessionsCubit extends Cubit<ProfessionsState> {
  ProfessionsCubit({required ProfessionsRepository professionsRepository})
      : _repository = professionsRepository,
        super(const ProfessionsInitial());

  final ProfessionsRepository _repository;

  /// Kataloğu yükler ve kullanıcının mevcut seçimlerini (varsa) state'e alır.
  Future<void> loadCatalog({
    List<String> initialProfessions = const [],
    List<String> initialSubProfessions = const [],
    bool forceRefresh = false,
  }) async {
    emit(const ProfessionsLoading());
    try {
      final catalog = await _repository.getCatalog(forceRefresh: forceRefresh);

      final validProfessions = <String>[];
      for (final profId in initialProfessions) {
        final trimmed = profId.trim();
        if (trimmed.isEmpty || validProfessions.contains(trimmed)) continue;
        if (catalog.findProfession(trimmed) != null &&
            validProfessions.length < InterestKeysBuilder.maxProfessions) {
          validProfessions.add(trimmed);
        }
      }

      final validSubs = InterestKeysBuilder.sanitizeSubProfessions(
        selectedProfessions: validProfessions,
        selectedSubProfessions: initialSubProfessions,
        catalog: catalog,
      );

      final keys = InterestKeysBuilder.build(
        selectedProfessions: validProfessions,
        selectedSubProfessions: validSubs,
        catalog: catalog,
        enforceLimits: false,
      );

      emit(
        ProfessionsLoaded(
          catalog: catalog,
          selectedProfessions: List.unmodifiable(validProfessions),
          selectedSubProfessions: validSubs,
          interestKeys: keys,
        ),
      );
    } catch (error) {
      emit(ProfessionsError(ErrorMapper.map(error)));
    }
  }

  /// Meslek seçimini açar/kapatır.
  ///
  /// - Seçili meslek kaldırılırsa ona bağlı tüm alt kategoriler silinir.
  /// - 2 meslek doluyken 3. meslek seçilmeye çalışılırsa uyarı üretir.
  void toggleProfession(String professionId) {
    final current = state;
    if (current is! ProfessionsLoaded) return;

    if (current.catalog.findProfession(professionId) == null) {
      emit(
        current.copyWith(
          isSaved: false,
          failure: const ValidationFailure(AppStrings.errorNotFound),
        ),
      );
      return;
    }

    if (current.isProfessionSelected(professionId)) {
      final updatedProfessions = current.selectedProfessions
          .where((id) => id != professionId)
          .toList(growable: false);
      final updatedSubs = InterestKeysBuilder.removeSubProfessionsFor(
        professionId: professionId,
        selectedSubProfessions: current.selectedSubProfessions,
        catalog: current.catalog,
      );
      final updatedKeys = InterestKeysBuilder.build(
        selectedProfessions: updatedProfessions,
        selectedSubProfessions: updatedSubs,
        catalog: current.catalog,
      );

      emit(
        current.copyWith(
          selectedProfessions: List.unmodifiable(updatedProfessions),
          selectedSubProfessions: List.unmodifiable(updatedSubs),
          interestKeys: updatedKeys,
          isSaved: false,
          failure: null,
        ),
      );
      return;
    }

    if (current.isMaxProfessionsReached) {
      emit(
        current.copyWith(
          isSaved: false,
          failure: const ValidationFailure(AppStrings.maxProfessionsReached),
        ),
      );
      return;
    }

    final updatedProfessions = List<String>.unmodifiable([
      ...current.selectedProfessions,
      professionId,
    ]);
    final updatedKeys = InterestKeysBuilder.build(
      selectedProfessions: updatedProfessions,
      selectedSubProfessions: current.selectedSubProfessions,
      catalog: current.catalog,
    );

    emit(
      current.copyWith(
        selectedProfessions: updatedProfessions,
        interestKeys: updatedKeys,
        isSaved: false,
        failure: null,
      ),
    );
  }

  /// Belirli bir mesleğe ait alt kategori seçimini açar/kapatır.
  void toggleSubProfession(String professionId, String subProfessionId) {
    final current = state;
    if (current is! ProfessionsLoaded) return;

    if (!InterestKeysBuilder.belongsToProfession(
      subProfessionId,
      professionId,
      catalog: current.catalog,
    )) {
      emit(
        current.copyWith(
          isSaved: false,
          failure: const ValidationFailure(AppStrings.errorNotFound),
        ),
      );
      return;
    }

    var updatedProfessions = List<String>.from(current.selectedProfessions);
    if (!updatedProfessions.contains(professionId)) {
      if (updatedProfessions.length >= InterestKeysBuilder.maxProfessions) {
        emit(
          current.copyWith(
            isSaved: false,
            failure: const ValidationFailure(AppStrings.maxProfessionsReached),
          ),
        );
        return;
      }
      updatedProfessions.add(professionId);
    }

    final updatedSubs = List<String>.from(current.selectedSubProfessions);
    if (updatedSubs.contains(subProfessionId)) {
      updatedSubs.remove(subProfessionId);
    } else {
      updatedSubs.add(subProfessionId);
    }

    try {
      final updatedKeys = InterestKeysBuilder.build(
        selectedProfessions: updatedProfessions,
        selectedSubProfessions: updatedSubs,
        catalog: current.catalog,
      );

      emit(
        current.copyWith(
          selectedProfessions: List.unmodifiable(updatedProfessions),
          selectedSubProfessions: List.unmodifiable(updatedSubs),
          interestKeys: updatedKeys,
          isSaved: false,
          failure: null,
        ),
      );
    } catch (error) {
      emit(
        current.copyWith(
          isSaved: false,
          failure: ErrorMapper.map(error),
        ),
      );
    }
  }

  /// Seçilen meslek, alt kategori ve `interestKeys` listesini Firestore'a yazar.
  Future<bool> saveProfessions(String uid) async {
    final current = state;
    if (current is! ProfessionsLoaded) return false;

    if (current.selectedProfessions.isEmpty) {
      emit(
        current.copyWith(
          isSaved: false,
          failure: const ValidationFailure('En az bir meslek seçmelisiniz.'),
        ),
      );
      return false;
    }

    emit(current.copyWith(isSaving: true, isSaved: false, failure: null));
    try {
      final keys = InterestKeysBuilder.build(
        selectedProfessions: current.selectedProfessions,
        selectedSubProfessions: current.selectedSubProfessions,
        catalog: current.catalog,
      );

      await _repository.saveUserProfessions(
        uid: uid,
        professions: current.selectedProfessions,
        subProfessions: current.selectedSubProfessions,
        interestKeys: keys,
      );

      emit(
        current.copyWith(
          interestKeys: keys,
          isSaving: false,
          isSaved: true,
          failure: null,
        ),
      );
      return true;
    } catch (error) {
      emit(
        current.copyWith(
          isSaving: false,
          isSaved: false,
          failure: ErrorMapper.map(error),
        ),
      );
      return false;
    }
  }
}
