import 'package:equatable/equatable.dart';

import 'app_user.dart';
import 'auth_session_user.dart';

/// Auth oturum bilgisi ile Firestore `users/{uid}` profilini tek dönüşte taşır.
class AuthUserBundle extends Equatable {
  const AuthUserBundle({
    required this.session,
    required this.user,
  });

  final AuthSessionUser session;
  final AppUser user;

  @override
  List<Object?> get props => [session, user];
}
