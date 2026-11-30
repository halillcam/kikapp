import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kikapp/core/constants/strings.dart';
import 'package:kikapp/core/errors/failures.dart';
import 'package:kikapp/core/utils/validators.dart';
import 'package:kikapp/features/auth/cubit/auth_cubit.dart';
import 'package:kikapp/features/auth/cubit/auth_state.dart';
import 'package:kikapp/features/auth/data/models/app_user.dart';
import 'package:kikapp/features/auth/data/models/auth_session_user.dart';
import 'package:kikapp/features/auth/data/models/auth_user_bundle.dart';
import 'package:kikapp/features/auth/data/models/listing_consent.dart';
import 'package:kikapp/features/auth/data/models/user_role.dart';
import 'package:kikapp/features/auth/data/repositories/auth_repository.dart';

class _FakeAuthRepository implements AuthRepository {
  final StreamController<AuthSessionUser?> _controller =
      StreamController<AuthSessionUser?>.broadcast();

  final Map<String, AppUser> users = {};
  AuthSessionUser? _session;

  int sendVerificationCalls = 0;
  int passwordResetCalls = 0;
  int changePasswordCalls = 0;
  int signOutCalls = 0;
  Object? errorToThrow;

  void setSession(AuthSessionUser? session, {bool emitStream = false}) {
    _session = session;
    if (emitStream) {
      _controller.add(session);
    }
  }

  @override
  Stream<AuthSessionUser?> get authStateChanges => _controller.stream;

  @override
  AuthSessionUser? get currentSession => _session;

  @override
  Future<AuthUserBundle> registerJobSeeker({
    required String fullName,
    required String email,
    required String password,
    required String phone,
    required bool consentAccepted,
  }) async {
    _maybeThrow();
    const uid = 'job_seeker_1';
    final now = DateTime.now();
    final user = AppUser(
      uid: uid,
      role: UserRole.jobSeeker,
      fullName: fullName.trim(),
      email: email.trim(),
      phone: AppValidators.normalizeTurkishPhone(phone),
      consentListing: ListingConsent(
        accepted: consentAccepted,
        acceptedAt: now,
        version: AppStrings.consentListingVersion,
      ),
      createdAt: now,
      updatedAt: now,
    );
    users[uid] = user;
    _session = AuthSessionUser(
      uid: uid,
      email: user.email,
      displayName: user.fullName,
      emailVerified: false,
      providerIds: const ['password'],
    );
    sendVerificationCalls += 1;
    return AuthUserBundle(session: _session!, user: user);
  }

  @override
  Future<AuthUserBundle> registerEmployer({
    required String fullName,
    required String email,
    required String password,
    required String companyTitle,
    required String contactInfo,
  }) async {
    _maybeThrow();
    const uid = 'employer_1';
    final now = DateTime.now();
    final user = AppUser(
      uid: uid,
      role: UserRole.employer,
      fullName: fullName.trim(),
      email: email.trim(),
      companyTitle: companyTitle.trim(),
      contactInfo: contactInfo.trim(),
      isSubscribed: false,
      createdAt: now,
      updatedAt: now,
    );
    users[uid] = user;
    _session = AuthSessionUser(
      uid: uid,
      email: user.email,
      displayName: user.fullName,
      emailVerified: false,
      providerIds: const ['password'],
    );
    sendVerificationCalls += 1;
    return AuthUserBundle(session: _session!, user: user);
  }

