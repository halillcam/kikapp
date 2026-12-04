# KİK App — Müşteri Firebase Geçiş & Yayın Rehberi

MVP geliştirme tamam. Canlı müşteri Firebase hesabına geçiş adımları:

## 1. Firebase Projesi & Uygulama Kaydı
- Müşteri Google hesabında yeni Firebase projesi oluştur.
- Blaze (veya Spark başlangıç) plan seç; Cloud Firestore (`europe-west3` / `europe-west1`) aç.
- Firebase Authentication etkinleştir: `Email/Password`, `Google`, `Apple`.
- Android uygulaması ekle: package `com.kikapp.kikandroid`.
- iOS uygulaması ekle: kesinleşen bundle ID (MVP sonrası).

## 2. SHA-1 / SHA-256 & Konfigürasyon Dosyaları
- Debug + Play Store release keystore fingerprint al:
  ```bash
  keytool -list -v -keystore android/app/<release>.jks -alias <alias>
  ```
- SHA-1 ve SHA-256 değerlerini Firebase Console -> Android App Settings içine ekle (Google Sign-In için zorunlu).
- FlutterFire CLI ile bağla:
  ```bash
  dart pub global activate flutterfire_cli
  flutterfire configure --project=<musteri-firebase-project-id> --out=lib/core/config/firebase_options.dart
  ```
- İndirilen `google-services.json` -> `android/app/google-services.json` koy.
- İndirilen `GoogleService-Info.plist` -> `ios/Runner/GoogleService-Info.plist` koy.
- `.env` dosyasını `.env.example` şablonundan kopyala (`USE_FIREBASE_EMULATOR=false`); gizli dosyaları asla git'e ekleme (`.gitignore` korur).

## 3. Firestore Rules, Indexes & Seed Deploy
- Kurallar ve composite indeksleri deploy et:
  ```bash
  firebase use <musteri-firebase-project-id>
  firebase deploy --only firestore:rules,firestore:indexes
  ```
- Meslek kataloğunu (`config/professions`, `version: 2`, `requiresSkills` dahil) yükle:
  ```bash
  GOOGLE_APPLICATION_CREDENTIALS=/path/to/serviceAccount.json \
    node firebase/seed/seed_professions.mjs
  ```
- Güvenlik kuralları regresyon testi (Local Emulator):
  ```bash
  npx firebase-tools emulators:exec --project demo-kikapp --only auth,firestore \
    "node --test firebase/tests/firestore.rules.test.mjs"
  ```

## 4. Kampanyacı (`campaignPartner`) Hesabı Açma
- `firestore.rules` kayıtta `campaignPartner` rolünü engeller.
- Yeni kampanyacı için:
  1. Firebase Auth'ta kullanıcı oluştur (mail doğrulamadan muaf).
  2. Firestore `users/{uid}` dokümanını Admin Console'dan yaz:
     ```json
     { "role": "campaignPartner", "fullName": "<Yetkili>", "companyName": "<Firma>", "email": "<mail>" }
     ```

## 5. Yayın Öncesi TODO Kapatma Listesi
- `TODO(release)` — `lib/core/config/app_env.dart` & `lib/features/auth/cubit/auth_cubit.dart`: Canlı yayında `REQUIRE_EMAIL_VERIFICATION=true` yap (MVP demoda `false`).
- `TODO(v2-payment)` — `lib/core/services/mock_payment_service.dart:9`: `MockPaymentService` yerine Google Play Billing / Apple IAP bağla.
- `TODO(v2-payment)` — `lib/features/profile/data/repositories/firebase_profile_repository.dart:190`: Abonelik aktivasyonunu sunucu makbuz doğrulamasına (Cloud Function / backend) taşı.
- `TODO(v2-payment)` — `firebase/firestore.rules:157`: İş verenin client'tan `isSubscribed`/`subscriptionPlan`/`subscriptionEnd` güncelleme iznini kapat.

## 6. Domain, Mail & Hukuki Metinler
- Firebase Auth -> Templates: özel domain + SMTP gönderici adresi tanımla (spam riski düşer).
- Hukuki taslak metinleri güncelle (`lib/core/constants/strings.dart`):
  - `kvkkClarificationPlaceholder` (KVKK Aydınlatma Metni)
  - `consentListingPlaceholder` (Açık Rıza Metni)
  - `consentListingVersion` (`v1.0-mvp` -> canlı versiyon)
- Yayın gizlilik politikası & hesap silme URL sayfasını müşteri domain'inde yayınla; Play Console / App Store Connect formlarına gir.

## 7. Release İmzalama & Mağaza Derleme
- `android/key.properties` oluştur (`storePassword`, `keyPassword`, `keyAlias`, `storeFile`).
- Release derleme:
  ```bash
  flutter build apk --release
  flutter build appbundle --release
  ```
