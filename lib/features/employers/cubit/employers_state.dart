import 'package:equatable/equatable.dart';

import '../../../core/errors/failures.dart';
import '../../auth/data/models/app_user.dart';
import '../../cv/data/models/user_cv.dart';

/// İş verenin kayıtlı iş arayanlar ekranı (21 & 29) state tanımları.
sealed class EmployersState extends Equatable {
  const EmployersState();

  @override
  List<Object?> get props => [];
}

/// Henüz sorgu başlatılmamışken başlangıç durumu.
final class EmployersInitial extends EmployersState {
  const EmployersInitial();
}

/// İş verenin aktif aboneliği olmadığında kilitli görünümü tetikler (Ekran 29).
///
/// Bu durumda Firestore'a hiçbir okuma sorgusu gönderilmez.
final class EmployersSubscriptionLocked extends EmployersState {
  const EmployersSubscriptionLocked();
}

/// Kayıtlı iş arayanlar listesi yüklenirken yayılır.
final class EmployersLoading extends EmployersState {
  const EmployersLoading();
}

/// Açık rıza vermiş iş arayanların sayfalamalı listesi ve seçilen CV detayı.
final class EmployersLoaded extends EmployersState {
  const EmployersLoaded({
    this.jobSeekers = const [],
    this.lastDoc,
    this.hasMore = false,
    this.professionFilter,
    this.isLoadingMore = false,
    this.selectedSeeker,
    this.selectedCv,
    this.isLoadingCv = false,
    this.cvNotFound = false,
    this.failure,
  });

  final List<AppUser> jobSeekers;
  final Object? lastDoc;
  final bool hasMore;
  final String? professionFilter;
  final bool isLoadingMore;
  final AppUser? selectedSeeker;
  final UserCv? selectedCv;
  final bool isLoadingCv;
  final bool cvNotFound;
  final Failure? failure;

  EmployersLoaded copyWith({
    List<AppUser>? jobSeekers,
    Object? lastDoc = _employersUnset,
    bool? hasMore,
    Object? professionFilter = _employersUnset,
    bool? isLoadingMore,
    Object? selectedSeeker = _employersUnset,
    Object? selectedCv = _employersUnset,
    bool? isLoadingCv,
    bool? cvNotFound,
    Object? failure = _employersUnset,
  }) {
    return EmployersLoaded(
      jobSeekers: jobSeekers ?? this.jobSeekers,
      lastDoc: identical(lastDoc, _employersUnset) ? this.lastDoc : lastDoc,
      hasMore: hasMore ?? this.hasMore,
      professionFilter: identical(professionFilter, _employersUnset)
          ? this.professionFilter
          : professionFilter as String?,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      selectedSeeker: identical(selectedSeeker, _employersUnset)
          ? this.selectedSeeker
          : selectedSeeker as AppUser?,
      selectedCv: identical(selectedCv, _employersUnset)
          ? this.selectedCv
          : selectedCv as UserCv?,
      isLoadingCv: isLoadingCv ?? this.isLoadingCv,
      cvNotFound: cvNotFound ?? this.cvNotFound,
      failure: identical(failure, _employersUnset)
          ? this.failure
          : failure as Failure?,
    );
  }

  @override
  List<Object?> get props => [
        jobSeekers,
        lastDoc,
        hasMore,
        professionFilter,
        isLoadingMore,
        selectedSeeker,
        selectedCv,
        isLoadingCv,
        cvNotFound,
        failure,
      ];
}

/// Liste yüklenirken kritik hata oluşursa yayılır.
final class EmployersError extends EmployersState {
  const EmployersError(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}

const Object _employersUnset = Object();
