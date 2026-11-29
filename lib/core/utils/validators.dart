import '../constants/strings.dart';

/// KİK App form ve alan doğrulama yardımcıları.
/// Tüm validator metotları geçerli durumda `null`, hatalı durumda Türkçe mesaj döner.
abstract final class AppValidators {
  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$',
  );

  // Türkiye cep telefonu: 05XX XXX XX XX (11 rakam, 05 ile başlar)
  static final RegExp _turkishPhoneRegex = RegExp(r'^05[0-9]{9}$');

  // Türkçe harfler dahil kelime kontrolü
  static final RegExp _wordLetterRegex = RegExp(
    r'^[A-Za-zÇçĞğİıÖöŞşÜü]{2,}$',
  );

  static const int minPasswordLength = 6;
  static const int minDiscountPercent = 1;
  static const int maxDiscountPercent = 100;
  static const int maxCampaignDays = 30;
  static const int maxReportNoteLength = 300;

  /// Boşluk, tire ve parantezleri temizleyip Türkiye cep telefonunu `05XXXXXXXXX`
  /// biçimine normalize eder (`+90` veya `90` öneki varsa `0` ile değiştirir).
  static String normalizeTurkishPhone(String input) {
    final digitsOnly = input.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.length == 12 && digitsOnly.startsWith('905')) {
      return '0${digitsOnly.substring(2)}';
    }
    if (digitsOnly.length == 10 && digitsOnly.startsWith('5')) {
      return '0$digitsOnly';
    }
    return digitsOnly;
  }

  /// Zorunlu metin alanı doğrulaması.
  static String? validateRequired(String? value, {String? fieldName}) {
    if (value == null || value.trim().isEmpty) {
      if (fieldName != null && fieldName.trim().isNotEmpty) {
        return AppStrings.validationFieldRequired(fieldName);
      }
      return AppStrings.validationRequired;
    }
    return null;
  }

  /// Türkiye cep telefonu doğrulaması (`05XX XXX XX XX`).
  static String? validateTurkishPhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return AppStrings.validationFieldRequired(AppStrings.phoneLabel);
    }
    final normalized = normalizeTurkishPhone(value);
    if (!_turkishPhoneRegex.hasMatch(normalized)) {
      return AppStrings.validationInvalidTurkishPhone;
    }
    return null;
  }

  /// Ad soyad doğrulaması: en az 2 kelime, her kelime en az 2 harf.
  static String? validateFullName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return AppStrings.validationFieldRequired(AppStrings.fullNameLabel);
    }
    final words = value
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();

    if (words.length < 2) {
      return AppStrings.validationFullNameMinTwoWords;
    }

    for (final word in words) {
      if (!_wordLetterRegex.hasMatch(word)) {
        return AppStrings.validationFullNameMinTwoWords;
      }
    }
    return null;
  }

  /// E-posta doğrulaması.
  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return AppStrings.validationFieldRequired(AppStrings.emailLabel);
    }
    if (!_emailRegex.hasMatch(value.trim())) {
      return AppStrings.validationInvalidEmail;
    }
    return null;
  }

  /// Şifre doğrulaması (en az 6 karakter).
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return AppStrings.validationFieldRequired(AppStrings.passwordLabel);
    }
    if (value.length < minPasswordLength) {
      return AppStrings.validationPasswordTooShort;
    }
    return null;
  }

  /// Şifre tekrar doğrulaması.
  static String? validatePasswordConfirm(String? value, String password) {
    if (value == null || value.isEmpty) {
      return AppStrings.validationFieldRequired(
        AppStrings.passwordConfirmLabel,
      );
    }
    if (value != password) {
      return AppStrings.validationPasswordMismatch;
    }
    return null;
  }

  /// Kampanya indirim oranı doğrulaması (1-100 arası tam sayı).
  static String? validateDiscountPercent(String? value) {
    if (value == null || value.trim().isEmpty) {
      return AppStrings.validationFieldRequired(
        AppStrings.campaignDiscountLabel,
      );
    }
    final parsed = int.tryParse(value.trim());
    if (parsed == null ||
        parsed < minDiscountPercent ||
        parsed > maxDiscountPercent) {
      return AppStrings.validationInvalidDiscount;
    }
    return null;
  }

  /// Kampanya bitiş tarihi doğrulaması: şimdiden sonra ve en fazla +30 gün.
  static String? validateCampaignEndDate(DateTime? value, {DateTime? now}) {
    if (value == null) {
      return AppStrings.validationEndDateRequired;
    }
    final reference = now ?? DateTime.now();
    if (!value.isAfter(reference)) {
      return AppStrings.validationEndDateMustBeFuture;
    }
    final maxAllowed = reference.add(const Duration(days: maxCampaignDays));
    if (value.isAfter(maxAllowed)) {
      return AppStrings.validationEndDateMax30Days;
    }
    return null;
  }

  /// Şikayet açıklama alanı doğrulaması (isteğe bağlı, en fazla 300 karakter).
  static String? validateReportNote(String? value) {
    if (value == null || value.isEmpty) return null;
    if (value.trim().length > maxReportNoteLength) {
      return AppStrings.validationReportNoteTooLong;
    }
    return null;
  }

  /// Pozitif sayı doğrulaması (günlük bütçe vb. için).
  static String? validatePositiveNumber(String? value, {String? fieldName}) {
    final requiredError = validateRequired(value, fieldName: fieldName);
    if (requiredError != null) return requiredError;
    final cleaned = value!.trim().replaceAll(',', '.');
    final parsed = num.tryParse(cleaned);
    if (parsed == null || parsed <= 0) {
      return AppStrings.validationInvalidNumber;
    }
    return null;
  }
}
