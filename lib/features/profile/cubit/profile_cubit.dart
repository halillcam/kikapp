import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/config/subscription_plans.dart';
import '../../../core/constants/strings.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/errors/failures.dart';
import '../../../core/utils/validators.dart';
import '../../auth/data/models/app_user.dart';
import '../../auth/data/models/user_role.dart';
import '../data/repositories/profile_repository.dart';
import 'profile_state.dart';

/// İş arayan Profil (15, 17) ve iş veren Hesap/Abonelik (18-19, 26)
/// akışlarının iş mantığını yönetir.
///
/// Kullanıcı profili yükleme, iş arayan bilgi güncelleme (`users` + `cvs`
/// batch senkronu), iş veren firma bilgisi güncelleme, e-posta değişikliği
/// doğrulama isteği ve abonelik aktivasyonu işlemlerini yürütür.
class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit({required ProfileRepository profileRepository})
      : _repository = profileRepository,
        super(const ProfileInitial());

  final ProfileRepository _repository;

  /// Kullanıcının güncel profilini ve abonelik planlarını yükler.
  Future<void> loadProfile(String uid) async {
    emit(const ProfileLoading());
    try {
      final user = await _repository.getUserProfile(uid);
      final plans = await _repository.getAvailablePlans();
      emit(ProfileLoaded(user: user, plans: plans));
    } catch (error) {
      emit(ProfileError(ErrorMapper.map(error)));
    }
  }

  /// İş arayanın ad soyad ve telefon bilgisini günceller.
  Future<bool> updateJobSeekerInfo({
    required String uid,
    required String fullName,
    String? phone,
  }) async {
    final fullNameError = AppValidators.validateFullName(fullName);
    if (fullNameError != null) {
      _emitLoadedFailure(ValidationFailure(fullNameError));
      return false;
    }

    if (phone != null && phone.trim().isNotEmpty) {
      final phoneError = AppValidators.validateTurkishPhone(phone);
      if (phoneError != null) {
        _emitLoadedFailure(ValidationFailure(phoneError));
        return false;
      }
    }

    return _runUpdate(
      action: () => _repository.updateJobSeekerInfo(
        uid: uid,
        fullName: fullName,
        phone: phone,
      ),
      success: ProfileActionSuccess.infoUpdated,
    );
  }

  /// İş verenin yetkili ad soyad, firma ünvanı ve iletişim bilgisini günceller.
  Future<bool> updateEmployerInfo({
    required String uid,
    required String fullName,
    required String companyTitle,
    required String contactInfo,
  }) async {
    final validationError = _firstNonNull([
      AppValidators.validateFullName(fullName),
      AppValidators.validateRequired(
        companyTitle,
        fieldName: AppStrings.companyTitleLabel,
      ),
      AppValidators.validateRequired(
        contactInfo,
        fieldName: AppStrings.contactInfoLabel,
      ),
    ]);
    if (validationError != null) {
      _emitLoadedFailure(ValidationFailure(validationError));
      return false;
    }

    return _runUpdate(
      action: () => _repository.updateEmployerInfo(
        uid: uid,
        fullName: fullName,
        companyTitle: companyTitle,
        contactInfo: contactInfo,
      ),
      success: ProfileActionSuccess.infoUpdated,
    );
  }

  /// Yeni e-posta adresine doğrulama bağlantısı gönderir.
  ///
  /// Bağlantı onaylanana kadar state'deki e-posta adresi değiştirilmez.
  Future<bool> requestEmailChange(String newEmail) async {
    final emailError = AppValidators.validateEmail(newEmail);
    if (emailError != null) {
      _emitLoadedFailure(ValidationFailure(emailError));
      return false;
    }

    final current = state;
    if (current is ProfileLoaded) {
      if (newEmail.trim().toLowerCase() == current.user.email.toLowerCase()) {
        _emitLoadedFailure(
          const ValidationFailure(
            'Yeni e-posta adresi mevcut adresinizle aynı olamaz.',
          ),
        );
        return false;
      }
      emit(
        current.copyWith(
          isUpdating: true,
          actionSuccess: null,
          failure: null,
        ),
      );
    }

    try {
      await _repository.requestEmailChange(newEmail);
      if (state is ProfileLoaded) {
        final loaded = state as ProfileLoaded;
        emit(
          loaded.copyWith(
            isUpdating: false,
            actionSuccess: ProfileActionSuccess.emailVerificationSent,
            failure: null,
          ),
        );
      }
      return true;
    } catch (error) {
      _emitLoadedFailure(ErrorMapper.map(error));
      return false;
    }
  }

  /// İş veren için seçilen abonelik planını satın alır ve profili günceller.
  Future<bool> purchaseSubscription({
    required String uid,
    required SubscriptionPlan plan,
  }) async {
    final current = state;
    if (current is ProfileLoaded && current.user.role != UserRole.employer) {
      _emitLoadedFailure(
        const PermissionFailure(AppStrings.errorPermissionDenied),
      );
      return false;
    }

    return _runUpdate(
      action: () => _repository.activateEmployerSubscription(
        uid: uid,
        plan: plan,
      ),
      success: ProfileActionSuccess.subscriptionActivated,
    );
  }

  /// Tek seferlik başarı/hata bayraklarını temizler.
  void clearTransientStatus() {
    final current = state;
    if (current is! ProfileLoaded) return;
    emit(current.copyWith(actionSuccess: null, failure: null));
  }

  /// Oturum değiştiğinde profil state'ini sıfırlar.
  void reset() => emit(const ProfileInitial());

  Future<bool> _runUpdate({
    required Future<AppUser> Function() action,
    required ProfileActionSuccess success,
  }) async {
    final current = state;
    if (current is ProfileLoaded) {
      emit(
        current.copyWith(
          isUpdating: true,
          actionSuccess: null,
          failure: null,
        ),
      );
    }

    try {
      final updatedUser = await action();
      final latest = state;
      final plans = latest is ProfileLoaded ? latest.plans : SubscriptionPlans.all;
      emit(
        ProfileLoaded(
          user: updatedUser,
          plans: plans,
          isUpdating: false,
          actionSuccess: success,
        ),
      );
      return true;
    } catch (error) {
      _emitLoadedFailure(ErrorMapper.map(error));
      return false;
    }
  }

  void _emitLoadedFailure(Failure failure) {
    final current = state;
    if (current is ProfileLoaded) {
      emit(
        current.copyWith(
          isUpdating: false,
          actionSuccess: null,
          failure: failure,
        ),
      );
    } else {
      emit(ProfileError(failure));
    }
  }

  String? _firstNonNull(List<String?> errors) {
    for (final error in errors) {
      if (error != null) return error;
    }
    return null;
  }
}
