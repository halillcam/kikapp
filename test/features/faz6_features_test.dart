import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kikapp/core/config/fallback_professions.dart';
import 'package:kikapp/core/constants/strings.dart';
import 'package:kikapp/core/routing/employer_shell.dart';
import 'package:kikapp/core/routing/job_seeker_shell.dart';
import 'package:kikapp/core/services/jobs_local_cache.dart';
import 'package:kikapp/core/theme/app_theme.dart';
import 'package:kikapp/core/utils/date_formatter.dart';
import 'package:kikapp/core/widgets/app_calendar_picker.dart';
import 'package:kikapp/core/widgets/daily_job_card.dart';
import 'package:kikapp/core/widgets/job_card.dart';
import 'package:kikapp/features/applications/cubit/applications_cubit.dart';
import 'package:kikapp/features/auth/cubit/auth_cubit.dart';
import 'package:kikapp/features/auth/data/models/app_user.dart';
import 'package:kikapp/features/auth/data/models/auth_session_user.dart';
import 'package:kikapp/features/auth/data/models/user_role.dart';
import 'package:kikapp/features/campaigns/cubit/campaigns_cubit.dart';
import 'package:kikapp/features/campaigns/presentation/pages/create_campaign_page.dart';
import 'package:kikapp/features/cv/cubit/cv_cubit.dart';
import 'package:kikapp/features/cv/data/models/user_cv.dart';
import 'package:kikapp/features/cv/data/models/work_experience.dart';
import 'package:kikapp/features/cv/presentation/pages/cv_form_page.dart';
import 'package:kikapp/features/daily_jobs/cubit/daily_jobs_cubit.dart';
import 'package:kikapp/features/daily_jobs/data/models/daily_job.dart';
import 'package:kikapp/features/daily_jobs/presentation/pages/daily_job_detail_page.dart';
import 'package:kikapp/features/employers/cubit/employers_cubit.dart';
import 'package:kikapp/features/employers/presentation/pages/employer_job_form_page.dart';
import 'package:kikapp/features/jobs/cubit/jobs_cubit.dart';
import 'package:kikapp/features/jobs/data/models/job_posting.dart';
import 'package:kikapp/features/jobs/data/models/job_status.dart';
import 'package:kikapp/features/jobs/data/models/job_type.dart';
import 'package:kikapp/features/jobs/presentation/pages/job_detail_page.dart';
import 'package:kikapp/features/notifications/cubit/notifications_cubit.dart';
import 'package:kikapp/features/professions/cubit/professions_cubit.dart';
import 'package:kikapp/features/professions/data/models/profession_catalog.dart';
import 'package:kikapp/main.dart';

import '../helpers/fake_repositories.dart';

