import 'package:equatable/equatable.dart';

import '../../../core/errors/failures.dart';
import '../data/models/user_cv.dart';

/// CV oluşturma ve güncelleme akışının state tanımları.
sealed class CvState extends Equatable {
  const CvState();

  @override
  List<Object?> get props => [];
}

/// CV verisi henüz yüklenmemişken başlangıç durumu.
final class CvInitial extends CvState {
  const CvInitial();
}

/// CV dokümanı Firestore'dan okunurken yayılır.
final class CvLoading extends CvState {
  const CvLoading();
}

/// CV formunun düzenlenebilir çalışma durumu.
///
/// Kayıt/güncelleme başarılı olduğunda [showSuccessAnimation] `true` olarak
/// yayılır; UI tik animasyonunu tetikler.
final class CvLoaded extends CvState {
  const CvLoaded({
    required this.cv,
    this.hasExistingCv = false,
    this.isSaving = false,
    this.showSuccessAnimation = false,
    this.failure,
  });

  final UserCv cv;
  final bool hasExistingCv;
  final bool isSaving;
  final bool showSuccessAnimation;
  final Failure? failure;

  bool get canAddExperience => cv.son3Is.length < UserCv.maxWorkExperiences;

  int get experienceCount => cv.son3Is.length;

  CvLoaded copyWith({
    UserCv? cv,
    bool? hasExistingCv,
    bool? isSaving,
    bool? showSuccessAnimation,
    Object? failure = _cvStateUnset,
  }) {
    return CvLoaded(
      cv: cv ?? this.cv,
      hasExistingCv: hasExistingCv ?? this.hasExistingCv,
      isSaving: isSaving ?? this.isSaving,
      showSuccessAnimation: showSuccessAnimation ?? this.showSuccessAnimation,
      failure: identical(failure, _cvStateUnset)
          ? this.failure
          : failure as Failure?,
    );
  }

  @override
  List<Object?> get props => [
        cv,
        hasExistingCv,
        isSaving,
        showSuccessAnimation,
        failure,
      ];
}

/// CV yükleme sırasında hata oluştuğunda yayılır.
final class CvError extends CvState {
  const CvError(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}

const Object _cvStateUnset = Object();
