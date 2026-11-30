# Faz 3 — İlan, Günlük İş, Başvuru, Bildirim, Kampanya & Şikayet (Data + Cubit)

Önce oku:
- `/home/halil/Desktop/projects/kikapp/ROADMAP.md`
- `/home/halil/Desktop/kikapp_techinal_document.txt`
- `/home/halil/Desktop/projects/kikapp/firebase/firestore.rules`
- `/home/halil/Desktop/projects/kikapp/firebase/firestore.indexes.json`

## Kurallar & Sınırlar
- Tam otonom çalış; soru sormadan uçtan uca tamamla.
- Kapsam: SADECE Faz 3 (`jobs`, `daily_jobs`, `applications`, `employers`, `notifications`, `campaigns`, `reports` -> `data/models`, `data/repositories`, `cubit`).
- UI / Widget YAZMA (Faz 4-5 Stitch MCP).
- Cloud Firebase deploy / proje açma YAPMA; yerel yapı korunur.
- Katman: `Cubit -> Repository -> Firestore`. Cubit içinde `cloud_firestore` / `firebase_auth` import yasak.
- Spark kota: `snapshots()` yasak; tüm listeler `get()` + sayfalama (`limit(15)` + `startAfterDocument`). Sayaçlar `count().get()`. Yeni kampanya rozeti `createdAt > campaignsSeenAt` + `limit(1)`.
- Büyük feature dosyalarının başında Türkçe özet yorum satırı ekle.
- `git commit` / `git push` YAPMA.

## Teslimatlar

### 1. `lib/features/jobs/` (Normal İlanlar)
- Model `JobPosting` (`id`, `ownerUid`, `title`, `subtitle`, `description`, `salaryRange`, `profession`, `subProfession`, `tags`, `jobType`: `partTime`|`fullTime`, `status`: `open`|`closed`, `createdAt`, `updatedAt`).
- `JobsRepository` + `FirestoreJobsRepository`:
  - `createJob`: `tags = [profession, subProfession]`, `status = 'open'`.
  - `updateJob`: `profession`, `subProfession`, `jobType`, `tags` DEĞİŞTİRİLEMEZ (kilitli).
  - `setJobStatus(jobId, open|closed)`.
  - `fetchFeed(interestKeys, lastDoc, limit: 15)`: `tags arrayContainsAny interestKeys` + `status == 'open'` + `createdAt desc` + sayfalama.
  - `fetchEmployerJobs(ownerUid, jobType, lastDoc, limit: 15)`: Part time / Full time sekmeleri için sayfalamalı.
  - `getJobById(jobId)`.
- `JobsCubit` + `JobsState`: feed, sayfalama (`loadMore`), yenileme, iş veren listesi, CRUD.

### 2. `lib/features/daily_jobs/` (Günlük İşler)
- Model `DailyJob` (`id`, `ownerUid`, `title`, `profession`, `subProfession`, `tags`, `dailyBudget` zorunlu, `location`, `timeRange`, `requirements[]`, `status`: `open`|`closed`, `createdAt`, `updatedAt`).
- `DailyJobsRepository` + `FirestoreDailyJobsRepository`:
  - `createDailyJob` (`tags = [profession, subProfession]`, `dailyBudget` zorunlu), `updateDailyJob` (kategori/`tags` kilitli), `setDailyJobStatus`.
  - `fetchFeed(interestKeys?, lastDoc, limit: 15)`: `interestKeys` varsa `arrayContainsAny`, yoksa tüm açık günlük işler (`status == 'open'`, `createdAt desc`), sayfalama.
  - `fetchEmployerDailyJobs(ownerUid, lastDoc, limit: 15)`.
- `DailyJobsCubit` + `DailyJobsState`: liste, sayfalama, gereksinim işaretleme kontrolü (tümü işaretli değilse başvuru pasif), CRUD.

