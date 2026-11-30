import 'package:flutter_test/flutter_test.dart';
import 'package:kikapp/core/config/subscription_plans.dart';
import 'package:kikapp/core/constants/strings.dart';
import 'package:kikapp/core/errors/failures.dart';
import 'package:kikapp/core/services/mock_payment_service.dart';
import 'package:kikapp/core/services/payment_service.dart';
import 'package:kikapp/core/utils/validators.dart';
import 'package:kikapp/features/auth/data/models/app_user.dart';
import 'package:kikapp/features/auth/data/models/listing_consent.dart';
import 'package:kikapp/features/auth/data/models/user_role.dart';
import 'package:kikapp/features/cv/data/models/user_cv.dart';
import 'package:kikapp/features/profile/cubit/profile_cubit.dart';
import 'package:kikapp/features/profile/cubit/profile_state.dart';
import 'package:kikapp/features/profile/data/repositories/profile_repository.dart';
import 'package:kikapp/features/settings/cubit/settings_cubit.dart';
import 'package:kikapp/features/settings/cubit/settings_state.dart';
import 'package:kikapp/features/settings/data/models/app_settings.dart';
import 'package:kikapp/features/settings/data/repositories/settings_repository.dart';

class _FailingPaymentService implements PaymentService {
  @override
  Future<List<SubscriptionPlan>> getAvailablePlans() async =>
      SubscriptionPlans.all;

  @override
  Future<PaymentResult> purchaseSubscription({
    required SubscriptionPlan plan,
    required String userId,
  }) async {
    return PaymentResult(
      status: PaymentStatus.failed,
      planId: plan.id,
      message: AppStrings.errorPaymentFailed,
    );
  }

  @override
  Future<PaymentResult?> restorePurchases({required String userId}) async =>
      null;
}

class _FakeProfileRepository implements ProfileRepository {
  _FakeProfileRepository({PaymentService? paymentService})
      : _paymentService = paymentService ??
            const MockPaymentService(simulatedDelay: Duration.zero);

  final PaymentService _paymentService;
  final Map<String, AppUser> users = {};
  final Map<String, UserCv> cvs = {};
  String? lastPendingEmail;
  int batchSyncCalls = 0;

  @override
  Future<AppUser> getUserProfile(String uid) async {
    final user = users[uid];
    if (user == null) {
      throw const NotFoundFailure(AppStrings.errorUserNotFound);
    }
    return user;
  }

  @override
  Future<AppUser> updateJobSeekerInfo({
    required String uid,
    required String fullName,
    String? phone,
  }) async {
    final user = await getUserProfile(uid);
    final normalizedPhone = (phone == null || phone.trim().isEmpty)
        ? null
        : AppValidators.normalizeTurkishPhone(phone);
    final updated = user.copyWith(
      fullName: fullName.trim(),
      phone: normalizedPhone,
      updatedAt: DateTime.now(),
    );
    users[uid] = updated;

    final existingCv = cvs[uid];
    if (existingCv != null) {
      final parts = UserCv.splitFullName(fullName);
      cvs[uid] = existingCv.copyWith(
        ad: parts.ad,
        soyad: parts.soyad,
        telefon: normalizedPhone ?? '',
      );
      batchSyncCalls += 1;
    }
    return updated;
  }

  @override
  Future<AppUser> updateEmployerInfo({
    required String uid,
    required String fullName,
    required String companyTitle,
    required String contactInfo,
  }) async {
    final user = await getUserProfile(uid);
    final updated = user.copyWith(
      fullName: fullName.trim(),
      companyTitle: companyTitle.trim(),
      contactInfo: contactInfo.trim(),
      updatedAt: DateTime.now(),
    );
    users[uid] = updated;
    return updated;
  }

  @override
  Future<void> requestEmailChange(String newEmail) async {
    lastPendingEmail = newEmail.trim();
  }

  @override
  Future<List<SubscriptionPlan>> getAvailablePlans() =>
      _paymentService.getAvailablePlans();

