import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../../../core/constants/strings.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/validators.dart';
import '../models/app_user.dart';
import '../models/auth_session_user.dart';
import '../models/auth_user_bundle.dart';
import '../models/listing_consent.dart';
import '../models/user_role.dart';
import 'auth_repository.dart';

/// [AuthRepository] arayüzünün Firebase Auth, Cloud Firestore, Google Sign-In
/// ve Sign in with Apple kullanan üretim implementasyonu.
///
/// KİK App'in kimlik doğrulama akışlarında (`AuthCubit` üzerinden) ve çıkış
/// işlemlerinde (`SettingsRepository`) kullanılır.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
    GoogleSignIn? googleSignIn,
    this.appleWebAuthenticationOptions,
  })  : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _googleSignIn = googleSignIn ?? GoogleSignIn.instance;

  final FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;
  final GoogleSignIn _googleSignIn;
  final WebAuthenticationOptions? appleWebAuthenticationOptions;

  bool _googleInitialized = false;

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _firestore.collection('users');

  @override
  Stream<AuthSessionUser?> get authStateChanges =>
      _firebaseAuth.authStateChanges().map(_mapFirebaseUser);

  @override
  AuthSessionUser? get currentSession =>
      _mapFirebaseUser(_firebaseAuth.currentUser);

  @override
  Future<AuthUserBundle> registerJobSeeker({
    required String fullName,
    required String email,
    required String password,
    required String phone,
    required bool consentAccepted,
  }) async {
    final trimmedName = fullName.trim();
    final trimmedEmail = email.trim();
    final normalizedPhone = AppValidators.normalizeTurkishPhone(phone);

    final credential = await _firebaseAuth.createUserWithEmailAndPassword(
      email: trimmedEmail,
      password: password,
    );
    final firebaseUser = credential.user;
    if (firebaseUser == null) {
      throw const AuthFailure(AppStrings.errorGeneric, code: 'null-user');
    }

    final now = DateTime.now();
    final appUser = AppUser(
      uid: firebaseUser.uid,
      role: UserRole.jobSeeker,
      fullName: trimmedName,
      email: firebaseUser.email ?? trimmedEmail,
      phone: normalizedPhone.isEmpty ? null : normalizedPhone,
      professions: const [],
      subProfessions: const [],
      interestKeys: const [],
      consentListing: ListingConsent(
        accepted: consentAccepted,
        acceptedAt: now,
        version: AppStrings.consentListingVersion,
      ),
      isSubscribed: false,
      notificationsEnabled: true,
      createdAt: now,
      updatedAt: now,
    );

    await _persistNewUserOrRollback(firebaseUser, appUser);
    await _updateDisplayNameSafely(firebaseUser, trimmedName);
    await firebaseUser.sendEmailVerification();

    return AuthUserBundle(
      session: _mapFirebaseUser(firebaseUser)!,
      user: appUser,
    );
  }

  @override
  Future<AuthUserBundle> registerEmployer({
    required String fullName,
    required String email,
    required String password,
    required String companyTitle,
    required String contactInfo,
  }) async {
    final trimmedName = fullName.trim();
    final trimmedEmail = email.trim();

    final credential = await _firebaseAuth.createUserWithEmailAndPassword(
      email: trimmedEmail,
      password: password,
    );
    final firebaseUser = credential.user;
    if (firebaseUser == null) {
      throw const AuthFailure(AppStrings.errorGeneric, code: 'null-user');
    }

    final now = DateTime.now();
    final appUser = AppUser(
      uid: firebaseUser.uid,
      role: UserRole.employer,
      fullName: trimmedName,
      email: firebaseUser.email ?? trimmedEmail,
      companyTitle: companyTitle.trim(),
      contactInfo: contactInfo.trim(),
      isSubscribed: false,
      notificationsEnabled: true,
      createdAt: now,
      updatedAt: now,
    );

    await _persistNewUserOrRollback(firebaseUser, appUser);
    await _updateDisplayNameSafely(firebaseUser, trimmedName);
    await firebaseUser.sendEmailVerification();

    return AuthUserBundle(
      session: _mapFirebaseUser(firebaseUser)!,
      user: appUser,
    );
  }

  @override
  Future<AuthUserBundle> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final credential = await _firebaseAuth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final firebaseUser = credential.user;
    if (firebaseUser == null) {
      throw const AuthFailure(AppStrings.errorGeneric, code: 'null-user');
    }

    final profile = await getUserProfile(firebaseUser.uid);
    if (profile == null) {
      await _signOutSafely();
      throw const NotFoundFailure(
        AppStrings.errorUserNotFound,
        code: 'user-profile-not-found',
      );
    }

    return AuthUserBundle(
      session: _mapFirebaseUser(firebaseUser)!,
      user: profile,
    );
  }

  @override
  Future<AuthUserBundle> signInWithGoogle({
    required UserRole selectedRole,
    bool consentAccepted = false,
  }) async {
    if (!selectedRole.isSelfRegistrable) {
      throw const ValidationFailure(
        AppStrings.errorPermissionDenied,
        code: 'invalid-social-role',
      );
    }

    final GoogleSignInAccount account;
    try {
      if (!_googleInitialized) {
        await _googleSignIn.initialize();
        _googleInitialized = true;
      }
      account = await _googleSignIn.authenticate();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const AuthFailure(
          AppStrings.errorOperationCancelled,
          code: 'cancelled',
        );
      }
      throw AuthFailure(AppStrings.errorGeneric, code: e.code.name);
    }

    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw const AuthFailure(
        AppStrings.errorGeneric,
        code: 'missing-google-id-token',
      );
    }

    final credential = GoogleAuthProvider.credential(idToken: idToken);
    final userCredential = await _firebaseAuth.signInWithCredential(credential);
    final firebaseUser = userCredential.user;
    if (firebaseUser == null) {
      throw const AuthFailure(AppStrings.errorGeneric, code: 'null-user');
    }

    return _resolveOrCreateSocialUser(
      firebaseUser: firebaseUser,
      selectedRole: selectedRole,
      consentAccepted: consentAccepted,
      fallbackDisplayName: account.displayName,
      fallbackEmail: account.email,
    );
  }

  @override
  Future<AuthUserBundle> signInWithApple({
    required UserRole selectedRole,
    bool consentAccepted = false,
  }) async {
    if (!selectedRole.isSelfRegistrable) {
      throw const ValidationFailure(
        AppStrings.errorPermissionDenied,
        code: 'invalid-social-role',
      );
    }

    final rawNonce = generateNonce();
    final hashedNonce = sha256.convert(utf8.encode(rawNonce)).toString();

    final AuthorizationCredentialAppleID appleCredential;
    try {
      appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        webAuthenticationOptions: appleWebAuthenticationOptions,
        nonce: hashedNonce,
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) {
        throw const AuthFailure(
          AppStrings.errorOperationCancelled,
          code: 'cancelled',
        );
      }
      throw AuthFailure(AppStrings.errorGeneric, code: e.code.name);
    } on SignInWithAppleNotSupportedException {
      throw const AuthFailure(
        AppStrings.errorPermissionDenied,
        code: 'apple-not-supported',
      );
    }

    final idToken = appleCredential.identityToken;
    if (idToken == null || idToken.isEmpty) {
      throw const AuthFailure(
        AppStrings.errorGeneric,
        code: 'missing-apple-id-token',
      );
    }

    final oauthCredential = OAuthProvider('apple.com').credential(
      idToken: idToken,
      rawNonce: rawNonce,
    );
    final userCredential = await _firebaseAuth.signInWithCredential(
      oauthCredential,
    );
    final firebaseUser = userCredential.user;
    if (firebaseUser == null) {
      throw const AuthFailure(AppStrings.errorGeneric, code: 'null-user');
    }

    final appleFullName = [
      appleCredential.givenName?.trim(),
      appleCredential.familyName?.trim(),
    ].whereType<String>().where((part) => part.isNotEmpty).join(' ');

    if (appleFullName.isNotEmpty &&
        (firebaseUser.displayName == null ||
            firebaseUser.displayName!.trim().isEmpty)) {
      await _updateDisplayNameSafely(firebaseUser, appleFullName);
    }

    return _resolveOrCreateSocialUser(
      firebaseUser: firebaseUser,
      selectedRole: selectedRole,
      consentAccepted: consentAccepted,
      fallbackDisplayName: appleFullName.isEmpty ? null : appleFullName,
      fallbackEmail: appleCredential.email,
    );
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    await _firebaseAuth.sendPasswordResetEmail(email: email.trim());
  }

  @override
  Future<void> sendEmailVerification() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      throw const AuthFailure(
        AppStrings.errorUnauthenticated,
        code: 'unauthenticated',
      );
    }
    await user.sendEmailVerification();
  }

  @override
  Future<AuthSessionUser?> reloadCurrentUser() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return null;
    await user.reload();
    return _mapFirebaseUser(_firebaseAuth.currentUser);
  }

  @override
  Future<AppUser?> getUserProfile(String uid) async {
    final doc = await _usersRef.doc(uid).get();
    if (!doc.exists || doc.data() == null) return null;

    var user = AppUser.fromMap(doc.data()!, uid: doc.id);

    // E-posta verifyBeforeUpdateEmail ile onaylandıysa Firestore profilini eşitler.
    final authUser = _firebaseAuth.currentUser;
    final authEmail = authUser?.email?.trim();
    if (authUser != null &&
        authUser.uid == uid &&
        authEmail != null &&
        authEmail.isNotEmpty &&
        authEmail != user.email) {
      final now = DateTime.now();
      await _usersRef.doc(uid).update({
        'email': authEmail,
        'updatedAt': now,
      });
      user = user.copyWith(email: authEmail, updatedAt: now);
    }

    return user;
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _firebaseAuth.currentUser;
    final email = user?.email;
    if (user == null || email == null || email.trim().isEmpty) {
      throw const AuthFailure(
        AppStrings.errorUnauthenticated,
        code: 'unauthenticated',
      );
    }

    final credential = EmailAuthProvider.credential(
      email: email,
      password: currentPassword,
    );
    await user.reauthenticateWithCredential(credential);
    await user.updatePassword(newPassword);
  }

  @override
  Future<void> signOut() async {
    await _firebaseAuth.signOut();
    if (_googleInitialized) {
      try {
        await _googleSignIn.signOut();
      } catch (_) {
        // Google oturumu zaten kapalıysa çıkış akışını kesme.
      }
    }
  }

  Future<AuthUserBundle> _resolveOrCreateSocialUser({
    required User firebaseUser,
    required UserRole selectedRole,
    required bool consentAccepted,
    String? fallbackDisplayName,
    String? fallbackEmail,
  }) async {
    final existing = await getUserProfile(firebaseUser.uid);
    if (existing != null) {
      return AuthUserBundle(
        session: _mapFirebaseUser(firebaseUser)!,
        user: existing,
      );
    }

    final now = DateTime.now();
    final resolvedName =
        (firebaseUser.displayName ?? fallbackDisplayName ?? '').trim();
    final resolvedEmail = (firebaseUser.email ?? fallbackEmail ?? '').trim();

    final newUser = AppUser(
      uid: firebaseUser.uid,
      role: selectedRole,
      fullName: resolvedName,
      email: resolvedEmail,
      phone: null,
      professions: const [],
      subProfessions: const [],
      interestKeys: const [],
      consentListing: selectedRole == UserRole.jobSeeker
          ? ListingConsent(
              accepted: consentAccepted,
              acceptedAt: now,
              version: AppStrings.consentListingVersion,
            )
          : null,
      companyTitle: selectedRole == UserRole.employer ? '' : null,
      contactInfo: selectedRole == UserRole.employer ? '' : null,
      isSubscribed: false,
      notificationsEnabled: true,
      createdAt: now,
      updatedAt: now,
    );

    await _usersRef.doc(firebaseUser.uid).set(newUser.toMap());
    return AuthUserBundle(
      session: _mapFirebaseUser(firebaseUser)!,
      user: newUser,
    );
  }

  Future<void> _persistNewUserOrRollback(User firebaseUser, AppUser user) async {
    try {
      await _usersRef.doc(firebaseUser.uid).set(user.toMap());
    } catch (_) {
      try {
        await firebaseUser.delete();
      } catch (_) {
        await _signOutSafely();
      }
      rethrow;
    }
  }

  Future<void> _updateDisplayNameSafely(User user, String fullName) async {
    if (fullName.trim().isEmpty) return;
    try {
      await user.updateDisplayName(fullName.trim());
    } catch (_) {
      // DisplayName güncellemesi ikincil; kayıt akışını bozmaz.
    }
  }

  Future<void> _signOutSafely() async {
    try {
      await _firebaseAuth.signOut();
    } catch (_) {}
  }

  AuthSessionUser? _mapFirebaseUser(User? user) {
    if (user == null) return null;
    final providers = user.providerData
        .map((info) => info.providerId)
        .where((id) => id.isNotEmpty)
        .toList(growable: false);

    return AuthSessionUser(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
      emailVerified: user.emailVerified,
      providerIds: providers,
    );
  }
}
