# KİK App — ROADMAP & Mimari Rehberi

Kaynak doküman: `/home/halil/Desktop/kikapp_techinal_document.txt` (v12). Bölüm 10.B önerileri onaylı.

## 1. Proje Özeti & Kapsam
- Uygulama adı: `KİK` | Android package: `com.kikapp.kikandroid` | iOS bundle ID: MVP sonrası.
- Stack: Flutter, `flutter_bloc` (Cubit), Firebase Auth, Cloud Firestore.
- MVP ortamı: Geliştirici Firebase hesabı, domain yok, `MockPaymentService`, Cloud Functions yok, Storage yok.
- Yayın geçişi: Müşteri onayından sonra `flutterfire configure` + `firebase/` kuralları/indeksleri/seed yeni projeye deploy edilir.
- v2 (v1'de YAPILMAYACAK): Maaş skalası, kampanya detay ekranı, kampanya QR, kampanya push/bildirim, açık/koyu mod, telefon SMS doğrulama, FCM push, gerçek Google/Apple ödeme, özel mail doğrulama kodu.

## 2. Mimari & Kod Kuralları (Zorunlu)
- Katman akışı: `Presentation -> Cubit -> Repository -> Firestore/Auth`. Cubit içinde doğrudan Firebase çağrısı yasak.
- Sabit dosyaları zorunlu:
  - `lib/core/constants/colors.dart` (siyah-beyaz-gri palet)
  - `lib/core/constants/paddings.dart` (tüm padding, margin, boşluk, radius)
  - `lib/core/constants/fonts.dart`
  - `lib/core/constants/styles.dart`
  - `lib/core/constants/strings.dart` (tüm UI metinleri)
- Büyük ve ortak widget'lar ayrı dosyalarda: `lib/core/widgets/` (örn. `profile_card.dart`, `job_card.dart`, `campaign_card.dart`, `initials_avatar.dart`, `empty_state_view.dart`, `consent_dialog.dart`) ve `lib/features/<feature>/presentation/widgets/`.
- Abonelik plan bilgileri tek config dosyasında: `lib/core/config/subscription_plans.dart`.
- Büyük feature'larda Türkçe yorum satırları ekle (ne yapar, nerede kullanılır).
- `.env` ve hassas dosyalar `.gitignore` içinde (`.env`, `.env.*`, `google-services.json`, `GoogleService-Info.plist`, `firebase_options.dart`, `*.jks`, `*.keystore`, `key.properties`, `*adminsdk*.json`). Asla GitHub'a push etme; şablon için `.env.example` kullan. Asıl güvenlik `firebase/firestore.rules`.

```text
firebase/
  firestore.rules
  firestore.indexes.json
  seed/professions.json

lib/
  core/
    config/          # firebase_options.dart, subscription_plans.dart, fallback_professions.dart
    constants/       # colors.dart, paddings.dart, fonts.dart, styles.dart, strings.dart
    theme/           # app_theme.dart
    errors/          # failures.dart, error_mapper.dart
    services/        # payment_service.dart, mock_payment_service.dart
    utils/           # validators.dart, date_formatter.dart
    widgets/         # ortak büyük widget'lar
  features/
    auth/            # data/ (models, repositories), cubit/, presentation/ (pages, widgets)
    professions/
    profile/
    cv/
    jobs/
    daily_jobs/
    applications/
    employers/
    notifications/
    campaigns/
    reports/
    settings/
```

## 3. Firebase Spark (Ücretsiz) Limit Kuralları
- Limitler: 50.000 okuma/gün, 20.000 yazma/gün, 20.000 silme/gün, 1 GiB depolama, 10 GiB/ay ağ, 50.000 MAU Auth.
- `snapshots()` yerine `get()` + pull-to-refresh kullan.
- Tüm listelerde sayfalama zorunlu: `limit(15)` + `startAfterDocument`.
- Alt menü `IndexedStack` + üst seviye `BlocProvider` ile state koru; sekme geçişinde yeniden okuma yapma.
- Sayaçlar (başvuran sayısı, okunmamış bildirim): `count().get()` aggregation kullan (1000 kayıt = 1 okuma).
- Yeni kampanya rozeti: `createdAt > campaignsSeenAt` + `limit(1)` (en fazla 1 okuma).
- Denormalize özetler: `applications` içinde `jobTitle`, `applicantName`, normal işte `cvSnapshot`, günlük işte `applicantSnapshot { fullName, phone, professions }`.
- Başvurulan ilan rozeti: kullanıcının `jobId` set'ini bellekte tut (`Set<String>`); kart başına sorgu atma.
- `config/professions`: açılışta 1 kez oku, bellekte/lokalde önbellekle (`version` değişince yenile).
- Atomik `WriteBatch`:
  - Kampanya ekle + `campaignQuota/{uid}_{yyyyMM}` +1
  - Başvuru ekle + iş verene bildirim yaz
  - Ad soyad / telefon güncelle (`users/{uid}` + `cvs/{uid}`)
- Geliştirme ve testlerde Firebase Local Emulator Suite kullan.

## 4. Veri Modeli & Güvenlik Kuralları Özeti
- Roller: `jobSeeker` | `employer` | `campaignPartner`.
- Alt menüler (5 sekme):
  - İş arayan: `İlanlar` (üst sekme: Normal / Günlük İşler), `Başvurularım`, `Kampanyalar`, `Bildirimler`, `Profil`.
  - İş veren: `İlanlarım`, `İş Arayanlar`, `Kampanyalar`, `Bildirimler`, `Hesap`.
  - Kampanyacı: Alt menü yok, tek ekran `Kampanyalarım` (mail doğrulamasından muaf).
- Koleksiyonlar:
  - `config/professions`: `version`, `items[] { id, name, subs[] { id, name } }` (`{meslekId}.{altId}`, her meslekte `diger` var).
  - `users/{uid}`: `role`, `fullName`, `email`, `phone`, `professions[]` (max 2), `subProfessions[]`, `interestKeys[]` (max 30), `consentListing { accepted, acceptedAt, version }`, `campaignsSeenAt`, employer: `companyTitle`, `contactInfo`, `isSubscribed`, `subscriptionPlan`, `subscriptionEnd`, campaignPartner: `companyName`.
  - `cvs/{uid}`: `ad`, `soyad`, `telefon`, `mail`, `updatedAt`, `son3Is[] { profession, subProfession, company, duration, skills }`.
  - `jobs/{jobId}`: `ownerUid`, `title`, `subtitle`, `description`, `salaryRange`, `profession`, `subProfession`, `tags[]`, `jobType` (`partTime`|`fullTime`), `createdAt`, `status` (`open`|`closed`).
  - `dailyJobs/{jobId}`: `ownerUid`, `title`, `profession`, `subProfession`, `tags[]`, `dailyBudget`, `location`, `timeRange`, `requirements[]`, `createdAt`, `status`.
  - `applications/{jobId}_{applicantUid}`: `jobId`, `jobType` (`normal`|`daily`), `applicantUid`, `employerUid`, `jobTitle`, `applicantName`, `cvSnapshot`, `applicantSnapshot`, `status` (`pending`|`approved`|`rejected`), `employerMessage`, `createdAt`, `shareConsentAt`.
  - `notifications/{notifId}`: `toUid`, `title`, `subtitle`, `message`, `createdAt`, `read`.
  - `reports/{jobId}_{reporterUid}`: `jobId`, `jobType`, `reporterUid`, `reason`, `note`, `createdAt`.
  - `campaigns/{campaignId}`: `ownerUid`, `companyName`, `product`, `discountPercent` (1-100), `endDate` (max +30 gün), `createdAt`.
  - `campaignQuota/{uid}_{yyyyMM}`: `count` (0-3, silme azaltmaz).
- Security Rules zorunlulukları:
  - Kullanıcı `role` değiştiremez; kayıtta sadece `jobSeeker` veya `employer`.
  - `isSubscribed` v1 mock ödeme için geçici açık -> `// TODO(v2-payment): sunucu tarafı doğrulamaya geçince kapat`.
  - `campaignPartner` ilan, başvuru, CV, iş arayan okuyamaz.
  - Kayıtlı iş arayanları/CV'leri sadece `employer` + `isSubscribed == true` + `consentListing.accepted == true` okur.
  - İlan düzenlemede `profession`, `subProfession`, `jobType`, `tags` kilitli.
  - `tags` uzunluğu 2: `[profession, subProfession]`.
  - `campaigns` + `campaignQuota` aynı batch, `request.time` kontrolü, kota silinemez/azaltılamaz.
  - `reports` sadece create, okuma kapalı (admin konsol).

## 5. Faz Planı (1 Faz = 1 Gün)

### [x] Faz 1 — Proje İskeleti, Core Katmanı & Firebase Altyapısı
- Flutter projesi oluştur (`com.kikapp.kikandroid`, mevcut `.gitignore` gizli dosya kurallarını koru), paketleri ekle (`flutter_bloc`, `equatable`, `flutter_dotenv`, `firebase_core`, `firebase_auth`, `cloud_firestore`, `google_sign_in`, `sign_in_with_apple`, `google_fonts`, `intl`).
- `lib/core/` oluştur: `colors.dart`, `paddings.dart`, `fonts.dart`, `styles.dart`, `strings.dart`, `app_theme.dart`, `failures.dart`, `error_mapper.dart`, `validators.dart`, `date_formatter.dart`, `subscription_plans.dart`, `fallback_professions.dart`.
- `PaymentService` arayüzü + `MockPaymentService`.
- Firebase dev konfigürasyonu + Local Emulator kurulumu (`firebase.json`).
- `firebase/firestore.rules`, `firebase/firestore.indexes.json` (`tags + status + createdAt` vb.), `firebase/seed/professions.json` + seed script.
- Bitiş kriteri: `flutter analyze` sıfır hata, emülatör ayağa kalkar, kurallar derlenir.

### [x] Faz 2 — Auth, Meslek, Profil & CV (Data + Cubit)
- **Not:** Canlı cloud Firebase projesi şimdilik açılmaz; Faz 1'deki yerel/emulator yapısı korunur (müşteri onay verince doğrudan müşteri hesabıyla açılacak).
- `auth`: Kayıt (iş arayan + açık rıza / iş veren), giriş, Google/Apple Sign-In, şifremi unuttum, mail doğrulama (60 sn cooldown, kampanyacı muaf), kalıcı oturum, rol yönlendirme state'i.
- `professions`: `config/professions` okuma, fallback + version cache, max 2 meslek + alt kategori + `interestKeys` üretimi.
- `profile` & `settings`: Bilgi güncelleme, `verifyBeforeUpdateEmail`, `users`+`cvs` telefon/ad batch senkronu, `consentListing` toggle + timestamp, iş veren hesap + mock abonelik state.
- `cv`: Son 3 iş modeli, oluşturma/güncelleme, CV varlık kontrolü.
- Bitiş kriteri: Tüm model/repository/cubit sınıfları ve unit testler tamam, `flutter analyze` ve `flutter test` sıfır hata.

### [ ] Faz 3 — İlan, Günlük İş, Başvuru, Bildirim, Kampanya & Şikayet (Data + Cubit)
- `jobs` & `daily_jobs`: CRUD, düzenlemede kategori/tip kilidi, kapat/yeniden aç, `tags` (`arrayContainsAny`) + sayfalama (`limit(15)` + `startAfter`), türe göre listeleme.
- `applications`: Normal başvuru (CV kontrol + paylaşım onayı), günlük iş başvurusu (gereksinim kontrolü + `applicantSnapshot` + eksik ad/telefon kaydetme), `{jobId}_{applicantUid}`, başvuran listesi, onay/red + geri bildirim + bildirim batch'i.
- `employers`: Abone iş veren için açık rızalı iş arayanlar (sayfalamalı) + CV okuma.
- `notifications`: Sayfalamalı okuma, okundu işaretleme, `count()` okunmamış sayısı.
- `campaigns`: Aktif kampanya listesi (`endDate > now`), yeni kampanya rozeti (`campaignsSeenAt` + `limit(1)`), kampanyacı oluşturma (`campaignQuota` batch) ve silme.
- `reports`: İlan şikayet oluşturma (`{jobId}_{reporterUid}`).
- Bitiş kriteri: Tüm iş mantığı UI'dan bağımsız hazır, `flutter analyze` sıfır hata.

### [ ] Faz 4 — Ortak Widget'lar + Auth & İş Arayan UI (Stitch MCP)
- **Not:** Tasarımlar Stitch'te hazır; bu fazda Stitch MCP bağlanarak tasarımlar birebir koda geçirilir.
- `lib/core/widgets/`: `profile_card.dart`, `job_card.dart`, `daily_job_card.dart`, `campaign_card.dart`, `initials_avatar.dart`, `empty_state_view.dart`, `app_button.dart`, `app_text_field.dart`, `consent_dialog.dart`.
- Routing + rol bazlı 5 sekmeli alt menü (`IndexedStack`).
- Ekranlar: 1-4 (Auth), 5 (Meslek/alt kategori), 6 & 16 (CV gir/güncelle + tik animasyonu), 7-9 (İş ilanları/detay/başvuru), 10-11 (Başvurularım), 12-14 (Günlük işler — İlanlar üst sekmesi), 15 & 17 (Profil + bilgi güncelle), 24 (Bildirimler), 25 (Ayarlar), 28 (Şikayet bottom sheet), 30 (Boş durumlar), 31 (Kampanyalar).
- Bitiş kriteri: Tüm iş arayan ve ortak ekranlar Stitch tasarımlarıyla uyumlu, Cubit'lere bağlı, `flutter analyze` temiz.

### [ ] Faz 5 — İş Veren & Kampanyacı UI + Entegrasyon (Stitch MCP)
- **Not:** Tasarımlar Stitch'te hazır; Stitch MCP ile birebir koda geçirilir.
- Ekranlar (İş veren): 18-19 (Abonelik popup + mock ödeme), 20 & 27 (Normal/günlük dinamik ilan formu + düzenleme/kapatma), 21 & 29 (Kayıtlı iş arayanlar + abonesiz kilitli görünüm), 22 (Başvuranlar + zorunlu onay/red geri bildirim), 23 (Sekmeli İlanlarım: Günlük / Part time / Full time), 26 (İş veren Hesap).
- Ekranlar (Kampanyacı): 32 (Kampanyalarım — alt menüsüz), 33 (Önizlemeli Kampanya Oluştur), 34 (Silme dialog'u).
- Tüm akışların uçtan uca entegrasyonu ve UI cilalama.
- Bitiş kriteri: 34 ekranın tamamı çalışır, `flutter analyze` temiz.

### [ ] Faz 6 — Test, Güvenlik Doğrulaması & MVP Teslimi
- Firebase Emulator üzerinde `firestore.rules` testleri (rol yükseltme, abonesiz okuma, kampanya kota aşımı, kategori kilidi, çift başvuru/şikayet, `campaignPartner` izolasyonu).
- Cubit & Repository unit testleri (`bloc_test`, `mocktail`) + kritik widget testleri.
- Firestore okuma/kota denetimi (gereksiz read taraması).
- Android demo APK build + müşteri Firebase hesabına geçiş kontrol listesi.
- Bitiş kriteri: Tüm testler yeşil, APK alınmış, MVP demoya hazır.

## 6. Faz Sohbeti & Git Protokolü
- Her faz için ana sohbet (beyin) onay ile yeni sohbet açar ve ilgili `docs/phases/faz<N>.md` dosyasını doğrudan gönderir (`faz3.md`–`faz6.md`).
- Faz sohbeti kendi `docs/phases/faz<N>.md`, bu `ROADMAP.md` ve teknik dokümana uyar, sadece kendi fazını yapar.
- Faz sohbeti bitince git commit/push YAPMAZ; ana sohbet kontrol edip commit + push atar ve bu dosyada ilgili fazı `[x]` işaretler.
- Commit kuralı: Başlıkta faz numarası ve Türkçe özet yer alır (`feat(fazN): kısa özet`), description gövdesinde yapılanlar Türkçe madde madde yazılır.