  @override
  Future<AppUser> activateEmployerSubscription({
    required String uid,
    required SubscriptionPlan plan,
  }) async {
    final user = await getUserProfile(uid);
    if (user.role != UserRole.employer) {
      throw const PermissionFailure(AppStrings.errorPermissionDenied);
    }

    final result = await _paymentService.purchaseSubscription(
      plan: plan,
      userId: uid,
    );
    if (!result.isSuccess) {
      throw PaymentFailure(result.message ?? AppStrings.errorPaymentFailed);
    }

    final updated = user.copyWith(
      isSubscribed: true,
      subscriptionPlan: plan.id,
      subscriptionEnd:
          result.expiresAt ?? DateTime.now().add(Duration(days: plan.durationDays)),
      updatedAt: DateTime.now(),
    );
    users[uid] = updated;
    return updated;
  }
}

class _FakeSettingsRepository implements SettingsRepository {
  _FakeSettingsRepository(this.settings);

  AppSettings settings;
  int signOutCalls = 0;

  @override
  Future<AppSettings> loadSettings(String uid) async => settings;

  @override
  Future<bool> setNotificationsEnabled({
    required String uid,
    required bool enabled,
  }) async {
    settings = settings.copyWith(notificationsEnabled: enabled);
    return enabled;
  }

  @override
  Future<ListingConsent> updateListingConsent({
    required String uid,
    required bool accepted,
  }) async {
    final updated = ListingConsent(
      accepted: accepted,
      acceptedAt: DateTime.now(),
      version: AppStrings.consentListingVersion,
    );
    settings = settings.copyWith(consentListing: updated);
    return updated;
  }

  @override
  Future<void> signOut() async {
    signOutCalls += 1;
  }
}

