# Faz 6 — Kullanıcı Düzeltmeleri + Test, Güvenlik Doğrulaması & MVP Teslimi

Önce oku:
- `/home/halil/Desktop/projects/kikapp/ROADMAP.md`
- `/home/halil/Desktop/kikapp_techinal_document.txt`
- `/home/halil/Desktop/projects/kikapp/firebase/firestore.rules`

## Kurallar & Sınırlar
- **İlk Adım (Soru Sor):** Kodlamaya başlamadan önce kullanıcıya kafana takılan kritik netleştirme sorularını kısa ve maddeli sor (özellikle: `requiresSkills` alanının hem meslek kataloğunda hem iş veren ilan formundaki davranışı, lokal cache + delta sync'in kalıcılık/sıfırlama detayı, CV tarih alanında "Halen çalışıyorum" seçeneği). Onay aldıktan sonra tüm fazı uçtan uca tamamla.
- Cloud Firebase projesi AÇMA / deploy ETME; güvenlik testleri Firebase Local Emulator üzerinde çalışır.
- Emülatörler (Firebase `8080/9099` ve Android `emulator-5554`) halihazırda açık olabilir; yeniden başlatmadan önce portları kontrol et.
- `git commit` / `git push` YAPMA.

## Bölüm A — Canlı Test Geri Bildirim Düzeltmeleri (Öncelikli)

### 1. Alt Menü Kampanya İkonu Tutarlılığı
- `JobSeekerShell` ve `EmployerShell` alt menüsündeki `Kampanyalar` ikonunu eşitle (ikisi de aynı hediye paketi ikonu: `Icons.card_giftcard_outlined` / `Icons.card_giftcard`).

### 2. Özel Türkçe Monokrom Takvim & CV Deneyim Tarihleri
- `lib/core/widgets/app_calendar_picker.dart`: Siyah-beyaz-gri palete (`AppColors`, `AppPaddings`, `AppStyles`) uygun, %100 Türkçe (aylar, `Pzt–Paz`, ay/yıl seçici, `İptal`/`Seç`) özel takvim bileşeni tasarla ve göm.
- Uygulamadaki **tüm** tarih seçicileri (CV iş deneyimi başlangıç/bitiş, `CreateCampaignPage` bitiş tarihi, vb.) bu özel Türkçe takvimi kullansın (`showDatePicker` kalmasın).
- `WorkExperience` & `CvFormPage`: Her iş deneyiminde şirket adı (`company`) + takvimle seçilen **başlangıç (`startDate`) ve bitiş (`endDate`)** tarihleri (ve isteğe bağlı "Halen çalışıyorum") olsun; `duration` metni tarihlerden otomatik türetilsin (eski verilerle geriye dönük uyumlu).

### 3. İş Arayan Kategori Değişikliğinde Otomatik Yenileme
- İş arayan Profil -> Mesleklerimi Düzenle'den meslek/alt kategori (`interestKeys`) değiştirip `İlanlar` sekmesine döndüğünde Normal ve Günlük İşler listesi otomatik yenilensin (yeni `interestKeys` ile cache/delta kontrolü tetiklensin).

### 4. Yerel Cache + Delta Değişiklik Kontrolü (İş Arayan + İş Veren)
- Spark kotasını korumak için iş ilanlarını (`jobs`, `dailyJobs` — hem İş Arayan feed hem İş Veren `İlanlarım`) cihazda lokal cache'e kaydet (kalıcı JSON/SharedPreferences cache, `interestKeys` ve `ownerUid` anahtarlı).
- Akış:
  1. İstenen kategori/kullanıcı verisi lokal cache'te varsa anında cache'ten göster.
  2. DB'ye yalnızca **değişiklik/yeni veri kontrolü** at (`updatedAt > lastSyncedAt`).
  3. Değişiklik yoksa ekstra ilan okuma yapma (0 ek read).
  4. Yeni/güncellenen/kapatılan ilan varsa yalnızca değişenleri çekip lokal cache ile birleştir (merge) ve UI'ı güncelle.
- Gerekli composite indeksleri (`updatedAt` içeren) `firebase/firestore.indexes.json` içine ekle.

### 5. İş Veren Başvuranlar Ekranı Çıkış Kilidi Kaldırma
- `JobApplicantsPage` içindeki `PopScope` çıkış kilidini ve zorunlu yanıt uyarısını kaldır; iş veren başvuruları yanıtlamadan rahatça geri çıkabilsin.
- İlgili widget testlerini güncelle.

### 6. Mesleğe Göre Koşullu Paket/Program Bilgisi (`requiresSkills`)
- `config/professions` (`firebase/seed/professions.json`, `FallbackProfessions`, `Profession` modeli) içine `requiresSkills: bool` alanı ekle (yazılım, ofis/idari/muhasebe -> `true`; boyacı, kurye, tesisatçı, elektrikçi, temizlik, inşaat, satış, servis -> `false`).
- CV girme/güncelleme (`WorkExperienceFormCard` / `CvFormPage`): Seçilen meslekte `requiresSkills == false` ise "Bildiği Programlar / Paketler / Servisler" alanı gizlensin/istenmesin; `true` ise gösterilsin.
- İş Veren ilan girme/düzenleme (`EmployerJobFormPage`, `JobPosting`, `firestore.rules`): `requiresSkills` (`bool`) alanı ekle; meslek seçilince varsayılanı meslekten gelsin, iş veren isterse `true`/`false` değiştirebilsin ve DB'ye kaydedilsin.

## Bölüm B — Güvenlik, Test & MVP Teslimi

### 1. `firestore.rules` Güvenlik Testleri (Firebase Emulator)
- Rol yükseltme engeli (`role` değiştirme, kayıtta `campaignPartner` seçme reddedilir).
- `campaignPartner` izolasyonu (`jobs`, `dailyJobs`, `applications`, `cvs`, diğer `users` reddedilir).
- Abonesiz iş verenin kayıtlı iş arayan/CV okuması reddedilir; `consentListing.accepted == false` reddedilir.
- İlan düzenlemede `profession`/`subProfession`/`jobType`/`tags` kilidi; `tags.size() != 2` reddedilir.
- Çift başvuru (`{jobId}_{applicantUid}`), çift şikayet (`{jobId}_{reporterUid}`), `reports` okuma reddedilir.
- Normal başvuruda `cvSnapshot` yoksa veya CV dokümanı yoksa reddedilir.
- Kampanya: aylık kota > 3, batch dışı kota, kota silme/azaltma, `endDate > +30 gün`, `discountPercent` 1-100 dışı reddedilir.

### 2. Kapsamlı Flutter Testleri
- Bölüm A'daki tüm yeni özellikler (özel Türkçe takvim, CV tarihleri, koşullu `requiresSkills`, lokal cache + delta sync, kategori değişikliğinde yenileme, başvuranlardan serbest çıkış) + tüm Cubit/Repository/Widget testleri yeşil olsun.

### 3. Spark Kota & Kod Denetimi
- `lib/features/` içinde `snapshots()`, sayfasız `get()`, döngü içi read taraması.
- `lib/core/constants/` dışı hardcoded renk/metin taraması.
- `.gitignore` ve gizli dosya kontrolü.

### 4. MVP Teslim Hazırlığı
- Android debug/release demo APK derleme doğrulaması.
- `docs/CLIENT_HANDOVER.md` (sıkıştırılmış format): Müşteri Firebase geçiş rehberi (`flutterfire configure`, `google-services.json`, `GoogleService-Info.plist`, SHA-1/256, rules/indexes/seed deploy, `TODO(v2-payment)` ve `TODO(release)` kapatma, domain/mail/gizlilik sayfası).

## Doğrulama
- `/home/halil/Development/Flutter/flutter/bin/flutter analyze` -> 0 hata / 0 uyarı.
- `/home/halil/Development/Flutter/flutter/bin/flutter test` -> tüm testler yeşil.
- Emulator `firestore.rules` testleri yeşil.
- Kısa özet raporla bitir; commit/push yapma.
