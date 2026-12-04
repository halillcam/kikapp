# KİK App — Teknik Doküman (v1 MVP — Mevcut Durum)

Uygulamada aktif kullanılan mimari, dosya yolları, veri modelleri, lokal cache/delta sync, güvenlik kuralları ve test altyapısı.

## 1. Proje Özeti & Kapsam
- Uygulama: `KİK` | Android `applicationId`: `com.kikapp.kikandroid` | iOS bundle ID: MVP sonrası.
- Platform: Flutter (Android + iOS), Backend: Firebase Auth + Cloud Firestore (Spark ücretsiz plan uyumlu; Cloud Functions ve Storage yok).
- Roller:
  - `jobSeeker`: Max 2 meslek + çoklu alt kategori, CV girme/güncelleme, normal + günlük ilanlar, başvuru & takip, kampanyalar, bildirimler, KVKK rıza anahtarı.
  - `employer`: Abonelik planları (`MockPaymentService`), normal (Part time / Full time) + günlük ilan CRUD, başvuran CV/snapshot inceleme & onay/red, açık rızalı kayıtlı iş arayanlar, kampanyalar, hesap.
  - `campaignPartner`: Konsoldan açılır, mail doğrulamadan muaf, alt menüsüz tek ekran (`Kampanyalarım`), ayda max 3 kampanya oluşturma + silme (kota iadesiz).
- v2 (kodlanmadı): Maaş skalası, kampanya detay/QR/push, açık/koyu mod, SMS doğrulama, FCM push, gerçek Google/Apple IAP + sunucu makbuz doğrulama.

## 2. Teknoloji Yığını & Paketler (`pubspec.yaml`)
- Flutter SDK / Dart `^3.13.5`
- State management: `flutter_bloc: ^9.1.2` (Cubit), `equatable: ^3.0.0`
- Firebase: `firebase_core: ^5.2.0`, `firebase_auth: ^7.1.0`, `cloud_firestore: ^7.2.0`
- Sosyal giriş: `google_sign_in: ^7.2.0`, `sign_in_with_apple: ^8.2.0`, `crypto: ^3.0.8`
- Lokal depolama & config: `flutter_secure_storage: ^11.2.0` (Android Keystore AES / iOS Keychain şifreli depolama), `flutter_dotenv: ^6.0.2`
- UI & tarih: `google_fonts: ^9.0.0`, `intl: ^0.20.3`, `cupertino_icons: ^1.0.8`
- Test: `flutter_test`, `flutter_lints: ^6.0.0`, `fake_async: ^1.3.3`, Node 18+ `node:test` (Firestore Rules Emulator testleri).

## 3. Mimari & Klasör Yapısı
- Katman akışı: `Presentation -> Cubit -> Repository (soyut arayüz + Firestore/Firebase impl) -> Firestore / Auth / JobsLocalCache`.
- Katı ayrım: UI ve Cubit içinde `cloud_firestore` / `firebase_auth` import'u 0; UI içinde doğrudan `repositories/` import'u 0.
- Kök DI: `lib/main.dart` -> `AppDependencies` (testlerde fake repository + `InMemoryJobsLocalCache` enjekte edilir) -> `MultiBlocProvider` (12 Cubit).

