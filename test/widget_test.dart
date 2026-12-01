import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kikapp/core/config/fallback_professions.dart';
import 'package:kikapp/core/constants/strings.dart';
import 'package:kikapp/core/utils/date_formatter.dart';
import 'package:kikapp/core/utils/validators.dart';
import 'package:kikapp/main.dart';

import 'helpers/fake_repositories.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('KikApp routes unauthenticated users to LoginPage', (
    tester,
  ) async {
    await tester.pumpWidget(
      KikApp(dependencies: createFakeAppDependencies()),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.loginHeading), findsOneWidget);
    expect(find.text(AppStrings.loginTitle), findsOneWidget);
  });

  group('AppValidators', () {
    test('validates Turkish mobile phone numbers', () {
      expect(AppValidators.validateTurkishPhone('0532 123 45 67'), isNull);
      expect(AppValidators.validateTurkishPhone('05321234567'), isNull);
      expect(AppValidators.validateTurkishPhone('+90 532 123 45 67'), isNull);
      expect(AppValidators.validateTurkishPhone('0212 123 45 67'), isNotNull);
      expect(AppValidators.validateTurkishPhone('0532123'), isNotNull);
    });

    test('validates full name with at least two words', () {
      expect(AppValidators.validateFullName('Ahmet Yılmaz'), isNull);
      expect(AppValidators.validateFullName('Çağla Şimşek Kaya'), isNull);
      expect(AppValidators.validateFullName('Ahmet'), isNotNull);
      expect(AppValidators.validateFullName('A B'), isNotNull);
    });

    test('validates discount percent between 1 and 100', () {
      expect(AppValidators.validateDiscountPercent('1'), isNull);
      expect(AppValidators.validateDiscountPercent('100'), isNull);
      expect(AppValidators.validateDiscountPercent('0'), isNotNull);
      expect(AppValidators.validateDiscountPercent('101'), isNotNull);
      expect(AppValidators.validateDiscountPercent('10.5'), isNotNull);
    });

    test('validates campaign end date within 30 days', () {
      final now = DateTime(2026, 11, 29, 12, 0);
      expect(
        AppValidators.validateCampaignEndDate(
          now.add(const Duration(days: 1)),
          now: now,
        ),
        isNull,
      );
      expect(
        AppValidators.validateCampaignEndDate(
          now.add(const Duration(days: 30)),
          now: now,
        ),
        isNull,
      );
      expect(
        AppValidators.validateCampaignEndDate(now, now: now),
        isNotNull,
      );
      expect(
        AppValidators.validateCampaignEndDate(
          now.add(const Duration(days: 31)),
          now: now,
        ),
        isNotNull,
      );
    });
  });

  test('AppDateFormatter formats UTC month key for campaignQuota', () {
    expect(
      AppDateFormatter.formatUtcMonthKey(DateTime.utc(2026, 3, 15)),
      '202603',
    );
  });

  test('FallbackProfessions matches firebase/seed/professions.json', () {
    final seedFile = File('firebase/seed/professions.json');
    expect(seedFile.existsSync(), isTrue);
    final seedJson = jsonDecode(seedFile.readAsStringSync());
    expect(FallbackProfessions.toDocumentMap(), equals(seedJson));
  });
}
