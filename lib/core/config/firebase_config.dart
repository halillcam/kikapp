import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'app_env.dart';

/// Firebase başlatma ve bulut proje bağlantı merkezi.
///
/// Müşteri Firebase projesine geçişte tek düzenlenecek nokta burasıdır:
/// 1. Yeni `google-services.json` ve `GoogleService-Info.plist` eklenir.
/// 2. `.env` veya `--dart-define-from-file=.env` ile proje anahtarları verilir.
/// 3. `firebase/firestore.rules`, `firebase/firestore.indexes.json` ve `config/professions` deploy edilir.
abstract final class FirebaseConfig {
  static bool _isInitialized = false;

  static bool get isInitialized => _isInitialized;

  /// Firebase Core'u başlatır ve Auth dilini Türkçe (`tr`) olarak ayarlar.
  static Future<void> initialize({FirebaseOptions? options}) async {
    if (_isInitialized) return;

    final resolvedOptions = options ?? _buildOptionsFromEnv();

    if (Firebase.apps.isEmpty) {
      if (resolvedOptions != null) {
        await Firebase.initializeApp(options: resolvedOptions);
      } else {
        await Firebase.initializeApp();
      }
    }

    // Teknik doküman 12.A: Auth e-postaları (doğrulama, şifre sıfırlama) Türkçe gider.
    await FirebaseAuth.instance.setLanguageCode('tr');

    _isInitialized = true;
  }

  /// `.env` / `--dart-define` değerleri doluysa platforma uygun [FirebaseOptions]
  /// döndürür; aksi halde `null` döner ve native `google-services.json` /
  /// `GoogleService-Info.plist` dosyaları kullanılır.
  static FirebaseOptions? _buildOptionsFromEnv() {
    if (!AppEnv.hasPlatformFirebaseConfig) {
      return null;
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      return FirebaseOptions(
        apiKey: AppEnv.firebaseAndroidApiKey,
        appId: AppEnv.firebaseAndroidAppId,
        messagingSenderId: AppEnv.firebaseAndroidMessagingSenderId,
        projectId: AppEnv.firebaseProjectId,
      );
    }

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return FirebaseOptions(
        apiKey: AppEnv.firebaseIosApiKey,
        appId: AppEnv.firebaseIosAppId,
        messagingSenderId: AppEnv.firebaseIosMessagingSenderId,
        projectId: AppEnv.firebaseProjectId,
        iosBundleId: AppEnv.firebaseIosBundleId.isEmpty
            ? null
            : AppEnv.firebaseIosBundleId,
      );
    }

    return null;
  }
}
