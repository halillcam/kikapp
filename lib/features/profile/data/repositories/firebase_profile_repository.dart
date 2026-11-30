import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/config/subscription_plans.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/services/mock_payment_service.dart';
import '../../../../core/services/payment_service.dart';
import '../../../../core/utils/validators.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../auth/data/models/user_role.dart';
import '../../../cv/data/models/user_cv.dart';
import 'profile_repository.dart';

/// [ProfileRepository] arayüzünün Cloud Firestore, Firebase Auth ve
/// [PaymentService] (v1'de [MockPaymentService]) kullanan implementasyonu.
///
/// İş arayan profil güncellemelerinde `users/{uid}` + `cvs/{uid}` batch
/// senkronizasyonunu, e-posta değişikliğinde `verifyBeforeUpdateEmail` akışını
/// ve iş veren abonelik aktivasyonunu yürütür.
class FirebaseProfileRepository implements ProfileRepository {
  FirebaseProfileRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? firebaseAuth,
    this._paymentService = const MockPaymentService(),
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _firebaseAuth;
  final PaymentService _paymentService;

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _firestore.collection('users');

  CollectionReference<Map<String, dynamic>> get _cvsRef =>
      _firestore.collection('cvs');

  @override
  Future<AppUser> getUserProfile(String uid) async {
    final doc = await _usersRef.doc(uid).get();
    if (!doc.exists || doc.data() == null) {
      throw const NotFoundFailure(AppStrings.errorUserNotFound);
    }

    var user = AppUser.fromMap(doc.data()!, uid: doc.id);

    // E-posta doğrulama linki onaylandıysa Firestore kaydını günceller.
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
  Future<AppUser> updateJobSeekerInfo({
    required String uid,
    required String fullName,
    String? phone,
  }) async {
    final currentUser = await getUserProfile(uid);
    if (currentUser.role != UserRole.jobSeeker) {
      throw const PermissionFailure(AppStrings.errorPermissionDenied);
    }

    final trimmedName = fullName.trim();
    final trimmedPhone = phone?.trim();
    final normalizedPhone = (trimmedPhone == null || trimmedPhone.isEmpty)
        ? null
        : AppValidators.normalizeTurkishPhone(trimmedPhone);
    final now = DateTime.now();

    final cvDoc = await _cvsRef.doc(uid).get();
    final batch = _firestore.batch();

    batch.update(_usersRef.doc(uid), {
      'fullName': trimmedName,
      'phone': normalizedPhone,
      'updatedAt': now,
    });

    if (cvDoc.exists) {
      final nameParts = UserCv.splitFullName(trimmedName);
      batch.update(_cvsRef.doc(uid), {
        'ad': nameParts.ad,
        'soyad': nameParts.soyad,
        'telefon': normalizedPhone ?? '',
        'updatedAt': now,
      });
    }

    await batch.commit();
    await _syncAuthDisplayNameSafely(uid, trimmedName);

    return currentUser.copyWith(
      fullName: trimmedName,
      phone: normalizedPhone,
      updatedAt: now,
    );
  }

  @override
  Future<AppUser> updateEmployerInfo({
    required String uid,
    required String fullName,
    required String companyTitle,
    required String contactInfo,
  }) async {
    final currentUser = await getUserProfile(uid);
    if (currentUser.role != UserRole.employer) {
      throw const PermissionFailure(AppStrings.errorPermissionDenied);
    }

    final trimmedName = fullName.trim();
    final trimmedCompany = companyTitle.trim();
    final trimmedContact = contactInfo.trim();
    final now = DateTime.now();

    await _usersRef.doc(uid).update({
      'fullName': trimmedName,
      'companyTitle': trimmedCompany,
      'contactInfo': trimmedContact,
      'updatedAt': now,
    });

    await _syncAuthDisplayNameSafely(uid, trimmedName);

    return currentUser.copyWith(
      fullName: trimmedName,
      companyTitle: trimmedCompany,
      contactInfo: trimmedContact,
      updatedAt: now,
    );
  }

  @override
  Future<void> requestEmailChange(String newEmail) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      throw const AuthFailure(
        AppStrings.errorUnauthenticated,
        code: 'unauthenticated',
      );
    }

    await user.verifyBeforeUpdateEmail(newEmail.trim());
  }

  @override
  Future<List<SubscriptionPlan>> getAvailablePlans() {
    return _paymentService.getAvailablePlans();
  }

  @override
  Future<AppUser> activateEmployerSubscription({
    required String uid,
    required SubscriptionPlan plan,
  }) async {
    final currentUser = await getUserProfile(uid);
    if (currentUser.role != UserRole.employer) {
      throw const PermissionFailure(AppStrings.errorPermissionDenied);
    }

    final paymentResult = await _paymentService.purchaseSubscription(
      plan: plan,
      userId: uid,
    );
    if (!paymentResult.isSuccess) {
      throw PaymentFailure(
        paymentResult.message ?? AppStrings.errorPaymentFailed,
      );
    }

    final now = DateTime.now();
    final subscriptionEnd =
        paymentResult.expiresAt ?? now.add(Duration(days: plan.durationDays));

    // TODO(v2-payment): Gerçek Google/Apple ödeme doğrulamasına geçildiğinde
    // abonelik alanları sunucu tarafından yazılacak ve istemci kuralı kapatılacak.
    await _usersRef.doc(uid).update({
      'isSubscribed': true,
      'subscriptionPlan': plan.id,
      'subscriptionEnd': subscriptionEnd,
      'updatedAt': now,
    });

    return currentUser.copyWith(
      isSubscribed: true,
      subscriptionPlan: plan.id,
      subscriptionEnd: subscriptionEnd,
      updatedAt: now,
    );
  }

  Future<void> _syncAuthDisplayNameSafely(String uid, String fullName) async {
    final authUser = _firebaseAuth.currentUser;
    if (authUser == null || authUser.uid != uid || fullName.isEmpty) return;
    try {
      await authUser.updateDisplayName(fullName);
    } catch (_) {
      // DisplayName senkronu ikincildir.
    }
  }
}