```text
firebase/
  firestore.rules                    # Sunucu tarafı tüm yetki/şema/kota kuralları
  firestore.indexes.json             # 19 composite indeks (createdAt + updatedAt delta)
  seed/professions.json              # config/professions kaynak JSON (version: 2)
  seed/seed_professions.mjs          # config/professions seed betiği (Emulator + Admin SDK)
  seed/seed_demo_data.mjs            # 4 onaylı demo hesap + örnek veri seed betiği
  tests/firestore.rules.test.mjs     # 15 güvenlik kuralı emulator testi

docs/
  TECHNICAL_DOCUMENT.md              # Bu doküman
  CLIENT_HANDOVER.md                 # Müşteri Firebase geçiş & yayın TODO rehberi
  phases/faz3.md .. faz6.md          # Faz görev tanımları

lib/
  main.dart                          # Başlatma, AppDependencies, MultiBlocProvider
  core/
    config/
      app_env.dart                   # --dart-define > .env > .env.example > fallback
      firebase_config.dart           # Bulut Firebase init, tr Auth dili, .env/native config desteği
      subscription_plans.dart        # 3 mock abonelik paketi (tek kaynak)
      fallback_professions.dart      # Gömülü yedek meslek listesi (professions.json ile eşit)
    constants/
      colors.dart                    # Siyah-beyaz-gri monokrom palet (#111111/#6B6B6B/#E0E0E0/#F4F3F3)
      paddings.dart                  # 4'lük grid spacing, EdgeInsets, radius, bileşen boyutları
      fonts.dart                     # Inter yazı tipi sabitleri
      styles.dart                    # TextStyle & BoxDecoration (0 gölge, 1px kenarlık)
      strings.dart                   # Tüm UI, doğrulama, hata ve KVKK taslak metinleri
    theme/app_theme.dart             # Material 3 tek açık monokrom tema
    errors/
      failures.dart                  # Failure hiyerarşisi (Auth, Firestore, Network, Permission, Validation, Quota, NotFound, Payment)
      error_mapper.dart              # Firebase Auth/Firestore hatalarını Türkçe Failure'a çevirir
    services/
      payment_service.dart           # Soyut ödeme arayüzü
      mock_payment_service.dart      # v1 sahte ödeme implementasyonu (TODO(v2-payment))
      jobs_local_cache.dart          # Şifreli SecureJobsLocalCache (flutter_secure_storage) + InMemory test cache
    utils/
      validators.dart                # TR telefon (05XX), ad soyad >=2 kelime, email, şifre, indirim 1-100, +30 gün, 300 krk
      date_formatter.dart            # tr_TR tarih/saat biçimleme + UTC yyyyMM ay anahtarı
      calendar_logic.dart            # Saf Dart takvim state + Pazartesi başlangıçlı 6x7 ızgara
    routing/
      app_router.dart                # AuthCubit bazlı kök yönlendirme + çıkış/hesap değişiminde reset()
      job_seeker_shell.dart          # 5 sekmeli IndexedStack (İlanlar, Başvurularım, Kampanyalar, Bildirimler, Profil)
      employer_shell.dart            # 5 sekmeli IndexedStack (İlanlarım, İş Arayanlar, Kampanyalar, Bildirimler, Hesap)
    widgets/                         # 17 ortak bileşen (app_button, app_text_field, app_bottom_nav_bar,
                                     # app_calendar_picker, account_security_card, campaign_card, confirm_dialog,
                                     # consent_dialog, daily_job_card, empty_state_view, error_view,
                                     # initials_avatar, job_card, loading_view, profile_card, segmented_tab_bar, status_badge)
  features/
    auth/                            # Kayıt, giriş, Google/Apple, şifre sıfırlama, mail doğrulama (60sn)
    professions/                     # config/professions okuma, InterestKeysBuilder (max 2 meslek, max 30 key)
    profile/                         # İş arayan profili, bilgi güncelleme, verifyBeforeUpdateEmail, mock abonelik
    cv/                              # Son 3 iş (startDate/endDate/isCurrent), koşullu requiresSkills, cvSnapshot
    jobs/                            # Normal ilanlar (partTime/fullTime), lokal cache + delta sync
    daily_jobs/                      # Günlük işler (dailyBudget, gereksinim tikleri), lokal cache + delta sync
    applications/                    # Normal/günlük başvuru, {jobId}_{uid}, onay/red + bildirim WriteBatch
    employers/                       # Abonelik, ilan CRUD, başvuranlar (serbest çıkış), kayıtlı iş arayanlar + kilitli hal
    notifications/                   # Sayfalamalı bildirimler, count() okunmamış, okundu işaretleme
    campaigns/                       # Aktif kampanyalar, yeni kampanya rozeti, kampanyacı CRUD + aylık kota (3)
    reports/                         # İlan şikayet bottom sheet ({jobId}_{uid}, write-only)
    settings/                        # Bildirim tercihi, iş arayan KVKK consentListing anahtarı, çıkış
```

