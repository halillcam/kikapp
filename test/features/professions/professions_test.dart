import 'package:flutter_test/flutter_test.dart';
import 'package:kikapp/core/config/fallback_professions.dart';
import 'package:kikapp/core/constants/strings.dart';
import 'package:kikapp/core/errors/failures.dart';
import 'package:kikapp/features/professions/cubit/professions_cubit.dart';
import 'package:kikapp/features/professions/cubit/professions_state.dart';
import 'package:kikapp/features/professions/data/models/interest_keys_builder.dart';
import 'package:kikapp/features/professions/data/models/profession.dart';
import 'package:kikapp/features/professions/data/models/profession_catalog.dart';
import 'package:kikapp/features/professions/data/models/sub_profession.dart';
import 'package:kikapp/features/professions/data/repositories/professions_repository.dart';

class _FakeProfessionsRepository implements ProfessionsRepository {
  _FakeProfessionsRepository({ProfessionCatalog? catalog})
      : catalogToReturn = catalog ?? ProfessionCatalog.fromFallback();

  ProfessionCatalog catalogToReturn;
  int getCatalogCalls = 0;
  String? savedUid;
  List<String>? savedProfessions;
  List<String>? savedSubProfessions;
  List<String>? savedInterestKeys;
  Object? saveError;

  @override
  Future<ProfessionCatalog> getCatalog({bool forceRefresh = false}) async {
    getCatalogCalls += 1;
    return catalogToReturn;
  }

  @override
  Future<void> saveUserProfessions({
    required String uid,
    required List<String> professions,
    required List<String> subProfessions,
    required List<String> interestKeys,
  }) async {
    if (saveError != null) throw saveError!;
    savedUid = uid;
    savedProfessions = professions;
    savedSubProfessions = subProfessions;
    savedInterestKeys = interestKeys;
  }
}

