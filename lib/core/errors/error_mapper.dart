import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

import '../constants/strings.dart';
import 'failures.dart';

/// Firebase Auth, Cloud Firestore ve sistem hatalarını Türkçe [Failure]
/// nesnelerine çevirir.
abstract final class ErrorMapper {
  static Failure map(Object error) {
    if (error is Failure) return error;

    if (error is FirebaseAuthException) {
      return _mapAuthException(error);
    }

    if (error is FirebaseException) {
      return _mapFirestoreException(error);
    }

    if (error is TimeoutException) {
      return const NetworkFailure(
        AppStrings.errorTimeout,
        code: 'timeout',
      );
    }

    if (error is FormatException) {
      return const ValidationFailure(
        AppStrings.errorGeneric,
        code: 'format-exception',
      );
    }

    return const UnknownFailure(AppStrings.errorGeneric);
  }

  static Failure _mapAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return AuthFailure(AppStrings.errorInvalidEmail, code: e.code);
      case 'user-disabled':
        return AuthFailure(AppStrings.errorUserDisabled, code: e.code);
      case 'user-not-found':
        return AuthFailure(AppStrings.errorUserNotFound, code: e.code);
      case 'wrong-password':
      case 'invalid-credential':
      case 'invalid-login-credentials':
        return AuthFailure(AppStrings.errorWrongPassword, code: e.code);
      case 'email-already-in-use':
      case 'account-exists-with-different-credential':
      case 'credential-already-in-use':
        return AuthFailure(AppStrings.errorEmailAlreadyInUse, code: e.code);
      case 'weak-password':
        return AuthFailure(AppStrings.errorWeakPassword, code: e.code);
      case 'too-many-requests':
        return AuthFailure(AppStrings.errorTooManyRequests, code: e.code);
      case 'requires-recent-login':
        return AuthFailure(AppStrings.errorRequiresRecentLogin, code: e.code);
      case 'network-request-failed':
        return NetworkFailure(AppStrings.errorNetwork, code: e.code);
      case 'operation-not-allowed':
        return PermissionFailure(
          AppStrings.errorPermissionDenied,
          code: e.code,
        );
      case 'popup-closed-by-user':
      case 'cancelled':
      case 'canceled':
        return AuthFailure(AppStrings.errorOperationCancelled, code: e.code);
      default:
        return AuthFailure(AppStrings.errorGeneric, code: e.code);
    }
  }

  static Failure _mapFirestoreException(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return PermissionFailure(
          AppStrings.errorPermissionDenied,
          code: e.code,
        );
      case 'unauthenticated':
        return AuthFailure(AppStrings.errorUnauthenticated, code: e.code);
      case 'not-found':
        return NotFoundFailure(AppStrings.errorNotFound, code: e.code);
      case 'already-exists':
        return FirestoreFailure(AppStrings.errorAlreadyExists, code: e.code);
      case 'resource-exhausted':
        return QuotaFailure(AppStrings.errorQuotaExceeded, code: e.code);
      case 'unavailable':
        return NetworkFailure(AppStrings.errorNetwork, code: e.code);
      case 'deadline-exceeded':
        return NetworkFailure(AppStrings.errorTimeout, code: e.code);
      case 'cancelled':
      case 'aborted':
        return FirestoreFailure(
          AppStrings.errorOperationCancelled,
          code: e.code,
        );
      case 'invalid-argument':
      case 'failed-precondition':
      case 'out-of-range':
        return ValidationFailure(AppStrings.errorGeneric, code: e.code);
      default:
        return FirestoreFailure(AppStrings.errorGeneric, code: e.code);
    }
  }
}
