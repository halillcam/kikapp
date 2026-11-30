import 'package:flutter_test/flutter_test.dart';
import 'package:kikapp/core/constants/strings.dart';
import 'package:kikapp/features/auth/data/models/app_user.dart';
import 'package:kikapp/features/auth/data/models/listing_consent.dart';
import 'package:kikapp/features/auth/data/models/user_role.dart';

class _FakeTimestamp {
  const _FakeTimestamp(this._date);
  final DateTime _date;
  DateTime toDate() => _date;
}

void main() {
  group('UserRole', () {
    test('maps Firestore role strings and self-registration rules', () {
      expect(UserRole.fromValue('jobSeeker'), UserRole.jobSeeker);
      expect(UserRole.fromValue('employer'), UserRole.employer);
      expect(UserRole.fromValue('campaignPartner'), UserRole.campaignPartner);

      expect(UserRole.jobSeeker.isSelfRegistrable, isTrue);
      expect(UserRole.employer.isSelfRegistrable, isTrue);
      expect(UserRole.campaignPartner.isSelfRegistrable, isFalse);

      expect(UserRole.tryFromValue('unknown'), isNull);
      expect(
        () => UserRole.fromValue('invalid'),
        throwsFormatException,
      );
    });
  });

  group('ListingConsent', () {
    test('serializes and parses accepted, acceptedAt and version', () {
      final now = DateTime.utc(2026, 11, 30, 12, 0);
      final consent = ListingConsent(
        accepted: true,
        acceptedAt: now,
        version: 'v1.0-mvp',
      );

      final map = consent.toMap();
      expect(map['accepted'], isTrue);
      expect(map['acceptedAt'], now);
      expect(map['version'], 'v1.0-mvp');

      final parsed = ListingConsent.fromMap({
        'accepted': true,
        'acceptedAt': _FakeTimestamp(now),
        'version': '',
      });
      expect(parsed.accepted, isTrue);
      expect(parsed.acceptedAt, now);
      expect(parsed.version, AppStrings.consentListingVersion);
    });
  });

  group('AppUser', () {
    test('round-trips jobSeeker fields cleanly', () {
      final created = DateTime.utc(2026, 11, 1);
      final updated = DateTime.utc(2026, 11, 2);
      final consentAt = DateTime.utc(2026, 11, 1, 9, 30);

      final user = AppUser(
        uid: 'u1',
        role: UserRole.jobSeeker,
        fullName: 'Ayşe Demir',
        email: 'ayse@example.com',
        phone: '05321234567',
        professions: const ['yazilim_gelistirici'],
        subProfessions: const ['yazilim_gelistirici.mobil'],
        interestKeys: const ['yazilim_gelistirici.mobil'],
        consentListing: ListingConsent(
          accepted: true,
          acceptedAt: consentAt,
          version: AppStrings.consentListingVersion,
        ),
        campaignsSeenAt: updated,
        notificationsEnabled: false,
        createdAt: created,
        updatedAt: updated,
      );

      final map = user.toMap();
      final decoded = AppUser.fromMap(map, uid: 'u1');

      expect(decoded, equals(user));
      expect(decoded.isJobSeeker, isTrue);
      expect(decoded.hasProfessions, isTrue);
      expect(decoded.hasPhone, isTrue);
      expect(decoded.hasFullName, isTrue);
      expect(decoded.hasListingConsent, isTrue);
      expect(decoded.notificationsEnabled, isFalse);
    });

    test('round-trips employer and campaignPartner fields cleanly', () {
      final futureEnd = DateTime.now().add(const Duration(days: 30));
      final employer = AppUser(
        uid: 'emp1',
        role: UserRole.employer,
        fullName: 'Mehmet Kaya',
        email: 'mehmet@firma.com',
        companyTitle: 'Kaya İnşaat A.Ş.',
        contactInfo: '05331112233',
        isSubscribed: true,
        subscriptionPlan: 'kik_employer_pro_monthly',
        subscriptionEnd: futureEnd,
      );

      final decodedEmployer = AppUser.fromMap(employer.toMap());
      expect(decodedEmployer.isEmployer, isTrue);
      expect(decodedEmployer.hasActiveSubscription, isTrue);
      expect(decodedEmployer.companyTitle, 'Kaya İnşaat A.Ş.');

      const partner = AppUser(
        uid: 'cp1',
        role: UserRole.campaignPartner,
        email: 'partner@tatlipark.com',
        companyName: 'Tatlı Park',
      );
      final decodedPartner = AppUser.fromMap(partner.toMap());
      expect(decodedPartner.isCampaignPartner, isTrue);
      expect(decodedPartner.companyName, 'Tatlı Park');
    });
  });
}
