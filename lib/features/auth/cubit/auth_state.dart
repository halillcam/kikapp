import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../data/models/app_user.dart';

/// KİK App kimlik doğrulama ve rol bazlı yönlendirme durumları.
///
/// Uygulama açılışında kalıcı oturumu çözer, doğrulama/meslek kurulumu eksikse
/// ara durumlara yönlendirir ve üç rol için ayrı oturum state'i üretir.
sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// Uygulama ilk açıldığında oturum kontrolü henüz başlamamışken kullanılır.
final class AuthInitial extends AuthState {
  const AuthInitial();
}

/// Giriş, kayıt veya oturum yenileme işlemi devam ederken yayılır.
final class AuthLoading extends AuthState {
  const AuthLoading();
}

/// Aktif oturum yok; kullanıcı giriş/kayıt akışına yönlendirilir.
final class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

/// E-posta doğrulaması bekleyen kullanıcı durumu.
///
/// `campaignPartner` rolü ile Google ve Apple ile giren kullanıcılar bu duruma
/// düşmez; yalnızca e-posta+şifre ile kayıt olmuş doğrulanmamış kullanıcılar gelir.
final class AuthNeedsEmailVerification extends AuthState {
  const AuthNeedsEmailVerification({
    required this.user,
    this.cooldownSeconds = 0,
    this.isEmailNotVerifiedYet = false,
  });

  final AppUser user;
  final int cooldownSeconds;
  final bool isEmailNotVerifiedYet;

  bool get canResend => cooldownSeconds <= 0;

  AuthNeedsEmailVerification copyWith({
    AppUser? user,
    int? cooldownSeconds,
    bool? isEmailNotVerifiedYet,
  }) {
    return AuthNeedsEmailVerification(
      user: user ?? this.user,
      cooldownSeconds: cooldownSeconds ?? this.cooldownSeconds,
      isEmailNotVerifiedYet:
          isEmailNotVerifiedYet ?? this.isEmailNotVerifiedYet,
    );
  }

  @override
  List<Object?> get props => [user, cooldownSeconds, isEmailNotVerifiedYet];
}

/// E-postasını doğrulamış ancak henüz meslek seçmemiş iş arayan durumu.
final class AuthNeedsProfessionSetup extends AuthState {
  const AuthNeedsProfessionSetup({required this.user});

  final AppUser user;

  @override
  List<Object?> get props => [user];
}

/// Oturumu doğrulanmış ve yönlendirmeye hazır kullanıcıların ortak tabanı.
sealed class AuthAuthenticated extends AuthState {
  const AuthAuthenticated({
    required this.user,
    this.passwordUpdated = false,
  });

  final AppUser user;
  final bool passwordUpdated;

  @override
  List<Object?> get props => [user, passwordUpdated];
}

/// Meslek kurulumu tamamlanmış iş arayan oturumu.
final class AuthAuthenticatedJobSeeker extends AuthAuthenticated {
  const AuthAuthenticatedJobSeeker({
    required super.user,
    super.passwordUpdated = false,
  });
}

/// İş veren oturumu.
final class AuthAuthenticatedEmployer extends AuthAuthenticated {
  const AuthAuthenticatedEmployer({
    required super.user,
    super.passwordUpdated = false,
  });
}

/// Kampanyacı (`campaignPartner`) oturumu (tek ekran `Kampanyalarım`).
final class AuthAuthenticatedCampaignPartner extends AuthAuthenticated {
  const AuthAuthenticatedCampaignPartner({
    required super.user,
    super.passwordUpdated = false,
  });
}

/// Şifre sıfırlama bağlantısı başarıyla gönderildiğinde yayılır.
final class AuthPasswordResetSent extends AuthState {
  const AuthPasswordResetSent({required this.email});

  final String email;

  @override
  List<Object?> get props => [email];
}

/// Tüm kimlik doğrulama hatalarını Türkçe [Failure] nesnesiyle taşır.
final class AuthError extends AuthState {
  const AuthError(this.failure, {this.previousState});

  final Failure failure;
  final AuthState? previousState;

  @override
  List<Object?> get props => [failure, previousState];
}