## 4. Tasarım Sistemi & Özel Takvim
- Stitch MCP (`Kikapp UI desing` — Monochrome Minimalist) ile hizalı.
- Hardcoded renk/metin/boşluk yok; tüm değerler `lib/core/constants/` dosyalarından gelir (`0` `Color(0x...)` veya `Colors.*` kullanımı).
- **Özel Türkçe Takvim:** `lib/core/utils/calendar_logic.dart` (saf mantık) + `lib/core/widgets/app_calendar_picker.dart` (UI). `Pzt–Paz` hafta düzeni, Türkçe aylar, ay/yıl seçici, `Bugün`/`İptal`/`Seç`, `firstDate..lastDate` sınırları. Uygulamada 0 `showDatePicker`.
- **Alt Menü İkonları:** İş Arayan ve İş Veren `AppBottomNavBar` üzerinden aynı `Icons.card_giftcard_outlined` / `Icons.card_giftcard` kampanya ikonunu kullanır.

## 5. Routing, Oturum & Ortam Akışı
- `AppRouter` (`BlocConsumer<AuthCubit, AuthState>`):
  - `unauthenticated` / `passwordResetSent` -> `LoginPage`
  - `needsEmailVerification` -> `EmailVerificationPage` (`campaignPartner`, Google/Apple ve `REQUIRE_EMAIL_VERIFICATION=false` muaf)
  - `needsProfessionSetup` -> `ProfessionSelectionPage` (onboarding)
  - `jobSeeker` -> `JobSeekerShell` | `employer` -> `EmployerShell` | `campaignPartner` -> `MyCampaignsPage`
- Hesap çıkışı veya UID değişiminde `AppRouter` tüm user-scoped Cubit'leri sıfırlar; `JobsCubit` & `DailyJobsCubit` `reset(clearLocalCache: true)` ile cihaz ilan cache'ini temizler.
- İş arayan Profil'den meslek değiştirdiğinde `JobSeekerShell` + `JobsFeedPage` yeni `interestKeys` ile Normal ve Günlük İşler akışını otomatik yeniler.
- İş veren `JobApplicantsPage` ekranında `PopScope` kilidi yoktur; yanıtlamadan geri çıkış serbesttir.
- **MVP Ortam Bayrakları (`lib/core/config/app_env.dart`):**
  - `APP_ENV=prod` (varsayılan), `REQUIRE_EMAIL_VERIFICATION=false` (MVP demoda mail doğrulama kapalı; `TODO(release)` canlı müşteri yayınında `true` yapılacak).
  - Tüm lokal Firebase Emulator runtime bağlantı kodları temizlendi; uygulama doğrudan bulut Firebase projesine (`--dart-define-from-file=.env` veya native `google-services.json` / `GoogleService-Info.plist`) bağlanır.