void main() {
  setUpAll(() async {
    await AppDateFormatter.init();
  });

  group('Faz 6 — 1. Alt Menü Kampanya İkonu Tutarlılığı', () {
    testWidgets('JobSeekerShell ve EmployerShell aynı card_giftcard ikonunu kullanır', (
      tester,
    ) async {
      const seeker = AppUser(
        uid: 'js-icon',
        role: UserRole.jobSeeker,
        fullName: 'Ayşe Demir',
        email: 'ayse@mail.com',
        professions: ['yazilim_gelistirici'],
        interestKeys: ['yazilim_gelistirici'],
      );
      final employer = AppUser(
        uid: 'emp-icon',
        role: UserRole.employer,
        fullName: 'Mehmet Kaya',
        email: 'kaya@mail.com',
        isSubscribed: true,
        subscriptionEnd: DateTime.now().add(const Duration(days: 30)),
      );

      final deps = createFakeAppDependencies(
        auth: FakeAuthRepository(
          session: const AuthSessionUser(
            uid: 'js-icon',
            email: 'ayse@mail.com',
            emailVerified: true,
          ),
          user: seeker,
        ),
      );

      await tester.pumpWidget(KikApp(dependencies: deps));
      await tester.pumpAndSettle();

      expect(find.byType(JobSeekerShell), findsOneWidget);
      expect(find.byIcon(Icons.card_giftcard_outlined), findsOneWidget);
      expect(find.byIcon(Icons.local_offer_outlined), findsNothing);

      final empDeps = createFakeAppDependencies(
        auth: FakeAuthRepository(
          session: const AuthSessionUser(
            uid: 'emp-icon',
            email: 'kaya@mail.com',
            emailVerified: true,
          ),
          user: employer,
        ),
      );

      await tester.pumpWidget(
        KikApp(key: const ValueKey('employer_app'), dependencies: empDeps),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EmployerShell), findsOneWidget);
      expect(find.byIcon(Icons.card_giftcard_outlined), findsOneWidget);
      expect(find.byIcon(Icons.local_offer_outlined), findsNothing);
    });
  });

  group('Faz 6 — 2. Özel Türkçe Takvim & CV Deneyim Tarihleri', () {
    test('WorkExperience tarihlerden duration türetir ve eski verilerle uyumludur', () {
      final completed = WorkExperience(
        profession: 'yazilim_gelistirici',
        company: 'KİK Teknoloji',
        startDate: DateTime(2022, 3, 1),
        endDate: DateTime(2024, 6, 15),
      );
      final mapped = WorkExperience.fromMap(completed.toMap());
      expect(mapped.startDate, DateTime(2022, 3, 1));
      expect(mapped.endDate, DateTime(2024, 6, 15));
      expect(mapped.isCurrent, isFalse);
      expect(mapped.duration, '01.03.2022 - 15.06.2024 (2 yıl 3 ay)');

      final ongoingDuration = WorkExperience.buildDurationText(
        startDate: DateTime(2025, 8, 1),
        isCurrent: true,
        now: DateTime(2026, 12, 4),
      );
      expect(ongoingDuration, '01.08.2025 - Halen (1 yıl 4 ay)');

      // Eski format (startDate/endDate yok)
      final legacy = WorkExperience.fromMap({
        'profession': 'boyaci',
        'company': 'Renk Usta',
        'duration': '3 yıl',
        'skills': '',
      });
      expect(legacy.startDate, isNull);
      expect(legacy.endDate, isNull);
      expect(legacy.isLegacyDurationOnly, isTrue);
      expect(legacy.displayDuration, '3 yıl');
    });

    testWidgets('AppCalendarPicker Türkçe ay/gün gösterir ve seçim döndürür', (
      tester,
    ) async {
      DateTime? picked;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  picked = await AppCalendarPicker.show(
                    context,
                    firstDate: DateTime(2020, 1, 1),
                    lastDate: DateTime(2030, 12, 31),
                    initialDate: DateTime(2026, 6, 10),
                    today: DateTime(2026, 6, 10),
                    title: AppStrings.cvStartDateLabel,
                  );
                },
                child: const Text('Takvim Aç'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Takvim Aç'));
      await tester.pumpAndSettle();

      expect(find.text('Haziran 2026'), findsOneWidget);
      for (final day in AppStrings.calendarWeekdaysShort) {
        expect(find.text(day), findsOneWidget);
      }

      // 18 Haziran'ı seç ve onayla
      await tester.tap(find.text('18').first);
      await tester.pumpAndSettle();
      expect(find.text('18 Haziran 2026'), findsOneWidget);

      await tester.tap(find.text(AppStrings.calendarSelectButton));
      await tester.pumpAndSettle();

      expect(picked, DateTime(2026, 6, 18));
    });

    testWidgets('CreateCampaignPage özel Türkçe takvimi açar', (tester) async {
      const partner = AppUser(
        uid: 'cp-cal',
        role: UserRole.campaignPartner,
        fullName: 'Kampanya Yetkili',
        companyName: 'KİK Kahve',
        email: 'cp@mail.com',
      );
      final campaignsCubit = CampaignsCubit(
        campaignsRepository: FakeCampaignsRepository(),
      );

      await tester.pumpWidget(
        BlocProvider.value(
          value: campaignsCubit,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const CreateCampaignPage(user: partner),
          ),
        ),
      );

      await tester.tap(find.byType(TextFormField).at(3));
      await tester.pumpAndSettle();

      expect(find.byType(AppCalendarPicker), findsOneWidget);
      await tester.tap(find.text(AppStrings.calendarSelectButton));
      await tester.pumpAndSettle();
      expect(find.byType(AppCalendarPicker), findsNothing);
    });

    testWidgets(
      'CvFormPage koşullu requiresSkills gösterir ve Halen çalışıyorum ile tarihleri kaydeder',
      (tester) async {
        final cvRepo = FakeCvRepository();
        final cvCubit = CvCubit(cvRepository: cvRepo);
        final profCubit = ProfessionsCubit(
          professionsRepository: FakeProfessionsRepository(),
        );

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider.value(value: cvCubit),
              BlocProvider.value(value: profCubit),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const CvFormPage(
                uid: 'js-cv',
                initialFullName: 'Ayşe Demir',
                initialPhone: '05321112233',
                initialEmail: 'ayse@mail.com',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // İş deneyimi ekle
        await tester.ensureVisible(find.text(AppStrings.cvAddJobButton));
        await tester.tap(find.text(AppStrings.cvAddJobButton));
        await tester.pumpAndSettle();

        // Meslek seçilmeden skills alanı görünmez
        expect(find.text(AppStrings.cvSkillsLabel), findsNothing);

        // Yazılım Geliştirici seç -> requiresSkills == true -> skills görünür
        await tester.ensureVisible(find.byType(DropdownButtonFormField<String>).first);
        await tester.tap(find.byType(DropdownButtonFormField<String>).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Yazılım Geliştirici').last);
        await tester.pumpAndSettle();

        expect(find.text(AppStrings.cvSkillsLabel), findsOneWidget);

        // Boyacı seç -> requiresSkills == false -> skills gizlenir
        await tester.tap(find.byType(DropdownButtonFormField<String>).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Boyacı ve Badana').last);
        await tester.pumpAndSettle();

        expect(find.text(AppStrings.cvSkillsLabel), findsNothing);

        // Tekrar Yazılım seç, şirket & tarihler & skills gir
        await tester.tap(find.byType(DropdownButtonFormField<String>).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Yazılım Geliştirici').last);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.widgetWithText(TextFormField, AppStrings.cvCompanyHint),
          'KİK Yazılım',
        );

        // Başlangıç tarihini özel takvimden seç
        final startDateField =
            find.widgetWithText(TextFormField, AppStrings.cvPickDateHint).first;
        await tester.ensureVisible(startDateField);
        await tester.tap(startDateField);
        await tester.pumpAndSettle();
        expect(find.byType(AppCalendarPicker), findsOneWidget);
        await tester.tap(find.text(AppStrings.calendarSelectButton));
        await tester.pumpAndSettle();

        // "Halen çalışıyorum" işaretle
        await tester.ensureVisible(find.text(AppStrings.cvCurrentlyWorkingLabel));
        await tester.tap(find.text(AppStrings.cvCurrentlyWorkingLabel));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.widgetWithText(TextFormField, AppStrings.cvSkillsHint),
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, AppStrings.cvSkillsHint),
          'Flutter, Dart',
        );

        await tester.tap(find.text(AppStrings.save));
        await tester.pumpAndSettle();

        expect(cvRepo.cv, isNotNull);
        expect(cvRepo.cv!.son3Is.length, 1);
        final savedExp = cvRepo.cv!.son3Is.first;
        expect(savedExp.company, 'KİK Yazılım');
        expect(savedExp.isCurrent, isTrue);
        expect(savedExp.startDate, isNotNull);
        expect(savedExp.endDate, isNull);
        expect(savedExp.duration, contains(AppStrings.cvOngoingShort));
        expect(savedExp.skills, 'Flutter, Dart');
      },
    );

    testWidgets('Eski format CV düzenlenirken mevcut duration korunur', (
      tester,
    ) async {
      final legacyCv = UserCv(
        uid: 'js-legacy',
        ad: 'Ali',
        soyad: 'Usta',
        telefon: '05321112233',
        mail: 'ali@mail.com',
        son3Is: const [
          WorkExperience(
            profession: 'boyaci',
            company: 'Eski Firma',
            duration: '2 yıl',
          ),
        ],
      );
      final cvRepo = FakeCvRepository(cv: legacyCv);
      final cvCubit = CvCubit(cvRepository: cvRepo);
      final profCubit = ProfessionsCubit(
        professionsRepository: FakeProfessionsRepository(),
      );

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider.value(value: cvCubit),
            BlocProvider.value(value: profCubit),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const CvFormPage(uid: 'js-legacy'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.cvLegacyDurationNote('2 yıl')), findsOneWidget);
      expect(find.text(AppStrings.cvSkillsLabel), findsNothing);

      await tester.tap(find.text(AppStrings.update));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.update).last);
      await tester.pumpAndSettle();

      expect(cvRepo.cv!.son3Is.first.duration, '2 yıl');
      expect(cvRepo.cv!.son3Is.first.startDate, isNull);
    });
  });

  group('Faz 6 — 3. Kategori Değişikliğinde Otomatik Yenileme', () {
    testWidgets(
      'Profil -> Mesleklerimi Düzenle sonrası İlanlar sekmesi yeni kategoriyle yenilenir',
      (tester) async {
        const seeker = AppUser(
          uid: 'js-auto',
          role: UserRole.jobSeeker,
          fullName: 'Ayşe Demir',
          email: 'ayse@mail.com',
          professions: ['yazilim_gelistirici'],
          interestKeys: ['yazilim_gelistirici'],
        );

        final authRepo = FakeAuthRepository(
          session: const AuthSessionUser(
            uid: 'js-auto',
            email: 'ayse@mail.com',
            emailVerified: true,
          ),
          user: seeker,
        );
        final profRepo = FakeProfessionsRepository(
          onSaved: (profs, subs, keys) {
            authRepo.user = authRepo.user!.copyWith(
              professions: profs,
              subProfessions: subs,
              interestKeys: keys,
            );
          },
        );
        final jobsRepo = FakeJobsRepository(
          jobs: [
            JobPosting(
              id: 'j-soft',
              ownerUid: 'emp-1',
              title: 'Flutter Dev İlanı',
              profession: 'yazilim_gelistirici',
              subProfession: 'yazilim_gelistirici.mobil',
              tags: const ['yazilim_gelistirici', 'yazilim_gelistirici.mobil'],
              jobType: JobType.fullTime,
              createdAt: DateTime(2026, 12, 1),
              updatedAt: DateTime(2026, 12, 1),
            ),
            JobPosting(
              id: 'j-paint',
              ownerUid: 'emp-1',
              title: 'İç Cephe Boya İlanı',
              profession: 'boyaci',
              subProfession: 'boyaci.ic_cephe',
              tags: const ['boyaci', 'boyaci.ic_cephe'],
              jobType: JobType.fullTime,
              createdAt: DateTime(2026, 12, 2),
              updatedAt: DateTime(2026, 12, 2),
            ),
          ],
        );
        final dailyRepo = FakeDailyJobsRepository(
          jobs: [
            DailyJob(
              id: 'd-paint',
              ownerUid: 'emp-1',
              title: 'Günlük Boya İşi',
              profession: 'boyaci',
              subProfession: 'boyaci.ic_cephe',
              tags: const ['boyaci', 'boyaci.ic_cephe'],
              dailyBudget: 1500,
              createdAt: DateTime(2026, 12, 2),
              updatedAt: DateTime(2026, 12, 2),
            ),
          ],
        );

        await tester.pumpWidget(
          KikApp(
            dependencies: createFakeAppDependencies(
              auth: authRepo,
              professions: profRepo,
              jobs: jobsRepo,
              dailyJobs: dailyRepo,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Başlangıçta yalnızca Yazılım ilanı görünür
        expect(find.text('Flutter Dev İlanı'), findsOneWidget);
        expect(find.text('İç Cephe Boya İlanı'), findsNothing);

        // Profil sekmesine git -> Mesleklerim Düzenle
        await tester.tap(find.text(AppStrings.navProfile));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text(AppStrings.myProfessionsSection));
        await tester.tap(find.text(AppStrings.editAction).last);
        await tester.pumpAndSettle();

        // Yazılımı kaldır, Boyacı seç ve kaydet
        await tester.tap(find.text('Yazılım Geliştirici'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Boyacı ve Badana'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(AppStrings.saveChanges));
        await tester.pumpAndSettle();

        // İlanlar sekmesine dön -> yeni kategori (Boyacı) ilanları otomatik yüklenmiş olmalı
        await tester.tap(find.text(AppStrings.navJobs));
        await tester.pumpAndSettle();

        expect(find.text('İç Cephe Boya İlanı'), findsOneWidget);
        expect(find.text('Flutter Dev İlanı'), findsNothing);

        // Günlük İşler üst sekmesinde de yeni kategori güncellenmiş olmalı
        await tester.tap(find.text(AppStrings.jobsTopTabDaily));
        await tester.pumpAndSettle();
        expect(find.text('Günlük Boya İşi'), findsOneWidget);
      },
    );
  });

  group('Faz 6 — 4. Şifreli Lokal Cache + Delta Sync', () {
    test('SecureJobsLocalCache şifreli JSON kalıcılığı ve clearAll', () async {
      FlutterSecureStorage.setMockInitialValues({'other_pref': 'keep_me'});
      const storage = FlutterSecureStorage();
      const cache = SecureJobsLocalCache(storage: storage);

      final job = JobPosting(
        id: 'j1',
        ownerUid: 'emp-1',
        title: 'Test İlan',
        profession: 'yazilim_gelistirici',
        subProfession: 'yazilim_gelistirici.web',
        tags: const ['yazilim_gelistirici', 'yazilim_gelistirici.web'],
        jobType: JobType.fullTime,
        requiresSkills: true,
        requiredSkills: 'React, TS',
        createdAt: DateTime.utc(2026, 12, 1),
        updatedAt: DateTime.utc(2026, 12, 2),
      );
      final key = JobsLocalCache.normalFeedKey(['yazilim_gelistirici']);
      await cache.writeNormalJobs(
        key,
        CachedJobList(
          items: [job],
          lastSyncedAt: DateTime.utc(2026, 12, 2),
          hasMore: true,
        ),
      );

      final loaded = await cache.readNormalJobs(key);
      expect(loaded, isNotNull);
      expect(loaded!.items.length, 1);
      expect(loaded.items.first.title, 'Test İlan');
      expect(loaded.items.first.requiresSkills, isTrue);
      expect(loaded.items.first.requiredSkills, 'React, TS');
      expect(loaded.hasMore, isTrue);

      await cache.clearAll();
      expect(await cache.readNormalJobs(key), isNull);

      expect(await storage.read(key: 'other_pref'), 'keep_me');
    });

    test(
      'JobsCubit cache hit olduğunda full fetch yerine delta atar; kapananı feedten çıkarır',
      () async {
        final t1 = DateTime.utc(2026, 12, 1, 10, 0);
        final t2 = DateTime.utc(2026, 12, 1, 12, 0);
        final repo = FakeJobsRepository(
          jobs: [
            JobPosting(
              id: 'j1',
              ownerUid: 'emp-1',
              title: 'İlk İlan',
              profession: 'yazilim_gelistirici',
              subProfession: 'yazilim_gelistirici.mobil',
              tags: const ['yazilim_gelistirici', 'yazilim_gelistirici.mobil'],
              jobType: JobType.fullTime,
              createdAt: t1,
              updatedAt: t1,
            ),
          ],
        );
        final cache = InMemoryJobsLocalCache();

        // 1. Açılış (cache boş) -> 1 fetchFeed
        final cubit1 = JobsCubit(jobsRepository: repo, localCache: cache);
        await cubit1.loadFeed(interestKeys: const ['yazilim_gelistirici']);
        expect(repo.fetchFeedCalls, 1);
        expect(repo.fetchFeedUpdatesCalls, 0);
        expect(cubit1.state.feedJobs.map((e) => e.id), ['j1']);
        await cubit1.close();

        // 2. Yeni oturum/uygulama açılışı (değişiklik yok) -> 0 fetchFeed, 1 delta
        final cubit2 = JobsCubit(jobsRepository: repo, localCache: cache);
        await cubit2.loadFeed(interestKeys: const ['yazilim_gelistirici']);
        expect(repo.fetchFeedCalls, 1);
        expect(repo.fetchFeedUpdatesCalls, 1);
        expect(cubit2.state.feedJobs.map((e) => e.id), ['j1']);

        // 3. DB'de j1 kapandı ve j2 eklendi -> pull-to-refresh yalnızca delta çeker ve merge eder
        repo.jobs[0] = repo.jobs[0].copyWithEditable(
          status: JobStatus.closed,
          updatedAt: t2,
        );
        repo.jobs.insert(
          0,
          JobPosting(
            id: 'j2',
            ownerUid: 'emp-1',
            title: 'Yeni İlan',
            profession: 'yazilim_gelistirici',
            subProfession: 'yazilim_gelistirici.web',
            tags: const ['yazilim_gelistirici', 'yazilim_gelistirici.web'],
            jobType: JobType.fullTime,
            createdAt: t2,
            updatedAt: t2,
          ),
        );

        await cubit2.refreshFeed();
        expect(repo.fetchFeedCalls, 1);
        expect(repo.fetchFeedUpdatesCalls, 2);
        expect(cubit2.state.feedJobs.map((e) => e.id), ['j2']);

        // Çıkışta cache temizlenir
        cubit2.reset(clearLocalCache: true);
        expect(cache.clearCount, 1);
        await cubit2.close();
      },
    );

    test(
      'DailyJobsCubit iş veren listesi cache + delta merge ile kapalı ilanı korur',
      () async {
        final t1 = DateTime.utc(2026, 12, 1, 10, 0);
        final t2 = DateTime.utc(2026, 12, 1, 14, 0);
        final repo = FakeDailyJobsRepository(
          jobs: [
            DailyJob(
              id: 'd1',
              ownerUid: 'emp-1',
              title: 'Günlük Kurye',
              profession: 'kurye_lojistik',
              subProfession: 'kurye_lojistik.moto_kurye',
              tags: const ['kurye_lojistik', 'kurye_lojistik.moto_kurye'],
              dailyBudget: 1600,
              createdAt: t1,
              updatedAt: t1,
            ),
          ],
        );
        final cache = InMemoryJobsLocalCache();

        final cubit1 =
            DailyJobsCubit(dailyJobsRepository: repo, localCache: cache);
        await cubit1.loadEmployerDailyJobs(ownerUid: 'emp-1');
        expect(repo.fetchEmployerCalls, 1);
        await cubit1.close();

        // İlan kapandı
        repo.jobs[0] = repo.jobs[0].copyWithEditable(
          status: JobStatus.closed,
          updatedAt: t2,
        );

        final cubit2 =
            DailyJobsCubit(dailyJobsRepository: repo, localCache: cache);
        await cubit2.loadEmployerDailyJobs(ownerUid: 'emp-1');
        expect(repo.fetchEmployerCalls, 1);
        expect(repo.fetchEmployerUpdatesCalls, 1);
        expect(cubit2.state.employerJobs.length, 1);
        expect(cubit2.state.employerJobs.first.status, JobStatus.closed);
        await cubit2.close();
      },
    );
  });

  group('Faz 6 — 6. Meslek Kataloğu & İlan Formunda requiresSkills', () {
    test('FallbackProfessions ve firebase/seed/professions.json birebir uyumludur', () {
      final seedFile = File('firebase/seed/professions.json');
      final decoded = jsonDecode(seedFile.readAsStringSync()) as Map<String, dynamic>;
      final seedCatalog = ProfessionCatalog.fromMap(decoded);
      final fallbackCatalog = ProfessionCatalog.fromFallback();

      expect(seedCatalog.version, FallbackProfessions.version);
      expect(seedCatalog.items.length, fallbackCatalog.items.length);
      expect(seedCatalog.findProfession('yazilim_gelistirici')!.requiresSkills, isTrue);
      expect(seedCatalog.findProfession('ofis_idari')!.requiresSkills, isTrue);
      for (final id in const [
        'su_tesisatcisi',
        'boyaci',
        'elektrikci',
        'kurye_lojistik',
        'yeme_icme_servis',
        'satis_perakende',
        'temizlik_bakim',
        'insaat_tadilat',
      ]) {
        expect(seedCatalog.findProfession(id)!.requiresSkills, isFalse);
        expect(fallbackCatalog.findProfession(id)!.requiresSkills, isFalse);
      }
    });

    testWidgets(
      'EmployerJobFormPage meslekten varsayılan requiresSkills alır ve override edilebilir',
      (tester) async {
        final employer = AppUser(
          uid: 'emp-sk',
          role: UserRole.employer,
          fullName: 'Mehmet Kaya',
          email: 'kaya@mail.com',
          isSubscribed: true,
          subscriptionEnd: DateTime.now().add(const Duration(days: 30)),
        );
        final jobsRepo = FakeJobsRepository();
        final jobsCubit = JobsCubit(jobsRepository: jobsRepo);
        final dailyCubit = DailyJobsCubit(
          dailyJobsRepository: FakeDailyJobsRepository(),
        );
        final profCubit = ProfessionsCubit(
          professionsRepository: FakeProfessionsRepository(),
        );

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider.value(value: jobsCubit),
              BlocProvider.value(value: dailyCubit),
              BlocProvider.value(value: profCubit),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: EmployerJobFormPage(user: employer),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Başlangıçta Switch kapalı ve aranan programlar gizli
        expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
        expect(find.text(AppStrings.jobRequiredSkillsLabel), findsNothing);

        // Yazılım Geliştirici seç -> Switch otomatik açılır
        await tester.tap(find.byType(DropdownButtonFormField<String>).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Yazılım Geliştirici').last);
        await tester.pumpAndSettle();

        expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
        expect(find.text(AppStrings.jobRequiredSkillsLabel), findsOneWidget);

        // Alt kategori seç
        await tester.tap(find.byType(DropdownButtonFormField<String>).at(1));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Mobil Uygulama Geliştirici').last);
        await tester.pumpAndSettle();

        // Zorunlu alanları + opsiyonel programları doldur
        await tester.enterText(
          find.widgetWithText(TextFormField, AppStrings.jobTitleHint),
          'Flutter Uzmanı',
        );
        await tester.ensureVisible(
          find.widgetWithText(TextFormField, AppStrings.jobRequiredSkillsHint),
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, AppStrings.jobRequiredSkillsHint),
          'Flutter, Dart, Firebase',
        );
        await tester.ensureVisible(
          find.widgetWithText(TextFormField, AppStrings.jobDetailHint),
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, AppStrings.jobDetailHint),
          'Mobil uygulama geliştirme',
        );

        await tester.tap(find.text(AppStrings.publishJobButton));
        await tester.pumpAndSettle();

        expect(jobsRepo.jobs.length, 1);
        expect(jobsRepo.jobs.first.requiresSkills, isTrue);
        expect(jobsRepo.jobs.first.requiredSkills, 'Flutter, Dart, Firebase');
      },
    );

    testWidgets(
      'JobCard, DailyJobCard, JobDetailPage ve DailyJobDetailPage requiresSkills bilgisini gösterir',
      (tester) async {
        const seeker = AppUser(
          uid: 'js-det',
          role: UserRole.jobSeeker,
          fullName: 'Ayşe Demir',
          email: 'ayse@mail.com',
        );
        final normalJob = JobPosting(
          id: 'j-det',
          ownerUid: 'emp-1',
          title: 'Senior Flutter',
          description: 'Detay',
          profession: 'yazilim_gelistirici',
          subProfession: 'yazilim_gelistirici.mobil',
          tags: const ['yazilim_gelistirici', 'yazilim_gelistirici.mobil'],
          jobType: JobType.fullTime,
          requiresSkills: true,
          requiredSkills: 'Flutter, Bloc',
        );
        final dailyJob = DailyJob(
          id: 'd-det',
          ownerUid: 'emp-1',
          title: 'Excel Raporlama',
          profession: 'ofis_idari',
          subProfession: 'ofis_idari.veri_girisi',
          tags: const ['ofis_idari', 'ofis_idari.veri_girisi'],
          dailyBudget: 2000,
          requiresSkills: true,
          requiredSkills: 'Excel, Power BI',
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: Column(
                children: [
                  JobCard(job: normalJob, professionLabel: 'Yazılım'),
                  DailyJobCard(job: dailyJob, professionLabel: 'Ofis'),
                ],
              ),
            ),
          ),
        );
        expect(find.text(AppStrings.jobRequiresSkillsBadge), findsNWidgets(2));

        final appsCubit = ApplicationsCubit(
          applicationsRepository: FakeApplicationsRepository(),
        );
        final cvCubit = CvCubit(cvRepository: FakeCvRepository());
        final dailyCubit = DailyJobsCubit(
          dailyJobsRepository: FakeDailyJobsRepository(),
        );
        final authCubit = AuthCubit(authRepository: FakeAuthRepository());
        final employersCubit = EmployersCubit(
          employersRepository: FakeEmployersRepository(),
        );
        final notifCubit = NotificationsCubit(
          notificationsRepository: FakeNotificationsRepository(),
        );

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider.value(value: appsCubit),
              BlocProvider.value(value: cvCubit),
              BlocProvider.value(value: dailyCubit),
              BlocProvider.value(value: authCubit),
              BlocProvider.value(value: employersCubit),
              BlocProvider.value(value: notifCubit),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: JobDetailPage(
                job: normalJob,
                currentUser: seeker,
                professionLabel: 'Yazılım',
              ),
            ),
          ),
        );
        expect(find.text(AppStrings.jobRequiresSkillsBadge), findsOneWidget);
        expect(find.text('Flutter, Bloc'), findsOneWidget);

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider.value(value: appsCubit),
              BlocProvider.value(value: dailyCubit),
              BlocProvider.value(value: authCubit),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: DailyJobDetailPage(
                job: dailyJob,
                currentUser: seeker,
                professionLabel: 'Ofis',
              ),
            ),
          ),
        );
        expect(find.text(AppStrings.jobRequiresSkillsBadge), findsOneWidget);
        expect(find.text('Excel, Power BI'), findsOneWidget);
      },
    );
  });
}
