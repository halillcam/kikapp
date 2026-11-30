import 'package:flutter_test/flutter_test.dart';
import 'package:kikapp/core/errors/failures.dart';
import 'package:kikapp/core/utils/validators.dart';
import 'package:kikapp/features/cv/cubit/cv_cubit.dart';
import 'package:kikapp/features/cv/cubit/cv_state.dart';
import 'package:kikapp/features/cv/data/models/user_cv.dart';
import 'package:kikapp/features/cv/data/models/work_experience.dart';
import 'package:kikapp/features/cv/data/repositories/cv_repository.dart';

class _FakeCvRepository implements CvRepository {
  UserCv? storedCv;
  String? syncedUserFullName;
  String? syncedUserPhone;
  Object? errorToThrow;

  @override
  Future<UserCv?> getCv(String uid) async {
    if (errorToThrow != null) throw errorToThrow!;
    if (storedCv != null && storedCv!.uid == uid) return storedCv;
    return null;
  }

  @override
  Future<bool> hasCv(String uid) async => storedCv?.uid == uid;

  @override
  Future<UserCv> saveCv(UserCv cv) async {
    if (errorToThrow != null) throw errorToThrow!;
    final normalized = cv.copyWith(
      telefon: AppValidators.normalizeTurkishPhone(cv.telefon),
      updatedAt: DateTime.utc(2026, 11, 30, 14, 0),
    );
    storedCv = normalized;
    syncedUserFullName = normalized.fullName;
    syncedUserPhone = normalized.telefon;
    return normalized;
  }
}

void main() {
  group('UserCv & WorkExperience', () {
    test('splits fullName and builds cvSnapshot map for Phase 3', () {
      expect(
        UserCv.splitFullName('Ahmet Mehmet Yılmaz'),
        (ad: 'Ahmet Mehmet', soyad: 'Yılmaz'),
      );
      expect(UserCv.splitFullName('Ali'), (ad: 'Ali', soyad: ''));

      const exp = WorkExperience(
        profession: 'yazilim_gelistirici',
        subProfession: 'yazilim_gelistirici.mobil',
        company: 'KİK Teknoloji',
        duration: '2 yıl',
        skills: 'Flutter, Firebase',
      );
      final cv = UserCv(
        uid: 'u1',
        ad: 'Ahmet',
        soyad: 'Yılmaz',
        telefon: '05321234567',
        mail: 'ahmet@example.com',
        son3Is: const [exp],
        updatedAt: DateTime.utc(2026, 11, 30),
      );

      final roundTripped = UserCv.fromMap(cv.toMap(), uid: 'u1');
      expect(roundTripped, equals(cv));

      final snapshot = cv.toSnapshotMap();
      expect(snapshot['fullName'], 'Ahmet Yılmaz');
      expect(snapshot['telefon'], '05321234567');
      expect(snapshot['son3Is'], hasLength(1));
      expect(snapshot['son3Is'][0]['company'], 'KİK Teknoloji');
    });
  });

  group('CvCubit', () {
    late _FakeCvRepository repo;
    late CvCubit cubit;

    setUp(() {
      repo = _FakeCvRepository();
      cubit = CvCubit(cvRepository: repo);
    });

    tearDown(() => cubit.close());

    test('pre-fills draft from profile, enforces max 3 experiences and saves with animation flag',
        () async {
      await cubit.loadCv(
        'u1',
        initialFullName: 'Ayşe Demir',
        initialPhone: '0532 111 22 33',
        initialEmail: 'ayse@example.com',
      );

      var loaded = cubit.state as CvLoaded;
      expect(loaded.hasExistingCv, isFalse);
      expect(loaded.cv.ad, 'Ayşe');
      expect(loaded.cv.soyad, 'Demir');

      for (var i = 1; i <= 3; i++) {
        cubit.addExperience(
          WorkExperience(
            profession: 'yazilim_gelistirici',
            company: 'Şirket $i',
            duration: '$i yıl',
            skills: 'Dart',
          ),
        );
      }

      loaded = cubit.state as CvLoaded;
      expect(loaded.experienceCount, 3);
      expect(loaded.canAddExperience, isFalse);

      // 4. deneyim eklenemez.
      cubit.addExperience(
        const WorkExperience(
          profession: 'boyaci',
          company: 'Şirket 4',
        ),
      );
      loaded = cubit.state as CvLoaded;
      expect(loaded.experienceCount, 3);
      expect(loaded.failure, isA<ValidationFailure>());

      // Bir deneyim çıkarıp kaydetme.
      cubit.removeExperience(1);
      expect((cubit.state as CvLoaded).experienceCount, 2);

      final ok = await cubit.saveCv();
      expect(ok, isTrue);

      loaded = cubit.state as CvLoaded;
      expect(loaded.hasExistingCv, isTrue);
      expect(loaded.showSuccessAnimation, isTrue);
      expect(loaded.cv.telefon, '05321112233');
      expect(repo.syncedUserFullName, 'Ayşe Demir');
      expect(repo.syncedUserPhone, '05321112233');

      cubit.acknowledgeSuccessAnimation();
      expect((cubit.state as CvLoaded).showSuccessAnimation, isFalse);
    });

    test('validates required CV fields before saving', () async {
      await cubit.loadCv('u1');
      final ok = await cubit.saveCv();

      expect(ok, isFalse);
      final loaded = cubit.state as CvLoaded;
      expect(loaded.failure, isA<ValidationFailure>());
      expect(repo.storedCv, isNull);
    });
  });
}
