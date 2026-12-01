import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/strings.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/errors/failures.dart';
import '../../../core/utils/validators.dart';
import '../data/models/app_user.dart';
import '../data/models/auth_session_user.dart';
import '../data/models/user_role.dart';
import '../data/repositories/auth_repository.dart';
import 'auth_state.dart';

/// KİK App kimlik doğrulama, kalıcı oturum ve rol bazlı yönlendirme Cubit'i.
///
/// Uygulama kök seviyesinde kalıcı oturumu dinler, kayıt/giriş/Google/Apple
/// akışlarını yönetir, mail doğrulama ekranında 60 saniyelik tekrar gönderim
/// bekleme süresini takip eder ve tüm hataları [ErrorMapper] ile Türkçe [Failure]
/// olarak state'e aktarır.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit({
    required this._authRepository,
    Duration resendCooldown = const Duration(seconds: 60),
    this.allowDevEmailVerificationBypass = false,
  })  : _resendCooldownSeconds = resendCooldown.inSeconds,
        super(const AuthInitial());

  final AuthRepository _authRepository;
  final int _resendCooldownSeconds;

  /// Yerel emülatör geliştirme modunda "Doğruladım, Devam Et" butonuyla
  /// mail doğrulamasını geçici olarak atlamaya izin verir.
  // TODO(release): Canlı Firebase ortamında false kalmalıdır.
  final bool allowDevEmailVerificationBypass;

  StreamSubscription<AuthSessionUser?>? _authSubscription;
  Timer? _cooldownTimer;
  bool _isAuthOperationInProgress = false;
  final Set<String> _devBypassedUids = <String>{};

  /// Kalıcı oturum dinleyicisini başlatır ve mevcut oturum durumunu çözer.
  Future<void> initialize() async {
    await _authSubscription?.cancel();
    _authSubscription = _authRepository.authStateChanges.listen(
      _onAuthSessionChanged,
      onError: (Object error) {
        if (isClosed) return;
        emit(AuthError(ErrorMapper.map(error)));
      },
    );

    await checkAuthStatus();
  }

  /// Mevcut Firebase Auth oturumunu ve `users/{uid}` profilini okuyarak
  /// başlangıç yönlendirme durumunu belirler.
  Future<void> checkAuthStatus() async {
    final session = _authRepository.currentSession;
    if (session == null) {
      _stopCooldownTimer();
      emit(const AuthUnauthenticated());
      return;
    }

    emit(const AuthLoading());
    await _resolveSession(session);
  }

  /// İş arayan (`jobSeeker`) e-posta + şifre kaydını gerçekleştirir.
  Future<void> registerJobSeeker({
    required String fullName,
    required String email,
    required String password,
    required String phone,
    required bool consentAccepted,
  }) async {
    final validationError = _validateFields([
      AppValidators.validateFullName(fullName),
      AppValidators.validateEmail(email),
      AppValidators.validatePassword(password),
      AppValidators.validateTurkishPhone(phone),
    ]);
    if (validationError != null) {
      emit(
        AuthError(
          ValidationFailure(validationError),
          previousState: _baseState(state),
        ),
      );
      return;
    }

    await _runAuthOperation(() async {
      final bundle = await _authRepository.registerJobSeeker(
        fullName: fullName,
        email: email,
        password: password,
        phone: phone,
        consentAccepted: consentAccepted,
      );
      _emitResolvedState(
        bundle.session,
        bundle.user,
        startVerificationCooldown: true,
      );
    });
  }

  /// İş veren (`employer`) e-posta + şifre kaydını gerçekleştirir.
  Future<void> registerEmployer({
    required String fullName,
    required String email,
    required String password,
    required String companyTitle,
    required String contactInfo,
  }) async {
    final validationError = _validateFields([
      AppValidators.validateFullName(fullName),
      AppValidators.validateEmail(email),
      AppValidators.validatePassword(password),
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
      emit(
        AuthError(
          ValidationFailure(validationError),
          previousState: _baseState(state),
        ),
      );
      return;
    }

    await _runAuthOperation(() async {
      final bundle = await _authRepository.registerEmployer(
        fullName: fullName,
        email: email,
        password: password,
        companyTitle: companyTitle,
        contactInfo: contactInfo,
      );
      _emitResolvedState(
        bundle.session,
        bundle.user,
        startVerificationCooldown: true,
      );
    });
  }

  /// E-posta ve şifre ile giriş yapar (`jobSeeker`, `employer`, `campaignPartner`).
  Future<void> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final validationError = _validateFields([
      AppValidators.validateEmail(email),
      AppValidators.validateRequired(
        password,
        fieldName: AppStrings.passwordLabel,
      ),
    ]);
    if (validationError != null) {
      emit(
        AuthError(
          ValidationFailure(validationError),
          previousState: _baseState(state),
        ),
      );
      return;
    }

    await _runAuthOperation(() async {
      final bundle = await _authRepository.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      _emitResolvedState(bundle.session, bundle.user);
    });
  }

  /// Google ile giriş / kayıt işlemini yürütür.
  Future<void> signInWithGoogle({
    required UserRole selectedRole,
    bool consentAccepted = false,
  }) async {
    await _runAuthOperation(() async {
      final bundle = await _authRepository.signInWithGoogle(
        selectedRole: selectedRole,
        consentAccepted: consentAccepted,
      );
      _emitResolvedState(bundle.session, bundle.user);
    });
  }

  /// Sign in with Apple ile giriş / kayıt işlemini yürütür.
  Future<void> signInWithApple({
    required UserRole selectedRole,
    bool consentAccepted = false,
  }) async {
    await _runAuthOperation(() async {
      final bundle = await _authRepository.signInWithApple(
        selectedRole: selectedRole,
        consentAccepted: consentAccepted,
      );
      _emitResolvedState(bundle.session, bundle.user);
    });
  }

  /// Şifre sıfırlama bağlantısı gönderir.
  Future<void> sendPasswordResetEmail(String email) async {
    final emailError = AppValidators.validateEmail(email);
    if (emailError != null) {
      emit(
        AuthError(
          ValidationFailure(emailError),
          previousState: _baseState(state),
        ),
      );
      return;
    }

    final previous = _baseState(state);
    emit(const AuthLoading());
    try {
      await _authRepository.sendPasswordResetEmail(email);
      emit(AuthPasswordResetSent(email: email.trim()));
    } catch (error) {
      emit(AuthError(ErrorMapper.map(error), previousState: previous));
    }
  }

  /// Doğrulama e-postasını 60 saniyelik bekleme süresi dolduysa yeniden gönderir.
  Future<void> resendVerificationEmail() async {
    final current = _verificationStateFrom(state);
    if (current != null && !current.canResend) {
      return;
    }

    final previous = _baseState(state);
    try {
      await _authRepository.sendEmailVerification();
      if (current != null) {
        _startCooldownTimer(current.user);
      } else {
        final session = _authRepository.currentSession;
        if (session == null) {
          emit(const AuthUnauthenticated());
          return;
        }
        final user = await _authRepository.getUserProfile(session.uid);
        if (user == null) {
          emit(
            AuthError(
              const NotFoundFailure(AppStrings.errorUserNotFound),
              previousState: previous,
            ),
          );
          return;
        }
        _startCooldownTimer(user);
      }
    } catch (error) {
      emit(AuthError(ErrorMapper.map(error), previousState: previous));
    }
  }

  /// Firebase oturumunu yenileyip e-posta doğrulamasının tamamlanıp
  /// tamamlanmadığını kontrol eder.
  Future<void> checkEmailVerification() async {
    final currentVerification = _verificationStateFrom(state);
    final previous = _baseState(state);

    try {
      final reloadedSession = await _authRepository.reloadCurrentUser();
      if (reloadedSession == null) {
        _stopCooldownTimer();
        emit(const AuthUnauthenticated());
        return;
      }

      final user = currentVerification?.user ??
          await _authRepository.getUserProfile(reloadedSession.uid);
      if (user == null) {
        emit(
          AuthError(
            const NotFoundFailure(AppStrings.errorUserNotFound),
            previousState: previous,
          ),
        );
        return;
      }

      if (allowDevEmailVerificationBypass && !reloadedSession.emailVerified) {
        _devBypassedUids.add(user.uid);
      }

      final isExempt = user.role == UserRole.campaignPartner ||
          reloadedSession.isOAuthUser ||
          (allowDevEmailVerificationBypass &&
              _devBypassedUids.contains(user.uid));
      if (!reloadedSession.emailVerified && !isExempt) {
        final remaining = currentVerification?.cooldownSeconds ?? 0;
        emit(
          AuthNeedsEmailVerification(
            user: user,
            cooldownSeconds: remaining,
            isEmailNotVerifiedYet: true,
          ),
        );
        return;
      }

      _emitResolvedState(reloadedSession, user);
    } catch (error) {
      emit(AuthError(ErrorMapper.map(error), previousState: previous));
    }
  }

  /// Profil veya meslek seçimi güncellendikten sonra Firestore'daki güncel
  /// `users/{uid}` verisiyle yönlendirme state'ini yeniler.
  Future<void> refreshUserProfile({AppUser? updatedUser}) async {
    final session = _authRepository.currentSession;
    if (session == null) {
      _stopCooldownTimer();
      emit(const AuthUnauthenticated());
      return;
    }

    if (updatedUser != null) {
      _emitResolvedState(session, updatedUser);
      return;
    }

    final previous = _baseState(state);
    try {
      final fetched = await _authRepository.getUserProfile(session.uid);
      if (fetched == null) {
        emit(
          AuthError(
            const NotFoundFailure(AppStrings.errorUserNotFound),
            previousState: previous,
          ),
        );
        return;
      }
      _emitResolvedState(session, fetched);
    } catch (error) {
      emit(AuthError(ErrorMapper.map(error), previousState: previous));
    }
  }

  /// Mevcut şifreyi doğrulayıp kullanıcı şifresini günceller.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final validationError = _validateFields([
      AppValidators.validateRequired(
        currentPassword,
        fieldName: AppStrings.passwordLabel,
      ),
      AppValidators.validatePassword(newPassword),
    ]);
    if (validationError != null) {
      emit(
        AuthError(
          ValidationFailure(validationError),
          previousState: _baseState(state),
        ),
      );
      return;
    }

    final previous = _baseState(state);
    try {
      await _authRepository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      if (previous is AuthAuthenticated) {
        _emitAuthenticatedForRole(previous.user, passwordUpdated: true);
      } else {
        await checkAuthStatus();
      }
    } catch (error) {
      emit(AuthError(ErrorMapper.map(error), previousState: previous));
    }
  }

  /// Aktif oturumu kapatır ve `AuthUnauthenticated` durumuna döner.
  Future<void> signOut() async {
    final previous = _baseState(state);
    _stopCooldownTimer();
    _devBypassedUids.clear();
    try {
      await _authRepository.signOut();
      emit(const AuthUnauthenticated());
    } catch (error) {
      emit(AuthError(ErrorMapper.map(error), previousState: previous));
    }
  }

  Future<void> _onAuthSessionChanged(AuthSessionUser? session) async {
    if (_isAuthOperationInProgress || isClosed) return;
    if (session == null) {
      _stopCooldownTimer();
      emit(const AuthUnauthenticated());
      return;
    }
    await _resolveSession(session);
  }

  Future<void> _resolveSession(AuthSessionUser session) async {
    final previous = _baseState(state);
    try {
      final user = await _authRepository.getUserProfile(session.uid);
      if (isClosed) return;

      if (user == null) {
        _stopCooldownTimer();
        emit(
          AuthError(
            const NotFoundFailure(AppStrings.errorUserNotFound),
            previousState: previous,
          ),
        );
        return;
      }

      _emitResolvedState(session, user);
    } catch (error) {
      if (isClosed) return;
      emit(AuthError(ErrorMapper.map(error), previousState: previous));
    }
  }

  Future<void> _runAuthOperation(Future<void> Function() action) async {
    final previous = _baseState(state);
    _isAuthOperationInProgress = true;
    emit(const AuthLoading());
    try {
      await action();
    } catch (error) {
      emit(AuthError(ErrorMapper.map(error), previousState: previous));
    } finally {
      _isAuthOperationInProgress = false;
    }
  }

  AuthState? _baseState(AuthState current) {
    if (current is AuthError) return current.previousState;
    if (current is AuthLoading) return null;
    return current;
  }

  void _emitResolvedState(
    AuthSessionUser session,
    AppUser user, {
    bool startVerificationCooldown = false,
  }) {
    final isExemptFromVerification = user.role == UserRole.campaignPartner ||
        session.isOAuthUser ||
        (allowDevEmailVerificationBypass &&
            _devBypassedUids.contains(user.uid));

    if (!session.emailVerified && !isExemptFromVerification) {
      if (startVerificationCooldown) {
        _startCooldownTimer(user);
      } else {
        _stopCooldownTimer();
        emit(AuthNeedsEmailVerification(user: user, cooldownSeconds: 0));
      }
      return;
    }

    _stopCooldownTimer();

    if (user.role == UserRole.jobSeeker && user.professions.isEmpty) {
      emit(AuthNeedsProfessionSetup(user: user));
      return;
    }

    _emitAuthenticatedForRole(user);
  }

  void _emitAuthenticatedForRole(
    AppUser user, {
    bool passwordUpdated = false,
  }) {
    switch (user.role) {
      case UserRole.jobSeeker:
        emit(
          AuthAuthenticatedJobSeeker(
            user: user,
            passwordUpdated: passwordUpdated,
          ),
        );
      case UserRole.employer:
        emit(
          AuthAuthenticatedEmployer(
            user: user,
            passwordUpdated: passwordUpdated,
          ),
        );
      case UserRole.campaignPartner:
        emit(
          AuthAuthenticatedCampaignPartner(
            user: user,
            passwordUpdated: passwordUpdated,
          ),
        );
    }
  }

  void _startCooldownTimer(AppUser user) {
    _stopCooldownTimer();

    if (_resendCooldownSeconds <= 0) {
      emit(AuthNeedsEmailVerification(user: user, cooldownSeconds: 0));
      return;
    }

    var remaining = _resendCooldownSeconds;
    emit(AuthNeedsEmailVerification(user: user, cooldownSeconds: remaining));

    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (isClosed) {
        timer.cancel();
        return;
      }

      remaining -= 1;
      if (remaining <= 0) {
        timer.cancel();
        _cooldownTimer = null;
      }

      final current = state;
      if (current is! AuthNeedsEmailVerification) {
        timer.cancel();
        _cooldownTimer = null;
        return;
      }

      emit(
        current.copyWith(
          user: user,
          cooldownSeconds: remaining > 0 ? remaining : 0,
          isEmailNotVerifiedYet: false,
        ),
      );
    });
  }

  void _stopCooldownTimer() {
    _cooldownTimer?.cancel();
    _cooldownTimer = null;
  }

  AuthNeedsEmailVerification? _verificationStateFrom(AuthState current) {
    if (current is AuthNeedsEmailVerification) return current;
    if (current is AuthError &&
        current.previousState is AuthNeedsEmailVerification) {
      return current.previousState as AuthNeedsEmailVerification;
    }
    return null;
  }

  String? _validateFields(List<String?> results) {
    for (final result in results) {
      if (result != null) return result;
    }
    return null;
  }

  @override
  Future<void> close() {
    _stopCooldownTimer();
    _authSubscription?.cancel();
    return super.close();
  }
}
