# KİK App

İş arayanları, iş verenleri ve anlaşmalı kampanya işletmelerini tek uygulamada buluşturan mobil platform.

## Proje Özeti
- **İş Arayan:** Meslek + alt kategori seçimi (max 2 meslek), CV oluşturma/güncelleme, normal iş ilanları, CV'siz günlük işler, başvuru takibi, kampanya listesi, uygulama içi bildirimler, KVKK açık rıza yönetimi.
- **İş Veren:** Abonelik planları (v1'de mock ödeme), normal (Part time / Full time) ve günlük iş ilanı yayınlama/düzenleme, başvuran CV inceleme ve onay/red geri bildirimi, açık rızalı kayıtlı iş arayanlar listesi, kampanya listesi.
- **Kampanyacı:** Anlaşmalı işletmelere özel tek ekran yönetimi; ayda en fazla 3 kampanya oluşturma ve silme.

## Teknolojiler
- **Mobil:** Flutter (Android + iOS) — Android package: `com.kikapp.kikandroid`
- **State Management:** `flutter_bloc` (Cubit) + `equatable`
- **Backend (BaaS):** Firebase Authentication (E-posta/Şifre, Google Sign-In, Sign in with Apple) + Cloud Firestore
- **Konfigürasyon & Yardımcılar:** `flutter_dotenv`, `google_fonts`, `intl`
- **Ödeme (v1):** `PaymentService` arayüzü + `MockPaymentService` (v2: Google Play Billing / Apple IAP)
- **Güvenlik & Altyapı:** `firebase/firestore.rules`, `firebase/firestore.indexes.json`, Firebase Local Emulator Suite

## Mimari
- Katman akışı: `Presentation -> Cubit -> Repository -> Firestore/Auth`
- Feature-first klasörleme: `lib/features/{auth,professions,profile,cv,jobs,daily_jobs,applications,employers,notifications,campaigns,reports,settings}`
- Merkezi tasarım sabitleri: `lib/core/constants/{colors,paddings,fonts,styles,strings}.dart`
- Spark (ücretsiz) kota optimizasyonu: `get()` + pull-to-refresh, `limit(15)` sayfalama, `count()` aggregation, `WriteBatch` atomik yazımlar, `config/professions` önbellekleme.

## Kurulum (Yerel Geliştirme)
```bash
cp .env.example .env
flutter pub get
flutter analyze
flutter test
```

Local Emulator + meslek seed:
```bash
firebase emulators:start
FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 FIREBASE_PROJECT_ID=demo-kikapp \
  node firebase/seed/seed_professions.mjs
```

> Gizli dosyalar (`.env`, `google-services.json`, `GoogleService-Info.plist`, `firebase_options.dart`, keystore dosyaları) `.gitignore` ile korunur; repoya eklenmez.

## Yol Haritası
Detaylı 6 fazlık geliştirme planı ve kurallar: [ROADMAP.md](ROADMAP.md)