### 3. `lib/features/applications/` (Başvurular)
- Modeller: `ApplicationStatus` (`pending`|`approved`|`rejected`), `ApplicationJobType` (`normal`|`daily`), `ApplicantSnapshot` (`fullName`, `phone`, `professions`), `JobApplication` (`id = {jobId}_{applicantUid}`, `jobId`, `jobType`, `applicantUid`, `employerUid`, `jobTitle`, `applicantName`, `cvSnapshot`, `applicantSnapshot`, `status`, `employerMessage`, `createdAt`, `shareConsentAt`, `respondedAt`).
- `ApplicationsRepository` + `FirestoreApplicationsRepository`:
  - `applyToNormalJob`: CV varlık kontrolü (`UserCv.toSnapshotMap()`), `shareConsentAt` zorunlu, doküman ID `{jobId}_{applicantUid}`, aynı `WriteBatch` içinde iş verene `notifications` dokümanı yazar.
  - `applyToDailyJob`: CV gerekmez; eksik `fullName`/`phone` varsa `users/{uid}` (ve varsa `cvs/{uid}`) günceller, `applicantSnapshot` + `shareConsentAt` ile `{jobId}_{applicantUid}` yazar + aynı `WriteBatch` içinde iş verene bildirim yazar.
  - `getAppliedJobIds(applicantUid)`: bellek cache `Set<String>` için tek seferlik okuma ("Başvurdunuz" rozeti).
  - `fetchMyApplications(applicantUid, lastDoc, limit: 15)`.
  - `fetchJobApplicants(employerUid, jobId, lastDoc, limit: 15)`.
  - `countJobApplicants(employerUid, jobId)`: `count().get()`.
  - `respondToApplication(appId, approved|rejected, employerMessage)`: zorunlu geri bildirim + aynı `WriteBatch` içinde iş arayana bildirim yazar.
- `ApplicationsCubit` + `ApplicationsState`: başvuru akışı, çift başvuru kontrolü, eksik ad/telefon kontrolü, başvuranlar + zorunlu onay/red takibi (`hasPendingApplicants`).

### 4. `lib/features/employers/` (Kayıtlı İş Arayanlar)
- `EmployersRepository` + `FirestoreEmployersRepository`:
  - `fetchConsentedJobSeekers(lastDoc, limit: 15, professionFilter?)`: `role == 'jobSeeker'` + `consentListing.accepted == true` + sayfalama.
  - `getJobSeekerCv(uid)`: `cvs/{uid}` tek `get()`.
- `EmployersCubit` + `EmployersState`: abone kontrolü (abone değilse Firestore sorgusu atmaz), sayfalamalı liste, CV detay yükleme.

### 5. `lib/features/notifications/`
- Model `AppNotification` (`id`, `toUid`, `title`, `subtitle`, `message`, `createdAt`, `read`).
- `NotificationsRepository` + `FirestoreNotificationsRepository`:
  - `fetchNotifications(uid, lastDoc, limit: 15)`.
  - `getUnreadCount(uid)`: `count().get()`.
  - `markAsRead(notifId)`.
- `NotificationsCubit` + `NotificationsState`.

### 6. `lib/features/campaigns/`
- Modeller: `Campaign` (`id`, `ownerUid`, `companyName`, `product`, `discountPercent` 1-100, `endDate`, `createdAt`), `CampaignQuota` (`monthKey`, `count` 0-3, `remaining`).
- `CampaignsRepository` + `FirestoreCampaignsRepository`:
  - `fetchActiveCampaigns(lastDoc, limit: 15)`: `endDate > now`, `endDate asc`.
  - `hasNewCampaigns(campaignsSeenAt)`: `createdAt > campaignsSeenAt` + `limit(1)`.
  - `markCampaignsSeen(uid)`: `users/{uid}.campaignsSeenAt` güncelle.
  - `fetchPartnerCampaigns(ownerUid)`: aktif kampanyalar (`ownerUid == uid`, `endDate > now`, `endDate asc`).
  - `getPartnerMonthlyQuota(ownerUid)`: `campaignQuota/{uid}_{yyyyMM}` (`AppDateFormatter.formatUtcMonthKey`).
  - `createCampaign(...)`: `FieldValue.serverTimestamp()` + `campaignQuota/{uid}_{yyyyMM}` +1 AYNI `WriteBatch` (count < 3, discount 1-100, endDate <= +30 gün).
  - `deleteCampaign(campaignId)`: sadece kampanya siler, kota azaltmaz.
- `CampaignsCubit` + `CampaignsState`.

### 7. `lib/features/reports/`
- Model `JobReport` (`id = {jobId}_{reporterUid}`, `jobId`, `jobType`, `reporterUid`, `reason`, `note` max 300, `createdAt`).
- `ReportsRepository` + `FirestoreReportsRepository` (`submitReport`), `ReportsCubit` + `ReportsState`.

## Doğrulama
- Tüm yeni modeller, saf kurallar ve Cubit'ler için `test/features/...` altında unit testler yaz (fake repo ile).
- `/home/halil/Development/Flutter/flutter/bin/flutter analyze` -> 0 hata / 0 uyarı.
- `/home/halil/Development/Flutter/flutter/bin/flutter test` -> tüm testler yeşil.
- Kısa özet raporla bitir; commit/push yapma.
