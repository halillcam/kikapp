import 'package:equatable/equatable.dart';

import '../../../core/errors/failures.dart';
import '../data/models/app_settings.dart';

/// Ayarlar ekranı (25) state tanımları.
sealed class SettingsState extends Equatable {
  const SettingsState();

  @override
  List<Object?> get props => [];
}

/// Ayarlar henüz yüklenmemişken başlangıç state'i.
final class SettingsInitial extends SettingsState {
  const SettingsInitial();
}

/// Ayarlar Firestore'dan okunurken yayılır.
final class SettingsLoading extends SettingsState {
  const SettingsLoading();
}

/// Ayarların yüklü ve değiştirilebilir olduğu çalışma state'i.
final class SettingsLoaded extends SettingsState {
  const SettingsLoaded({
    required this.settings,
    this.isUpdating = false,
    this.isSignedOut = false,
    this.failure,
  });

  final AppSettings settings;
  final bool isUpdating;
  final bool isSignedOut;
  final Failure? failure;

  bool get canManageListingConsent => settings.canManageListingConsent;
  bool get notificationsEnabled => settings.notificationsEnabled;
  bool get isListingVisible => settings.isListingVisible;

  SettingsLoaded copyWith({
    AppSettings? settings,
    bool? isUpdating,
    bool? isSignedOut,
    Object? failure = _settingsStateUnset,
  }) {
    return SettingsLoaded(
      settings: settings ?? this.settings,
      isUpdating: isUpdating ?? this.isUpdating,
      isSignedOut: isSignedOut ?? this.isSignedOut,
      failure: identical(failure, _settingsStateUnset)
          ? this.failure
          : failure as Failure?,
    );
  }

  @override
  List<Object?> get props => [
        settings,
        isUpdating,
        isSignedOut,
        failure,
      ];
}

/// Ayarlar yüklenirken kritik bir hata oluşursa yayılır.
final class SettingsError extends SettingsState {
  const SettingsError(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}

const Object _settingsStateUnset = Object();
