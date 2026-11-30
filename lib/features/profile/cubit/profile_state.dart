import 'package:equatable/equatable.dart';

import '../../../core/config/subscription_plans.dart';
import '../../../core/errors/failures.dart';
import '../../auth/data/models/app_user.dart';

/// Profil ve iş veren hesap işlemlerinde tamamlanan eylem türü.
enum ProfileActionSuccess {
  infoUpdated,
  emailVerificationSent,
  subscriptionActivated,
}

/// Profil ve iş veren hesap ekranlarının state tanımları.
sealed class ProfileState extends Equatable {
  const ProfileState();

  @override
  List<Object?> get props => [];
}

/// Profil henüz yüklenmemişken başlangıç state'i.
final class ProfileInitial extends ProfileState {
  const ProfileInitial();
}

/// Profil Firestore'dan okunurken yayılır.
final class ProfileLoading extends ProfileState {
  const ProfileLoading();
}

/// Profil verisinin yüklü ve güncellenebilir olduğu çalışma state'i.
final class ProfileLoaded extends ProfileState {
  const ProfileLoaded({
    required this.user,
    this.plans = SubscriptionPlans.all,
    this.isUpdating = false,
    this.actionSuccess,
    this.failure,
  });

  final AppUser user;
  final List<SubscriptionPlan> plans;
  final bool isUpdating;
  final ProfileActionSuccess? actionSuccess;
  final Failure? failure;

  ProfileLoaded copyWith({
    AppUser? user,
    List<SubscriptionPlan>? plans,
    bool? isUpdating,
    Object? actionSuccess = _profileUnset,
    Object? failure = _profileUnset,
  }) {
    return ProfileLoaded(
      user: user ?? this.user,
      plans: plans ?? this.plans,
      isUpdating: isUpdating ?? this.isUpdating,
      actionSuccess: identical(actionSuccess, _profileUnset)
          ? this.actionSuccess
          : actionSuccess as ProfileActionSuccess?,
      failure: identical(failure, _profileUnset)
          ? this.failure
          : failure as Failure?,
    );
  }

  @override
  List<Object?> get props => [
        user,
        plans,
        isUpdating,
        actionSuccess,
        failure,
      ];
}

/// Profil yükleme sırasında kritik hata oluşursa yayılır.
final class ProfileError extends ProfileState {
  const ProfileError(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}

const Object _profileUnset = Object();