## 6. Veri Modeli & Firestore Şemaları
- `config/professions`: `version` (`2`), `items[] { id, name, requiresSkills (bool), subs[] { id, name } }`. `yazilim_gelistirici` & `ofis_idari` -> `requiresSkills: true`, diğer 8 meslek -> `false`.
- `users/{uid}`: `uid`, `role`, `fullName`, `email`, `phone`, `professions[]` (<=2), `subProfessions[]`, `interestKeys[]` (<=30), `consentListing { accepted, acceptedAt, version }`, `campaignsSeenAt`, `notificationsEnabled`, employer: `companyTitle`, `contactInfo`, `isSubscribed`, `subscriptionPlan`, `subscriptionEnd`, campaignPartner: `companyName`, `createdAt`, `updatedAt`.
- `cvs/{uid}`: `uid`, `ad`, `soyad`, `telefon`, `mail`, `updatedAt`, `son3Is[]` (<=3): `{ profession, subProfession, company, startDate, endDate, isCurrent, duration, skills }`. `requiresSkills == false` mesleklerde CV formunda `skills` gizlenir.
- `jobs/{jobId}`: `ownerUid`, `title`, `subtitle`, `description`, `salaryRange`, `profession`, `subProfession`, `tags[]` (`[profession, subProfession]`), `jobType` (`partTime`|`fullTime`), `requiresSkills` (bool), `requiredSkills` (opsiyonel string), `status` (`open`|`closed`), `createdAt`, `updatedAt`.
- `dailyJobs/{jobId}`: `ownerUid`, `title`, `profession`, `subProfession`, `tags[]`, `dailyBudget` (zorunlu), `location`, `timeRange`, `requirements[]`, `requiresSkills`, `requiredSkills`, `status`, `createdAt`, `updatedAt`.
- `applications/{jobId}_{applicantUid}`: `jobId`, `jobType` (`normal`|`daily`), `applicantUid`, `employerUid`, `jobTitle`, `applicantName`, `cvSnapshot` (normal işte zorunlu), `applicantSnapshot` (günlük işte zorunlu), `status` (`pending`|`approved`|`rejected`), `employerMessage`, `createdAt`, `shareConsentAt`, `respondedAt`.
- `notifications/{notifId}`: `toUid`, `title`, `subtitle`, `message`, `createdAt`, `read`.
- `reports/{jobId}_{reporterUid}`: `jobId`, `jobType`, `reporterUid`, `reason`, `note` (<=300), `createdAt` (sadece create, okuma kapalı).
- `campaigns/{campaignId}`: `ownerUid`, `companyName`, `product`, `discountPercent` (1-100), `endDate` (<=+30 gün), `createdAt` (`serverTimestamp`).
- `campaignQuota/{uid}_{yyyyMM}`: `count` (0-3, UTC ay anahtarı, silme azaltmaz).

## 7. Veri Saklama, Lokal Cache & Delta Sync Mimarisi
### A) Şifreli Kalıcı İlan Cache'i (`lib/core/services/jobs_local_cache.dart`)
- Implementasyon: `SecureJobsLocalCache` (`flutter_secure_storage: ^11.2.0` — Android Keystore AES / iOS Keychain şifreli JSON), testlerde `InMemoryJobsLocalCache`.
- Anahtar formatı (`kik_cache_v1_*`, anahtar başı max `100` ilan):
  - İş arayan normal feed: `kik_cache_v1_jobs_feed:<sıralı_interestKeys>`
  - İş veren normal sekmeler: `kik_cache_v1_jobs_emp:<ownerUid>:<jobType>`
  - İş arayan günlük feed: `kik_cache_v1_daily_feed:<sıralı_interestKeys|all>`
  - İş veren günlük işler: `kik_cache_v1_daily_emp:<ownerUid>`
- Delta Sync akışı (`JobsCubit` & `DailyJobsCubit`):
  1. Ekran açılışında / kategori değişiminde önce lokal cache okunur; varsa kullanıcıya anında gösterilir.
  2. `lastSyncedAt` varsa Firestore'a tam liste yerine **delta sorgu** atılır (`where('updatedAt', isGreaterThan: lastSyncedAt)` + ilgili `tags`/`ownerUid` filtresi).
  3. Değişiklik yoksa **0 ekstra ilan okuması** yapılır; varsa yalnızca değişen kayıtlar çekilip lokal listeyle `id` bazlı birleştirilir (`merge`).
  4. İş arayan feed'inde `status == closed` gelen kayıtlar listeden çıkarılır; iş veren `İlanlarım`'da açık/kapalı tüm kayıtlar korunur.
  5. Çıkış / hesap değişiminde `clearAll()` tüm `kik_cache_v1_*` anahtarlarını siler.

