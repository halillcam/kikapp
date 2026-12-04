import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Uygulama ortam değişkenlerini (.env ve --dart-define) tek merkezden okur.
/// Öncelik sırası: `--dart-define` > `.env` > varsayılan değerler.
abstract final class AppEnv {
  static bool _isLoaded = false;
  static bool _hasDotenvFile = false;

  static const String _defineAppEnv = String.fromEnvironment('APP_ENV');
  static const String _defineRequireEmailVerification =
      String.fromEnvironment('REQUIRE_EMAIL_VERIFICATION');
  static const String _defineProjectId =
      String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const String _defineAndroidApiKey =
      String.fromEnvironment('FIREBASE_ANDROID_API_KEY');
  static const String _defineAndroidAppId =
      String.fromEnvironment('FIREBASE_ANDROID_APP_ID');
  static const String _defineAndroidSenderId =
      String.fromEnvironment('FIREBASE_ANDROID_MESSAGING_SENDER_ID');
  static const String _defineIosApiKey =
      String.fromEnvironment('FIREBASE_IOS_API_KEY');
  static const String _defineIosAppId =
      String.fromEnvironment('FIREBASE_IOS_APP_ID');
  static const String _defineIosSenderId =
      String.fromEnvironment('FIREBASE_IOS_MESSAGING_SENDER_ID');
  static const String _defineIosBundleId =
      String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID');

  /// `.env` dosyasını yükler; yoksa `.env.example` varsayılanlarına düşer.
  static Future<void> load({String fileName = '.env'}) async {
    if (_isLoaded) return;

    try {
      await dotenv.load(fileName: fileName);
      _hasDotenvFile = true;
      _isLoaded = true;
      return;
    } catch (_) {
      // Yerel .env henüz oluşturulmamışsa şablon dosyaya düş.
    }

    try {
      await dotenv.load(fileName: '.env.example');
      _hasDotenvFile = true;
    } catch (_) {
      _hasDotenvFile = false;
    } finally {
      _isLoaded = true;
    }
  }

  static String _read(String key, String defineValue, {String fallback = ''}) {
    if (defineValue.isNotEmpty) return defineValue.trim();
    if (!_hasDotenvFile) return fallback;
    final raw = dotenv.maybeGet(key);
    if (raw == null || raw.trim().isEmpty) return fallback;
    return raw.trim();
  }

  static String get appEnv =>
      _read('APP_ENV', _defineAppEnv, fallback: 'prod').toLowerCase();

  static bool get isDev => appEnv == 'dev';
  static bool get isProd => appEnv == 'prod';

  /// MVP demo sürümünde e-posta doğrulama zorunluluğunu yönetir.
  // TODO(release): Canlı müşteri yayınında varsayılanı true yap.
  static bool get requireEmailVerification {
    final value = _read(
      'REQUIRE_EMAIL_VERIFICATION',
      _defineRequireEmailVerification,
      fallback: 'false',
    ).toLowerCase();
    return value == 'true' || value == '1';
  }

  static String get firebaseProjectId =>
      _read('FIREBASE_PROJECT_ID', _defineProjectId);

  static String get firebaseAndroidApiKey =>
      _read('FIREBASE_ANDROID_API_KEY', _defineAndroidApiKey);

  static String get firebaseAndroidAppId =>
      _read('FIREBASE_ANDROID_APP_ID', _defineAndroidAppId);

  static String get firebaseAndroidMessagingSenderId =>
      _read('FIREBASE_ANDROID_MESSAGING_SENDER_ID', _defineAndroidSenderId);

  static String get firebaseIosApiKey =>
      _read('FIREBASE_IOS_API_KEY', _defineIosApiKey);

  static String get firebaseIosAppId =>
      _read('FIREBASE_IOS_APP_ID', _defineIosAppId);

  static String get firebaseIosMessagingSenderId =>
      _read('FIREBASE_IOS_MESSAGING_SENDER_ID', _defineIosSenderId);

  static String get firebaseIosBundleId =>
      _read('FIREBASE_IOS_BUNDLE_ID', _defineIosBundleId);

  /// Mevcut platform için `.env` veya `--dart-define` üzerinde eksiksiz
  /// FirebaseOptions tanımlı mı?
  static bool get hasPlatformFirebaseConfig {
    if (firebaseProjectId.isEmpty) return false;
    if (defaultTargetPlatform == TargetPlatform.android) {
      return firebaseAndroidApiKey.isNotEmpty &&
          firebaseAndroidAppId.isNotEmpty &&
          firebaseAndroidMessagingSenderId.isNotEmpty;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return firebaseIosApiKey.isNotEmpty &&
          firebaseIosAppId.isNotEmpty &&
          firebaseIosMessagingSenderId.isNotEmpty;
    }
    return false;
  }
}
