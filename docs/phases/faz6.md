# Faz 6 — Test, Güvenlik Doğrulaması & MVP Teslimi

Önce oku:
- `/home/halil/Desktop/projects/kikapp/ROADMAP.md`
- `/home/halil/Desktop/kikapp_techinal_document.txt`
- `/home/halil/Desktop/projects/kikapp/firebase/firestore.rules`

## Kurallar & Sınırlar
- Tam otonom çalış; soru sormadan uçtan uca tamamla.
- Cloud Firebase projesi AÇMA / deploy ETME; güvenlik testleri Firebase Local Emulator üzerinde çalışır.
- `git commit` / `git push` YAPMA.

## Teslimatlar

### 1. `firestore.rules` Güvenlik Testleri (Firebase Emulator)
- Rol yükseltme engeli (`role` değiştirme, kayıtta `campaignPartner` seçme reddedilir).
- `campaignPartner` izolasyonu (`jobs`, `dailyJobs`, `applications`, `cvs`, `users` diğer profiller reddedilir).
- Abone olmayan iş verenin kayıtlı iş arayanları/CV'leri okuması reddedilir; `consentListing.accepted == false` olan iş arayan reddedilir.
- İlan düzenlemede `profession`/`subProfession`/`jobType`/`tags` değişikliği reddedilir; `tags.size() != 2` reddedilir.
- Çift başvuru (`{jobId}_{applicantUid}`) ve çift şikayet (`{jobId}_{reporterUid}`) reddedilir; `reports` okuma reddedilir.
- Normal başvuruda `cvSnapshot` yoksa veya CV dokümanı yoksa reddedilir.
- Kampanya: aylık kota > 3 reddedilir, batch dışında kota artırmadan kampanya oluşturma reddedilir, kota silme/azaltma reddedilir, `endDate > +30 gün` veya `discountPercent` 1-100 dışı reddedilir.

### 2. Kapsamlı Flutter Testleri
- Tüm Cubit & Repository unit testleri + 3 rol için kritik widget/akış testleri.
- Eksik edge-case testlerini tamamla.

### 3. Spark Kota & Kod Denetimi
- Tüm `lib/features/` içinde gereksiz `snapshots()`, sayfasız `get()`, döngü içi Firestore read taraması yap; tespit edilenleri düzelt.
- `lib/core/constants/` dışı hardcoded renk/metin taraması yap.
- `.gitignore` ve gizli dosya sızıntısı kontrolü.

### 4. MVP Teslim Hazırlığı
- Android debug/release demo APK derleme doğrulaması (imza dosyası yoksa debug/unsigned kontrolü).
- `docs/CLIENT_HANDOVER.md` (sıkıştırılmış format): Müşteri Firebase hesabına geçiş adımları (`flutterfire configure`, `google-services.json`, `GoogleService-Info.plist`, SHA-1/256, rules/indexes/seed deploy, `TODO(v2-payment)` kapatma, domain/mail/gizlilik sayfası).

## Doğrulama
- `/home/halil/Development/Flutter/flutter/bin/flutter analyze` -> 0 hata / 0 uyarı.
- `/home/halil/Development/Flutter/flutter/bin/flutter test` -> tüm testler yeşil.
- Emulator rules testleri yeşil.
- Kısa özet raporla bitir; commit/push yapma.