### B) Diğer Önbellekler & Tutarlılık
- `config/professions`: `FirestoreProfessionsRepository` içinde bellek cache + `version` kontrolü; çevrimdışı/hata durumunda `FallbackProfessions`.
- Başvurulan ilan rozeti: `ApplicationsRepository.getAppliedJobIds` (`.orderBy('createdAt', descending: true).limit(100)`) tek sorgu ile bellek içi `Set<String>` tutulur; kart başına sorgu atılmaz.
- Senkron `WriteBatch` yazımları:
  - `users/{uid}` + `cvs/{uid}` ad-soyad/telefon güncellemesi.
  - Başvuru oluşturma + iş verene bildirim yazma (günlük işte eksik ad/telefon varsa `users`/`cvs` de aynı batch'te).
  - Başvuru onay/red + iş arayana bildirim yazma.
  - Kampanya oluşturma + `campaignQuota/{uid}_{yyyyMM}` +1 artırma.

## 8. Firebase Spark (Ücretsiz) Kota Optimizasyonu
- `0` adet `snapshots()` canlı dinleyicisi (yalnızca `FirebaseAuth.authStateChanges()`).
- Tüm listelerde sayfalama (`limit(15)` + `startAfterDocument`) + pull-to-refresh.
- Alt menü `IndexedStack` + kök `MultiBlocProvider` -> sekme geçişinde 0 tekrar sorgu.
- Sayaçlar (başvuran sayısı, okunmamış bildirim): `count().get()` aggregation (1000 kayıt = 1 okuma).
- Yeni kampanya nokta rozeti: `createdAt > campaignsSeenAt` + `limit(1)` (en fazla 1 okuma).
- Denormalize özetler: `applications` içinde `jobTitle`, `applicantName`, `cvSnapshot`, `applicantSnapshot` -> ekstra `jobs`/`cvs`/`users` okuması yok.

## 9. Güvenlik, İndeksler & Gizli Dosya Politikası
- `firebase/firestore.rules`:
  - `role` sonradan değişemez; kayıtta sadece `jobSeeker`/`employer` (`campaignPartner` yasak).
  - `campaignPartner` ilan, başvuru, CV, diğer profillere erişemez.
  - Kayıtlı iş arayan/CV okuma: yalnızca `isSubscribedEmployer()` + `consentListing.accepted == true`.
  - İlan düzenlemede `profession`, `subProfession`, `jobType`, `tags` kilitli; `tags.size() == 2`; `validJobSkillsFields` tip doğrulaması aktif.
  - Normal başvuruda `cvs/{uid}` varlığı + `cvSnapshot is map` + `{jobId}_{uid}` ID zorunlu.
  - Kampanya: `request.time` kontrolü, `endDate <= +30 gün`, `discountPercent` 1-100, `campaignQuota` atomik +1 (<=3), silme/azaltma yasak.
  - `isSubscribed` istemci güncellemesi v1 mock ödeme için geçici açık (`TODO(v2-payment)`).
- `firebase/firestore.indexes.json`: Feed, iş veren sekmeleri, başvuru, bildirim, kampanya, açık rızalı iş arayanlar ve 5 adet `updatedAt` delta sync composite indeksi (toplam 19 indeks).
- `.gitignore`: `.env`, `.env.*`, `google-services.json`, `GoogleService-Info.plist`, `firebase_options.dart`, `*.jks`, `*.keystore`, `key.properties`, `*adminsdk*.json`, `*_summary.md`, `build/` git dışı.

## 10. Test & Doğrulama Durumu
- `flutter analyze`: **0 hata / 0 uyarı**.
- `flutter test`: **102/102 geçti** (unit + widget + Faz 4/5/6 uçtan uca akış testleri, takvim & lokal cache/delta sync testleri).
- `firebase/tests/firestore.rules.test.mjs`: **15/15 geçti** (Firebase Auth + Firestore Local Emulator).
- Müşteri devri ve yayın öncesi yapılacaklar: [CLIENT_HANDOVER.md](CLIENT_HANDOVER.md).