void main() {
  group('ProfileCubit', () {
    test('updates jobSeeker profile and syncs existing CV in batch', () async {
      final repo = _FakeProfileRepository();
      repo.users['js1'] = const AppUser(
        uid: 'js1',
        role: UserRole.jobSeeker,
        fullName: 'Ali Kaya',
        email: 'ali@example.com',
        phone: null,
      );
      repo.cvs['js1'] = const UserCv(
        uid: 'js1',
        ad: 'Ali',
        soyad: 'Kaya',
        telefon: '',
        mail: 'ali@example.com',
      );

      final cubit = ProfileCubit(profileRepository: repo);
      await cubit.loadProfile('js1');

      final ok = await cubit.updateJobSeekerInfo(
        uid: 'js1',
        fullName: 'Ali Veli Kaya',
        phone: '+90 532 444 55 66',
      );

      expect(ok, isTrue);
      final loaded = cubit.state as ProfileLoaded;
      expect(loaded.actionSuccess, ProfileActionSuccess.infoUpdated);
      expect(loaded.user.fullName, 'Ali Veli Kaya');
      expect(loaded.user.phone, '05324445566');
      expect(repo.batchSyncCalls, 1);
      expect(repo.cvs['js1']?.ad, 'Ali Veli');
      expect(repo.cvs['js1']?.soyad, 'Kaya');
      expect(repo.cvs['js1']?.telefon, '05324445566');

      await cubit.close();
    });

    test('keeps email unchanged until verifyBeforeUpdateEmail confirmation',
        () async {
      final repo = _FakeProfileRepository();
      repo.users['js1'] = const AppUser(
        uid: 'js1',
        role: UserRole.jobSeeker,
        fullName: 'Ali Kaya',
        email: 'eski@example.com',
      );

      final cubit = ProfileCubit(profileRepository: repo);
      await cubit.loadProfile('js1');

      final ok = await cubit.requestEmailChange('yeni@example.com');
      expect(ok, isTrue);

      final loaded = cubit.state as ProfileLoaded;
      expect(loaded.actionSuccess, ProfileActionSuccess.emailVerificationSent);
      expect(loaded.user.email, 'eski@example.com');
      expect(repo.lastPendingEmail, 'yeni@example.com');

      await cubit.close();
    });

    test('activates employer subscription via MockPaymentService and handles payment failure',
        () async {
      final repo = _FakeProfileRepository();
      repo.users['emp1'] = const AppUser(
        uid: 'emp1',
        role: UserRole.employer,
        fullName: 'Ahmet Yıldız',
        email: 'ahmet@firma.com',
        companyTitle: 'Yıldız A.Ş.',
        contactInfo: '05331234567',
        isSubscribed: false,
      );

      final cubit = ProfileCubit(profileRepository: repo);
      await cubit.loadProfile('emp1');

      final ok = await cubit.purchaseSubscription(
        uid: 'emp1',
        plan: SubscriptionPlans.proMonthly,
      );
      expect(ok, isTrue);

      final loaded = cubit.state as ProfileLoaded;
      expect(loaded.actionSuccess, ProfileActionSuccess.subscriptionActivated);
      expect(loaded.user.isSubscribed, isTrue);
      expect(loaded.user.subscriptionPlan, SubscriptionPlans.proMonthly.id);
      expect(loaded.user.subscriptionEnd, isNotNull);
      await cubit.close();

      // Başarısız ödeme testi
      final failingRepo = _FakeProfileRepository(
        paymentService: _FailingPaymentService(),
      );
      failingRepo.users['emp1'] = repo.users['emp1']!.copyWith(
        isSubscribed: false,
        subscriptionPlan: null,
        subscriptionEnd: null,
      );
      final failingCubit = ProfileCubit(profileRepository: failingRepo);
      await failingCubit.loadProfile('emp1');

      final failedOk = await failingCubit.purchaseSubscription(
        uid: 'emp1',
        plan: SubscriptionPlans.starterMonthly,
      );
      expect(failedOk, isFalse);
      expect((failingCubit.state as ProfileLoaded).failure, isA<PaymentFailure>());
      await failingCubit.close();
    });

    test('blocks subscription purchase for jobSeeker', () async {
      final repo = _FakeProfileRepository();
      repo.users['js1'] = const AppUser(
        uid: 'js1',
        role: UserRole.jobSeeker,
        fullName: 'Ali Kaya',
        email: 'ali@example.com',
      );
      final cubit = ProfileCubit(profileRepository: repo);
      await cubit.loadProfile('js1');

      final ok = await cubit.purchaseSubscription(
        uid: 'js1',
        plan: SubscriptionPlans.starterMonthly,
      );
      expect(ok, isFalse);
      expect((cubit.state as ProfileLoaded).failure, isA<PermissionFailure>());
      await cubit.close();
    });
  });

  group('SettingsCubit', () {
    test('toggles notifications, updates consentListing timestamp/version and signs out',
        () async {
      final initialConsentTime = DateTime.utc(2026, 11, 1);
      final repo = _FakeSettingsRepository(
        AppSettings(
          uid: 'js1',
          role: UserRole.jobSeeker,
          notificationsEnabled: true,
          consentListing: ListingConsent(
            accepted: true,
            acceptedAt: initialConsentTime,
            version: 'v0.9',
          ),
        ),
      );
      final cubit = SettingsCubit(settingsRepository: repo);
      await cubit.loadSettings('js1');

      var loaded = cubit.state as SettingsLoaded;
      expect(loaded.canManageListingConsent, isTrue);
      expect(loaded.isListingVisible, isTrue);

      await cubit.toggleNotifications(false);
      loaded = cubit.state as SettingsLoaded;
      expect(loaded.notificationsEnabled, isFalse);

      await cubit.toggleListingConsent(false);
      loaded = cubit.state as SettingsLoaded;
      expect(loaded.isListingVisible, isFalse);
      expect(loaded.settings.consentListing?.version, AppStrings.consentListingVersion);
      expect(
        loaded.settings.consentListing!.acceptedAt!.isAfter(initialConsentTime),
        isTrue,
      );

      await cubit.toggleListingConsent(true);
      loaded = cubit.state as SettingsLoaded;
      expect(loaded.isListingVisible, isTrue);

      await cubit.signOut();
      loaded = cubit.state as SettingsLoaded;
      expect(loaded.isSignedOut, isTrue);
      expect(repo.signOutCalls, 1);

      await cubit.close();
    });

    test('denies listing consent toggle for employer role', () async {
      final repo = _FakeSettingsRepository(
        const AppSettings(
          uid: 'emp1',
          role: UserRole.employer,
          notificationsEnabled: true,
        ),
      );
      final cubit = SettingsCubit(settingsRepository: repo);
      await cubit.loadSettings('emp1');

      final ok = await cubit.toggleListingConsent(true);
      expect(ok, isFalse);
      final loaded = cubit.state as SettingsLoaded;
      expect(loaded.canManageListingConsent, isFalse);
      expect(loaded.failure, isA<PermissionFailure>());

      await cubit.close();
    });
  });
}