  @override
  Future<AuthUserBundle> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    _maybeThrow();
    final found = users.values.firstWhere(
      (u) => u.email == email.trim(),
      orElse: () => throw FirebaseAuthException(code: 'user-not-found'),
    );
    _session ??= AuthSessionUser(
      uid: found.uid,
      email: found.email,
      emailVerified: false,
      providerIds: const ['password'],
    );
    return AuthUserBundle(session: _session!, user: found);
  }

  @override
  Future<AuthUserBundle> signInWithGoogle({
    required UserRole selectedRole,
    bool consentAccepted = false,
  }) async {
    _maybeThrow();
    return _signInSocial(
      uid: 'google_u1',
      providerId: 'google.com',
      selectedRole: selectedRole,
      consentAccepted: consentAccepted,
    );
  }

  @override
  Future<AuthUserBundle> signInWithApple({
    required UserRole selectedRole,
    bool consentAccepted = false,
  }) async {
    _maybeThrow();
    return _signInSocial(
      uid: 'apple_u1',
      providerId: 'apple.com',
      selectedRole: selectedRole,
      consentAccepted: consentAccepted,
    );
  }

  AuthUserBundle _signInSocial({
    required String uid,
    required String providerId,
    required UserRole selectedRole,
    required bool consentAccepted,
  }) {
    final existing = users[uid];
    final session = AuthSessionUser(
      uid: uid,
      email: existing?.email ?? '$uid@privaterelay.appleid.com',
      // Apple "e-postamı gizle" veya bazı senaryolarda emailVerified false olsa bile muafiyet test edilir.
      emailVerified: false,
      providerIds: [providerId],
    );
    _session = session;

    if (existing != null) {
      return AuthUserBundle(session: session, user: existing);
    }

    final now = DateTime.now();
    final created = AppUser(
      uid: uid,
      role: selectedRole,
      fullName: '',
      email: session.email ?? '',
      phone: null,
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
      createdAt: now,
      updatedAt: now,
    );
    users[uid] = created;
    return AuthUserBundle(session: session, user: created);
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    _maybeThrow();
    passwordResetCalls += 1;
  }

  @override
  Future<void> sendEmailVerification() async {
    _maybeThrow();
    sendVerificationCalls += 1;
  }

  @override
  Future<AuthSessionUser?> reloadCurrentUser() async {
    _maybeThrow();
    return _session;
  }

  @override
  Future<AppUser?> getUserProfile(String uid) async {
    _maybeThrow();
    return users[uid];
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    _maybeThrow();
    changePasswordCalls += 1;
  }

  @override
  Future<void> signOut() async {
    _maybeThrow();
    signOutCalls += 1;
    _session = null;
  }

  void _maybeThrow() {
    final err = errorToThrow;
    if (err != null) {
      errorToThrow = null;
      throw err;
    }
  }

  Future<void> dispose() => _controller.close();
}

