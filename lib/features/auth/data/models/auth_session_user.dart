import 'package:equatable/equatable.dart';

/// Firebase Auth oturum bilgisini `firebase_auth` bağımlılığı olmadan
/// Cubit katmanına taşıyan hafif oturum özeti.
class AuthSessionUser extends Equatable {
  const AuthSessionUser({
    required this.uid,
    this.email,
    this.displayName,
    this.emailVerified = false,
    this.providerIds = const [],
  });

  final String uid;
  final String? email;
  final String? displayName;
  final bool emailVerified;
  final List<String> providerIds;

  /// Google veya Apple ile giriş yapan kullanıcılar e-posta doğrulamasından muaftır.
  bool get isOAuthUser =>
      providerIds.contains('google.com') || providerIds.contains('apple.com');

  @override
  List<Object?> get props => [
        uid,
        email,
        displayName,
        emailVerified,
        providerIds,
      ];
}
