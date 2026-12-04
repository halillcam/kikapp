import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/strings.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/errors/failures.dart';
import '../../../core/utils/validators.dart';
import '../data/models/user_cv.dart';
import '../data/models/work_experience.dart';
import '../data/repositories/cv_repository.dart';
import 'cv_state.dart';

/// İş arayan CV girme ve güncelleme ekranlarının iş mantığını yönetir.
///
/// CV yükleme, en fazla 3 iş deneyimi ekleme/çıkarma, doğrulama, kaydetme
/// ve kayıt sonrası tik animasyonu tetikleme state'ini yönetir.
class CvCubit extends Cubit<CvState> {
  CvCubit({required CvRepository cvRepository})
      : _repository = cvRepository,
        super(const CvInitial());

  final CvRepository _repository;

  /// Kullanıcının kayıtlı CV'sini yükler; yoksa profil bilgileriyle taslak açar.
  Future<void> loadCv(
    String uid, {
    String? initialFullName,
    String? initialPhone,
    String? initialEmail,
  }) async {
    emit(const CvLoading());
    try {
      final existing = await _repository.getCv(uid);
      if (existing != null) {
        emit(CvLoaded(cv: existing, hasExistingCv: true));
        return;
      }

      final nameParts = UserCv.splitFullName(initialFullName ?? '');
      final draft = UserCv(
        uid: uid,
        ad: nameParts.ad,
        soyad: nameParts.soyad,
        telefon: (initialPhone ?? '').trim(),
        mail: (initialEmail ?? '').trim(),
        son3Is: const [],
      );
      emit(CvLoaded(cv: draft, hasExistingCv: false));
    } catch (error) {
      emit(CvError(ErrorMapper.map(error)));
    }
  }

  /// CV kişisel bilgi alanlarını günceller.
  void updatePersonalInfo({
    String? ad,
    String? soyad,
    String? telefon,
    String? mail,
  }) {
    final current = state;
    if (current is! CvLoaded) return;

    emit(
      current.copyWith(
        cv: current.cv.copyWith(
          ad: ad ?? current.cv.ad,
          soyad: soyad ?? current.cv.soyad,
          telefon: telefon ?? current.cv.telefon,
          mail: mail ?? current.cv.mail,
        ),
        showSuccessAnimation: false,
        failure: null,
      ),
    );
  }

  /// Son 3 iş listesine yeni deneyim ekler (max 3 sınırı uygulanır).
  void addExperience(WorkExperience experience) {
    final current = state;
    if (current is! CvLoaded) return;

    if (!current.canAddExperience) {
      emit(
        current.copyWith(
          showSuccessAnimation: false,
          failure: const ValidationFailure(
            'En fazla ${UserCv.maxWorkExperiences} iş deneyimi ekleyebilirsiniz.',
          ),
        ),
      );
      return;
    }

    final updatedList = List<WorkExperience>.unmodifiable([
      ...current.cv.son3Is,
      experience,
    ]);
    emit(
      current.copyWith(
        cv: current.cv.copyWith(son3Is: updatedList),
        showSuccessAnimation: false,
        failure: null,
      ),
    );
  }

  /// Belirtilen indeksteki iş deneyimini günceller.
  void updateExperience(int index, WorkExperience experience) {
    final current = state;
    if (current is! CvLoaded) return;
    if (index < 0 || index >= current.cv.son3Is.length) return;

    final updatedList = List<WorkExperience>.from(current.cv.son3Is);
    updatedList[index] = experience;

    emit(
      current.copyWith(
        cv: current.cv.copyWith(son3Is: List.unmodifiable(updatedList)),
        showSuccessAnimation: false,
        failure: null,
      ),
    );
  }

  /// Belirtilen indeksteki iş deneyimini kaldırır.
  void removeExperience(int index) {
    final current = state;
    if (current is! CvLoaded) return;
    if (index < 0 || index >= current.cv.son3Is.length) return;

    final updatedList = List<WorkExperience>.from(current.cv.son3Is)
      ..removeAt(index);

    emit(
      current.copyWith(
        cv: current.cv.copyWith(son3Is: List.unmodifiable(updatedList)),
        showSuccessAnimation: false,
        failure: null,
      ),
    );
  }

  /// CV verilerini doğrular, Firestore'a kaydeder ve başarıda tik animasyonu
  /// durumunu (`showSuccessAnimation: true`) tetikler.
  Future<bool> saveCv({UserCv? overrideCv}) async {
    final current = state;
    if (current is! CvLoaded) return false;

    final targetCv = overrideCv ?? current.cv;

    final validationError = _validateCv(targetCv);
    if (validationError != null) {
      emit(
        current.copyWith(
          cv: targetCv,
          showSuccessAnimation: false,
          failure: ValidationFailure(validationError),
        ),
      );
      return false;
    }

    emit(
      current.copyWith(
        cv: targetCv,
        isSaving: true,
        showSuccessAnimation: false,
        failure: null,
      ),
    );

    try {
      final saved = await _repository.saveCv(targetCv);
      emit(
        current.copyWith(
          cv: saved,
          hasExistingCv: true,
          isSaving: false,
          showSuccessAnimation: true,
          failure: null,
        ),
      );
      return true;
    } catch (error) {
      emit(
        current.copyWith(
          isSaving: false,
          showSuccessAnimation: false,
          failure: ErrorMapper.map(error),
        ),
      );
      return false;
    }
  }

  /// Tik animasyonu tamamlandıktan sonra başarı bayrağını sıfırlar.
  void acknowledgeSuccessAnimation() {
    final current = state;
    if (current is! CvLoaded || !current.showSuccessAnimation) return;
    emit(current.copyWith(showSuccessAnimation: false));
  }

  /// Oturum değiştiğinde CV state'ini sıfırlar.
  void reset() => emit(const CvInitial());

  String? _validateCv(UserCv cv) {
    final adError = AppValidators.validateRequired(
      cv.ad,
      fieldName: AppStrings.firstNameLabel,
    );
    if (adError != null) return adError;

    final soyadError = AppValidators.validateRequired(
      cv.soyad,
      fieldName: AppStrings.lastNameLabel,
    );
    if (soyadError != null) return soyadError;

    final phoneError = AppValidators.validateTurkishPhone(cv.telefon);
    if (phoneError != null) return phoneError;

    final mailError = AppValidators.validateEmail(cv.mail);
    if (mailError != null) return mailError;

    if (cv.son3Is.length > UserCv.maxWorkExperiences) {
      return 'En fazla ${UserCv.maxWorkExperiences} iş deneyimi ekleyebilirsiniz.';
    }

    for (final exp in cv.son3Is) {
      final profError = AppValidators.validateRequired(
        exp.profession,
        fieldName: 'Meslek',
      );
      if (profError != null) return profError;

      final companyError = AppValidators.validateRequired(
        exp.company,
        fieldName: AppStrings.cvCompanyLabel,
      );
      if (companyError != null) return companyError;

      if (exp.startDate != null &&
          !exp.isCurrent &&
          exp.endDate != null &&
          exp.endDate!.isBefore(exp.startDate!)) {
        return AppStrings.cvEndDateBeforeStartError;
      }
    }

    return null;
  }
}