void main() {
  late _FakeAuthRepository repo;
  late AuthCubit cubit;

  setUp(() {
    repo = _FakeAuthRepository();
    cubit = AuthCubit(authRepository: repo);
  });

  tearDown(() async {
    await cubit.close();
    await repo.dispose();
  });

  group('AuthCubit persistent session & role routing', () {
    test('emits AuthUnauthenticated when no session exists', () async {
      await cubit.initialize();
      expect(cubit.state, isA<AuthUnauthenticated>());
    });

    test('routes unverified password jobSeeker to AuthNeedsEmailVerification',
        () async {
      repo.users['u1'] = const AppUser(
        uid: 'u1',
        role: UserRole.jobSeeker,
        email: 'ali@example.com',
      );
      repo.setSession(
        const AuthSessionUser(
          uid: 'u1',
          email: 'ali@example.com',
          emailVerified: false,
          providerIds: ['password'],
        ),
      );

      await cubit.initialize();
      expect(cubit.state, isA<AuthNeedsEmailVerification>());
    });

    test('exempts campaignPartner from email verification', () async {
      repo.users['cp1'] = const AppUser(
        uid: 'cp1',
        role: UserRole.campaignPartner,
        email: 'tatli@park.com',
        companyName: 'Tatlı Park',
      );
      repo.setSession(
        const AuthSessionUser(
          uid: 'cp1',
          email: 'tatli@park.com',
          emailVerified: false,
          providerIds: ['password'],
        ),
      );

      await cubit.initialize();
      expect(cubit.state, isA<AuthAuthenticatedCampaignPartner>());
      final authState = cubit.state as AuthAuthenticatedCampaignPartner;
      expect(authState.user.companyName, 'Tatlı Park');
    });

    test(
        'routes verified jobSeeker without professions to AuthNeedsProfessionSetup and with professions to AuthAuthenticatedJobSeeker',
        () async {
      repo.users['u1'] = const AppUser(
        uid: 'u1',
        role: UserRole.jobSeeker,
        email: 'ali@example.com',
        professions: [],
      );
      repo.setSession(
        const AuthSessionUser(
          uid: 'u1',
          email: 'ali@example.com',
          emailVerified: true,
          providerIds: ['password'],
        ),
      );

      await cubit.initialize();
      expect(cubit.state, isA<AuthNeedsProfessionSetup>());

      final updated = repo.users['u1']!.copyWith(
        professions: ['yazilim_gelistirici'],
        interestKeys: ['yazilim_gelistirici'],
      );
      repo.users['u1'] = updated;

      await cubit.refreshUserProfile(updatedUser: updated);
      expect(cubit.state, isA<AuthAuthenticatedJobSeeker>());
    });

    test('routes verified employer to AuthAuthenticatedEmployer', () async {
      repo.users['e1'] = const AppUser(
        uid: 'e1',
        role: UserRole.employer,
        email: 'ik@firma.com',
        companyTitle: 'Örnek A.Ş.',
      );
      repo.setSession(
        const AuthSessionUser(
          uid: 'e1',
          email: 'ik@firma.com',
          emailVerified: true,
          providerIds: ['password'],
        ),
      );

      await cubit.initialize();
      expect(cubit.state, isA<AuthAuthenticatedEmployer>());
    });
  });

  group('AuthCubit registration & social sign-in', () {
    test('registers jobSeeker with consent and starts 60s verification cooldown',
        () async {
      await cubit.registerJobSeeker(
        fullName: 'Ayşe Yılmaz',
        email: 'ayse@example.com',
        password: 'password123',
        phone: '+90 532 111 22 33',
        consentAccepted: true,
      );

      expect(cubit.state, isA<AuthNeedsEmailVerification>());
      final state = cubit.state as AuthNeedsEmailVerification;
      expect(state.user.role, UserRole.jobSeeker);
      expect(state.user.phone, '05321112233');
      expect(state.user.consentListing?.accepted, isTrue);
      expect(state.cooldownSeconds, 60);
      expect(repo.sendVerificationCalls, 1);
    });

    test('registers employer with isSubscribed false and requires verification',
        () async {
      await cubit.registerEmployer(
        fullName: 'Mehmet Demir',
        email: 'mehmet@firma.com',
        password: 'password123',
        companyTitle: 'Demir Lojistik Ltd.',
        contactInfo: '05331234567',
      );

      expect(cubit.state, isA<AuthNeedsEmailVerification>());
      final state = cubit.state as AuthNeedsEmailVerification;
      expect(state.user.role, UserRole.employer);
      expect(state.user.isSubscribed, isFalse);
      expect(state.user.companyTitle, 'Demir Lojistik Ltd.');
    });

    test(
        'Google & Apple Sign-In skip verification and allow missing name/phone',
        () async {
      await cubit.signInWithGoogle(
        selectedRole: UserRole.jobSeeker,
        consentAccepted: false,
      );
      expect(cubit.state, isA<AuthNeedsProfessionSetup>());
      final googleUser = (cubit.state as AuthNeedsProfessionSetup).user;
      expect(googleUser.fullName, isEmpty);
      expect(googleUser.phone, isNull);
      expect(googleUser.consentListing?.accepted, isFalse);

      // Mevcut kullanıcı yeniden girdiğinde eski rolünü korur.
      repo.users['apple_u1'] = const AppUser(
        uid: 'apple_u1',
        role: UserRole.employer,
        email: 'apple@firma.com',
      );
      await cubit.signInWithApple(selectedRole: UserRole.jobSeeker);
      expect(cubit.state, isA<AuthAuthenticatedEmployer>());
    });
  });

  group('AuthCubit 60s email verification cooldown & checks', () {
    test('enforces 60s resend cooldown and updates countdown each second', () {
      fakeAsync((async) {
        repo.users['u1'] = const AppUser(
          uid: 'u1',
          role: UserRole.jobSeeker,
          email: 'ali@example.com',
        );
        repo.setSession(
          const AuthSessionUser(
            uid: 'u1',
            email: 'ali@example.com',
            emailVerified: false,
            providerIds: ['password'],
          ),
        );

        cubit.signInWithEmailAndPassword(
          email: 'ali@example.com',
          password: 'secret',
        );
        async.flushMicrotasks();

        expect(cubit.state, isA<AuthNeedsEmailVerification>());
        expect(
          (cubit.state as AuthNeedsEmailVerification).cooldownSeconds,
          0,
        );

        cubit.resendVerificationEmail();
        async.flushMicrotasks();
        expect(repo.sendVerificationCalls, 1);
        expect(
          (cubit.state as AuthNeedsEmailVerification).cooldownSeconds,
          60,
        );

        // 30 sn geçince cooldown 30 olmalı ve tekrar gönderim engellenmeli.
        async.elapse(const Duration(seconds: 30));
        expect(
          (cubit.state as AuthNeedsEmailVerification).cooldownSeconds,
          30,
        );

        cubit.resendVerificationEmail();
        async.flushMicrotasks();
        expect(repo.sendVerificationCalls, 1);

        // Hâlâ doğrulanmamışsa kontrol sırasında kalan süre korunur.
        cubit.checkEmailVerification();
        async.flushMicrotasks();
        final stillWaiting = cubit.state as AuthNeedsEmailVerification;
        expect(stillWaiting.isEmailNotVerifiedYet, isTrue);
        expect(stillWaiting.cooldownSeconds, 30);

        // Kalan 30 sn bitince cooldown 0 olur ve tekrar gönderim açılır.
        async.elapse(const Duration(seconds: 30));
        expect(
          (cubit.state as AuthNeedsEmailVerification).cooldownSeconds,
          0,
        );

        cubit.resendVerificationEmail();
        async.flushMicrotasks();
        expect(repo.sendVerificationCalls, 2);

        // Kullanıcı doğrulayınca meslek seçimine geçer.
        repo.setSession(
          const AuthSessionUser(
            uid: 'u1',
            email: 'ali@example.com',
            emailVerified: true,
            providerIds: ['password'],
          ),
        );
        cubit.checkEmailVerification();
        async.flushMicrotasks();
        expect(cubit.state, isA<AuthNeedsProfessionSetup>());
      });
    });
  });

  group('AuthCubit errors, reset password, change password & signOut', () {
    test('maps FirebaseAuthException via ErrorMapper to Turkish Failure',
        () async {
      repo.errorToThrow = FirebaseAuthException(code: 'wrong-password');
      await cubit.signInWithEmailAndPassword(
        email: 'test@example.com',
        password: 'wrong',
      );

      expect(cubit.state, isA<AuthError>());
      final errorState = cubit.state as AuthError;
      expect(errorState.failure, isA<AuthFailure>());
      expect(errorState.failure.message, AppStrings.errorWrongPassword);
    });

    test('handles forgot password, change password and signOut', () async {
      await cubit.sendPasswordResetEmail('ali@example.com');
      expect(cubit.state, isA<AuthPasswordResetSent>());
      expect(repo.passwordResetCalls, 1);

      repo.users['e1'] = const AppUser(
        uid: 'e1',
        role: UserRole.employer,
        email: 'e1@example.com',
      );
      repo.setSession(
        const AuthSessionUser(
          uid: 'e1',
          email: 'e1@example.com',
          emailVerified: true,
          providerIds: ['password'],
        ),
      );
      await cubit.checkAuthStatus();
      expect(cubit.state, isA<AuthAuthenticatedEmployer>());

      await cubit.changePassword(
        currentPassword: 'oldPassword',
        newPassword: 'newPassword123',
      );
      expect(repo.changePasswordCalls, 1);
      expect(cubit.state, isA<AuthAuthenticatedEmployer>());
      expect((cubit.state as AuthAuthenticatedEmployer).passwordUpdated, isTrue);

      await cubit.signOut();
      expect(repo.signOutCalls, 1);
      expect(cubit.state, isA<AuthUnauthenticated>());
    });
  });
}
