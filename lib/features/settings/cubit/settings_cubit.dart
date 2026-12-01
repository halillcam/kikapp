import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/strings.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/errors/failures.dart';
import '../data/repositories/settings_repository.dart';
import 'settings_state.dart';

/// Ayarlar ekranının (25) iş mantığını yönetir.
///
/// Bildirim tercihi aç/kapa, iş arayan açık rıza (`consentListing`)
/// gizlilik anahtarı ve çıkış yap akışlarını yürütür.
class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit({required SettingsRepository settingsRepository})
      : _repository = settingsRepository,
        super(const SettingsInitial());

  final SettingsRepository _repository;

  /// Kullanıcının ayar ve gizlilik bilgilerini yükler.
  Future<void> loadSettings(String uid) async {
    emit(const SettingsLoading());
    try {
      final settings = await _repository.loadSettings(uid);
      emit(SettingsLoaded(settings: settings));
    } catch (error) {
      emit(SettingsError(ErrorMapper.map(error)));
    }
  }

  /// Bildirim tercihini günceller.
  Future<bool> toggleNotifications(bool enabled) async {
    final current = state;
    if (current is! SettingsLoaded) return false;

    emit(current.copyWith(isUpdating: true, failure: null));
    try {
      final saved = await _repository.setNotificationsEnabled(
        uid: current.settings.uid,
        enabled: enabled,
      );
      emit(
        current.copyWith(
          settings: current.settings.copyWith(notificationsEnabled: saved),
          isUpdating: false,
          failure: null,
        ),
      );
      return true;
    } catch (error) {
      emit(
        current.copyWith(
          isUpdating: false,
          failure: ErrorMapper.map(error),
        ),
      );
      return false;
    }
  }

  /// İş arayanın kayıtlı iş arayanlar listesinde görünme açık rızasını
  /// açar/kapatır; her değişiklikte `accepted`, `acceptedAt` ve `version` yenilenir.
  Future<bool> toggleListingConsent(bool accepted) async {
    final current = state;
    if (current is! SettingsLoaded) return false;

    if (!current.canManageListingConsent) {
      emit(
        current.copyWith(
          failure: const PermissionFailure(AppStrings.errorPermissionDenied),
        ),
      );
      return false;
    }

    emit(current.copyWith(isUpdating: true, failure: null));
    try {
      final updatedConsent = await _repository.updateListingConsent(
        uid: current.settings.uid,
        accepted: accepted,
      );
      emit(
        current.copyWith(
          settings: current.settings.copyWith(consentListing: updatedConsent),
          isUpdating: false,
          failure: null,
        ),
      );
      return true;
    } catch (error) {
      emit(
        current.copyWith(
          isUpdating: false,
          failure: ErrorMapper.map(error),
        ),
      );
      return false;
    }
  }

  /// Aktif kullanıcı oturumunu kapatır.
  Future<bool> signOut() async {
    final current = state;
    if (current is SettingsLoaded) {
      emit(current.copyWith(isUpdating: true, failure: null));
    }

    try {
      await _repository.signOut();
      if (current is SettingsLoaded) {
        emit(
          current.copyWith(
            isUpdating: false,
            isSignedOut: true,
            failure: null,
          ),
        );
      }
      return true;
    } catch (error) {
      final mapped = ErrorMapper.map(error);
      if (current is SettingsLoaded) {
        emit(current.copyWith(isUpdating: false, failure: mapped));
      } else {
        emit(SettingsError(mapped));
      }
      return false;
    }
  }

  /// Oturum değiştiğinde ayarlar state'ini sıfırlar.
  void reset() => emit(const SettingsInitial());
}