void main() {
  group('ProfessionCatalog', () {
    test('builds from FallbackProfessions and round-trips via map', () {
      final fallback = ProfessionCatalog.fromFallback();
      expect(fallback.version, FallbackProfessions.version);
      expect(fallback.items.length, FallbackProfessions.items.length);

      final roundTripped = ProfessionCatalog.fromMap(fallback.toMap());
      expect(roundTripped, equals(fallback));
    });
  });

  group('InterestKeysBuilder', () {
    final catalog = ProfessionCatalog.fromFallback();

    test('derives sub-categories when selected and profession id otherwise', () {
      final keys = InterestKeysBuilder.build(
        selectedProfessions: const ['yazilim_gelistirici', 'boyaci'],
        selectedSubProfessions: const [
          'yazilim_gelistirici.mobil',
          'yazilim_gelistirici.web',
        ],
        catalog: catalog,
      );

      expect(
        keys,
        equals([
          'yazilim_gelistirici.mobil',
          'yazilim_gelistirici.web',
          'boyaci',
        ]),
      );
    });

    test('clears sub-categories belonging to removed profession', () {
      final remainingSubs = InterestKeysBuilder.removeSubProfessionsFor(
        professionId: 'yazilim_gelistirici',
        selectedSubProfessions: const [
          'yazilim_gelistirici.mobil',
          'yazilim_gelistirici.web',
          'boyaci.ic_cephe',
        ],
        catalog: catalog,
      );

      expect(remainingSubs, equals(['boyaci.ic_cephe']));
    });

    test('enforces max 2 professions and max 30 interestKeys bounds', () {
      expect(
        () => InterestKeysBuilder.build(
          selectedProfessions: const [
            'yazilim_gelistirici',
            'boyaci',
            'elektrikci',
          ],
          selectedSubProfessions: const [],
        ),
        throwsA(isA<ValidationFailure>()),
      );

      final thirtyOneSubs = List.generate(
        31,
        (i) => 'yazilim_gelistirici.sub_$i',
      );
      expect(
        () => InterestKeysBuilder.build(
          selectedProfessions: const ['yazilim_gelistirici'],
          selectedSubProfessions: thirtyOneSubs,
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });
  });

  group('ProfessionsCubit', () {
    late _FakeProfessionsRepository repo;
    late ProfessionsCubit cubit;

    setUp(() {
      repo = _FakeProfessionsRepository();
      cubit = ProfessionsCubit(professionsRepository: repo);
    });

    tearDown(() => cubit.close());

    test('enforces max 2 professions while allowing unlimited sub-categories',
        () async {
      await cubit.loadCatalog();
      expect(cubit.state, isA<ProfessionsLoaded>());

      cubit.toggleProfession('yazilim_gelistirici');
      cubit.toggleSubProfession(
        'yazilim_gelistirici',
        'yazilim_gelistirici.mobil',
      );
      cubit.toggleSubProfession(
        'yazilim_gelistirici',
        'yazilim_gelistirici.web',
      );
      cubit.toggleSubProfession(
        'yazilim_gelistirici',
        'yazilim_gelistirici.backend',
      );
      cubit.toggleProfession('boyaci');

      var loaded = cubit.state as ProfessionsLoaded;
      expect(loaded.selectedProfessions, ['yazilim_gelistirici', 'boyaci']);
      expect(loaded.isMaxProfessionsReached, isTrue);
      expect(
        loaded.interestKeys,
        [
          'yazilim_gelistirici.mobil',
          'yazilim_gelistirici.web',
          'yazilim_gelistirici.backend',
          'boyaci',
        ],
      );

      // 3. meslek seçilmeye çalışıldığında engellenir ve hata döner.
      cubit.toggleProfession('elektrikci');
      loaded = cubit.state as ProfessionsLoaded;
      expect(loaded.selectedProfessions, ['yazilim_gelistirici', 'boyaci']);
      expect(loaded.failure, isA<ValidationFailure>());
      expect(loaded.failure?.message, AppStrings.maxProfessionsReached);
    });

    test('removes sub-categories automatically when profession is deselected',
        () async {
      await cubit.loadCatalog();

      cubit.toggleProfession('yazilim_gelistirici');
      cubit.toggleSubProfession(
        'yazilim_gelistirici',
        'yazilim_gelistirici.mobil',
      );
      cubit.toggleProfession('boyaci');
      cubit.toggleSubProfession('boyaci', 'boyaci.ic_cephe');

      // Yazılım Geliştirici kaldırılınca alt kategorileri de temizlenir.
      cubit.toggleProfession('yazilim_gelistirici');
      final loaded = cubit.state as ProfessionsLoaded;
      expect(loaded.selectedProfessions, ['boyaci']);
      expect(loaded.selectedSubProfessions, ['boyaci.ic_cephe']);
      expect(loaded.interestKeys, ['boyaci.ic_cephe']);
    });

    test('rejects 31st sub-profession when interestKeys exceeds 30', () async {
      final largeCatalog = ProfessionCatalog(
        version: 2,
        items: [
          Profession(
            id: 'dev',
            name: 'Geliştirici',
            subs: List.generate(
              32,
              (i) => SubProfession(id: 'dev.sub_$i', name: 'Alt $i'),
            ),
          ),
        ],
      );
      repo.catalogToReturn = largeCatalog;

      await cubit.loadCatalog();
      cubit.toggleProfession('dev');

      for (var i = 0; i < 30; i++) {
        cubit.toggleSubProfession('dev', 'dev.sub_$i');
      }
      var loaded = cubit.state as ProfessionsLoaded;
      expect(loaded.interestKeys.length, 30);
      expect(loaded.failure, isNull);

      cubit.toggleSubProfession('dev', 'dev.sub_30');
      loaded = cubit.state as ProfessionsLoaded;
      expect(loaded.interestKeys.length, 30);
      expect(loaded.failure, isA<ValidationFailure>());
    });

    test('saves professions, subProfessions and interestKeys to repository',
        () async {
      await cubit.loadCatalog();
      cubit.toggleProfession('yazilim_gelistirici');
      cubit.toggleSubProfession(
        'yazilim_gelistirici',
        'yazilim_gelistirici.mobil',
      );
      cubit.toggleProfession('su_tesisatcisi');

      final success = await cubit.saveProfessions('uid_123');
      expect(success, isTrue);

      final loaded = cubit.state as ProfessionsLoaded;
      expect(loaded.isSaved, isTrue);
      expect(repo.savedUid, 'uid_123');
      expect(
        repo.savedProfessions,
        ['yazilim_gelistirici', 'su_tesisatcisi'],
      );
      expect(repo.savedSubProfessions, ['yazilim_gelistirici.mobil']);
      expect(
        repo.savedInterestKeys,
        ['yazilim_gelistirici.mobil', 'su_tesisatcisi'],
      );
    });
  });
}
