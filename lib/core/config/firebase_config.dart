import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'app_env.dart';

/// Firebase başlatma ve Local Emulator bağlantı merkezi.
///
/// Müşteri Firebase projesine geçişte tek düzenlenecek nokta burasıdır:
/// 1. Yeni `google-services.json` ve `GoogleService-Info.plist` eklenir.
/// 2. `.env` veya `flutterfire configure` ile üretilen `firebase_options.dart` güncellenir.
/// 3. `firebase/firestore.rules`, `firebase/firestore.indexes.json` ve `config/professions` deploy edilir.
abstract final class FirebaseConfig {
  static bool _isInitialized = false;

  static bool get isInitialized => _isInitialized;

  /// Firebase Core'u başlatır, Auth dilini `tr` yapar ve gerekirse emülatöre bağlar.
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

    if (AppEnv.useFirebaseEmulator) {
      await _connectEmulators();
    }

    _isInitialized = true;
  }

  static Future<void> _connectEmulators() async {
    final host = _resolveEmulatorHost(AppEnv.firebaseEmulatorHost);
    final authPort = AppEnv.firebaseAuthEmulatorPort;
    final firestorePort = AppEnv.firebaseFirestoreEmulatorPort;

    await FirebaseAuth.instance.useAuthEmulator(host, authPort);
    FirebaseFirestore.instance.useFirestoreEmulator(host, firestorePort);
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: false,
      sslEnabled: false,
    );
  }

  /// Android emülatöründe `localhost` yerine host makine IP'si (`10.0.2.2`) kullanılır.
  static String _resolveEmulatorHost(String configuredHost) {
    final isLocal =
        configuredHost == 'localhost' || configuredHost == '127.0.0.1';
    if (!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        isLocal) {
      return '10.0.2.2';
    }
    return configuredHost;
  }

  /// `.env` değerleri doluysa platforma uygun [FirebaseOptions] döndürür.
  /// Boşsa ve yerel emülatör modu açıksa (`USE_FIREBASE_EMULATOR=true`)
  /// yerel demo emülatör seçeneklerini döndürür; aksi halde `null` döner ve
  /// native config dosyaları (`google-services.json` vb.) kullanılır.
  static FirebaseOptions? _buildOptionsFromEnv() {
    if (!AppEnv.hasPlatformFirebaseConfig) {
      if (AppEnv.useFirebaseEmulator) {
        return const FirebaseOptions(
          apiKey: 'demo-kikapp-api-key',
          appId: '1:123456789000:android:kikappdemo0001',
          messagingSenderId: '123456789000',
          projectId: 'demo-kikapp',
        );
      }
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
