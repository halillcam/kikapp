import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kikapp/core/config/subscription_plans.dart';
import 'package:kikapp/core/constants/strings.dart';
import 'package:kikapp/core/theme/app_theme.dart';
import 'package:kikapp/core/utils/date_formatter.dart';
import 'package:kikapp/core/widgets/app_bottom_nav_bar.dart';
import 'package:kikapp/core/widgets/campaign_card.dart';
import 'package:kikapp/features/applications/cubit/applications_cubit.dart';
import 'package:kikapp/features/applications/data/models/applicant_snapshot.dart';
import 'package:kikapp/features/applications/data/models/application_job_type.dart';
import 'package:kikapp/features/applications/data/models/application_status.dart';
import 'package:kikapp/features/applications/data/models/job_application.dart';
import 'package:kikapp/features/auth/cubit/auth_cubit.dart';
import 'package:kikapp/features/auth/data/models/app_user.dart';
import 'package:kikapp/features/auth/data/models/auth_session_user.dart';
import 'package:kikapp/features/auth/data/models/listing_consent.dart';
import 'package:kikapp/features/auth/data/models/user_role.dart';
import 'package:kikapp/features/campaigns/data/models/campaign.dart';
import 'package:kikapp/features/campaigns/data/models/campaign_quota.dart';
import 'package:kikapp/features/cv/data/models/user_cv.dart';
import 'package:kikapp/features/cv/data/models/work_experience.dart';
import 'package:kikapp/features/daily_jobs/cubit/daily_jobs_cubit.dart';
import 'package:kikapp/features/daily_jobs/data/models/daily_job.dart';
import 'package:kikapp/features/employers/cubit/employers_cubit.dart';
import 'package:kikapp/features/employers/presentation/pages/employer_account_page.dart';
import 'package:kikapp/features/employers/presentation/pages/employer_job_form_page.dart';
import 'package:kikapp/features/employers/presentation/pages/employer_my_jobs_page.dart';
import 'package:kikapp/features/employers/presentation/pages/job_applicants_page.dart';
import 'package:kikapp/features/employers/presentation/pages/registered_job_seekers_page.dart';
import 'package:kikapp/features/jobs/cubit/jobs_cubit.dart';
import 'package:kikapp/features/jobs/data/models/job_posting.dart';
import 'package:kikapp/features/jobs/data/models/job_status.dart';
import 'package:kikapp/features/jobs/data/models/job_type.dart';
import 'package:kikapp/features/professions/cubit/professions_cubit.dart';
import 'package:kikapp/features/profile/cubit/profile_cubit.dart';
import 'package:kikapp/features/settings/cubit/settings_cubit.dart';
import 'package:kikapp/main.dart';

import '../helpers/fake_repositories.dart';

void main() {
  setUpAll(() async {
    await AppDateFormatter.init();
  });

  group('Faz 5 Employer Flows (Screens 18-23, 26-27, 29)', () {
    testWidgets(
      'unsubscribed employer sees plan popup (18), completes mock payment (19), and unlocks create job',
      (tester) async {
        const unsubscribedEmployer = AppUser(
          uid: 'emp-1',
          role: UserRole.employer,
          fullName: 'Mehmet Kaya',
          companyTitle: 'Kaya Teknoloji A.Ş.',
          contactInfo: '0532 111 22 33',
          email: 'kaya@mail.com',
          isSubscribed: false,
        );

        final authRepo = FakeAuthRepository(
          session: const AuthSessionUser(
            uid: 'emp-1',
            email: 'kaya@mail.com',
            emailVerified: true,
          ),
          user: unsubscribedEmployer,
        );
        final profileRepo = FakeProfileRepository(
          user: unsubscribedEmployer,
          onUserUpdated: (updated) => authRepo.user = updated,
        );

        await tester.pumpWidget(
          KikApp(
            dependencies: createFakeAppDependencies(
              auth: authRepo,
              profile: profileRepo,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Ekran 18 popup açılmış olmalı
        expect(find.text(AppStrings.selectPlanHeading), findsOneWidget);

        // İlk paketi seç -> Ekran 19 Ödeme ekranı
        await tester.tap(find.text(AppStrings.selectPlanButton).first);
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.paymentTitle), findsOneWidget);
        expect(find.text(AppStrings.mockPaymentNotice), findsOneWidget);

        // Abone Ol -> Mock aktivasyon + başarı ekranı
        await tester.tap(find.text(AppStrings.subscribeButton));
        await tester.pumpAndSettle();
        expect(profileRepo.user.hasActiveSubscription, isTrue);
        expect(find.text(AppStrings.subscriptionActiveTitle), findsOneWidget);

        // Başarı ekranından İlan Ver -> İlan oluşturma ekranı (Ekran 20) açılır
        await tester.tap(find.text(AppStrings.postJobButton));
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.createJobTitle), findsOneWidget);
      },
    );

    testWidgets(
      'EmployerMyJobsPage switches 3 tabs, shows applicant count, and toggles job close/reopen dialog',
      (tester) async {
        final employer = AppUser(
          uid: 'emp-1',
          role: UserRole.employer,
          fullName: 'Mehmet Kaya',
          companyTitle: 'Kaya A.Ş.',
          email: 'kaya@mail.com',
          isSubscribed: true,
          subscriptionPlan: SubscriptionPlans.proMonthly.id,
          subscriptionEnd: DateTime.now().add(const Duration(days: 20)),
        );

        final jobsRepo = FakeJobsRepository(
          jobs: [
            JobPosting(
              id: 'job-pt-1',
              ownerUid: 'emp-1',
              title: 'Yarı Zamanlı Barista',
              subtitle: 'Kafe ekibi',
              description: 'Hafta sonu destek',
              salaryRange: '₺25.000',
              profession: 'hizmet',
              subProfession: 'hizmet.garson',
              tags: const ['hizmet', 'hizmet.garson'],
              jobType: JobType.partTime,
              status: JobStatus.open,
              createdAt: DateTime(2026, 12, 1),
            ),
            JobPosting(
              id: 'job-ft-1',
              ownerUid: 'emp-1',
              title: 'Flutter Geliştirici',
              subtitle: 'Mobil ekip',
              description: 'Tam zamanlı ürün geliştirme',
              salaryRange: '₺65.000',
              profession: 'yazilim',
              subProfession: 'yazilim.mobil',
              tags: const ['yazilim', 'yazilim.mobil'],
              jobType: JobType.fullTime,
              status: JobStatus.open,
              createdAt: DateTime(2026, 12, 1),
            ),
          ],
        );
        final dailyRepo = FakeDailyJobsRepository(
          jobs: [
            DailyJob(
              id: 'daily-1',
              ownerUid: 'emp-1',
              title: 'Acil Moto Kurye',
              profession: 'kurye',
              subProfession: 'kurye.moto',
              tags: const ['kurye', 'kurye.moto'],
              dailyBudget: 1800,
              location: 'Kadıköy',
              timeRange: '09:00 - 18:00',
              status: JobStatus.open,
              createdAt: DateTime(2026, 12, 1),
            ),
          ],
        );
        final appsRepo = FakeApplicationsRepository(
          applications: const [
            JobApplication(
              id: 'daily-1_js1',
              jobId: 'daily-1',
              jobType: ApplicationJobType.daily,
              applicantUid: 'js1',
              employerUid: 'emp-1',
              jobTitle: 'Acil Moto Kurye',
              applicantName: 'Ali Yılmaz',
            ),
            JobApplication(
              id: 'job-pt-1_js2',
              jobId: 'job-pt-1',
              jobType: ApplicationJobType.normal,
              applicantUid: 'js2',
              employerUid: 'emp-1',
              jobTitle: 'Yarı Zamanlı Barista',
              applicantName: 'Veli Can',
            ),
          ],
        );

        final jobsCubit = JobsCubit(jobsRepository: jobsRepo);
        final dailyJobsCubit = DailyJobsCubit(dailyJobsRepository: dailyRepo);
        final appsCubit = ApplicationsCubit(applicationsRepository: appsRepo);
        final profCubit = ProfessionsCubit(
          professionsRepository: FakeProfessionsRepository(),
        );
        addTearDown(() async {
          await jobsCubit.close();
          await dailyJobsCubit.close();
          await appsCubit.close();
          await profCubit.close();
        });

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider.value(value: jobsCubit),
              BlocProvider.value(value: dailyJobsCubit),
              BlocProvider.value(value: appsCubit),
              BlocProvider.value(value: profCubit),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: EmployerMyJobsPage(user: employer),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Varsayılan sekme: Günlük İşler + 1 başvuru sayısı
        expect(find.text('Acil Moto Kurye'), findsOneWidget);
        expect(find.text(AppStrings.applicantCountText(1)), findsOneWidget);
        expect(find.text(AppStrings.jobStatusOpen), findsAtLeastNWidgets(1));

        // 3 nokta menüsü -> İlanı Kapat -> Onayla -> Kapalı olur
        await tester.tap(find.byIcon(Icons.more_vert).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text(AppStrings.closeJobAction));
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.closeJobConfirmTitle), findsOneWidget);

        await tester.tap(find.text(AppStrings.closeJobAction).last);
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.jobStatusClosed), findsOneWidget);

        // 3 nokta menüsü -> Yeniden Yayınla
        await tester.tap(find.byIcon(Icons.more_vert).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text(AppStrings.reopenJobAction));
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.reopenJobConfirmTitle), findsOneWidget);
        await tester.tap(find.text(AppStrings.reopenJobAction).last);
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.jobStatusOpen), findsOneWidget);

        // Part time & Full time sekmeleri
        await tester.tap(find.text(AppStrings.partTimeLabel));
        await tester.pumpAndSettle();
        expect(find.text('Yarı Zamanlı Barista'), findsOneWidget);

        await tester.tap(find.text(AppStrings.fullTimeLabel));
        await tester.pumpAndSettle();
        expect(find.text('Flutter Geliştirici'), findsOneWidget);
      },
    );

    testWidgets(
      'EmployerJobFormPage switches dynamic Daily fields (+) and locks category/type in edit mode',
      (tester) async {
        final employer = AppUser(
          uid: 'emp-1',
          role: UserRole.employer,
          fullName: 'Mehmet Kaya',
          companyTitle: 'Kaya A.Ş.',
          email: 'kaya@mail.com',
          isSubscribed: true,
        );

        final jobsCubit = JobsCubit(jobsRepository: FakeJobsRepository());
        final dailyJobsCubit =
            DailyJobsCubit(dailyJobsRepository: FakeDailyJobsRepository());
        final profCubit = ProfessionsCubit(
          professionsRepository: FakeProfessionsRepository(),
        );
        addTearDown(() async {
          await jobsCubit.close();
          await dailyJobsCubit.close();
          await profCubit.close();
        });

        // 1. Oluşturma modu: Normal -> Günlük İş dinamik alan değişimi ve '+' gereksinim
        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider.value(value: jobsCubit),
              BlocProvider.value(value: dailyJobsCubit),
              BlocProvider.value(value: profCubit),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: EmployerJobFormPage(
                user: employer,
                initialKind: EmployerFormJobKind.fullTime,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(AppStrings.salaryRangeLabel), findsOneWidget);
        expect(find.text(AppStrings.dailyBudgetRequiredLabel), findsNothing);

        await tester.ensureVisible(find.text(AppStrings.dailyJobLabel));
        await tester.tap(find.text(AppStrings.dailyJobLabel));
        await tester.pumpAndSettle();

        expect(find.text(AppStrings.dailyBudgetRequiredLabel), findsOneWidget);
        expect(find.text(AppStrings.salaryRangeLabel), findsNothing);

        await tester.ensureVisible(find.text(AppStrings.addRequirementButton));
        await tester.tap(find.text(AppStrings.addRequirementButton));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text(AppStrings.addRequirementButton));
        await tester.tap(find.text(AppStrings.addRequirementButton));
        await tester.pumpAndSettle();
        expect(
          find.byTooltip(AppStrings.removeRequirementTooltip),
          findsNWidgets(2),
        );

        // 2. Düzenleme modu: meslek, alt kategori ve ilan tipi kilit ikonuyla salt okunur
        const existingJob = JobPosting(
          id: 'job-edit-1',
          ownerUid: 'emp-1',
          title: 'Kıdemli Flutter Uzmanı',
          subtitle: 'Uzaktan',
          description: 'Detaylı iş tanımı',
          salaryRange: '₺60.000 - ₺80.000',
          profession: 'yazilim',
          subProfession: 'yazilim.mobil',
          tags: ['yazilim', 'yazilim.mobil'],
          jobType: JobType.fullTime,
        );

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider.value(value: jobsCubit),
              BlocProvider.value(value: dailyJobsCubit),
              BlocProvider.value(value: profCubit),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: EmployerJobFormPage(
                user: employer,
                existingNormalJob: existingJob,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(AppStrings.editJobTitle), findsOneWidget);
        expect(find.text(AppStrings.editJobCategoryLockedNote), findsOneWidget);
        // Uyarı bandı (1) + 3 kilitli alan = 4 kilit ikonu
        expect(find.byIcon(Icons.lock_outline), findsNWidgets(4));
      },
    );

    testWidgets(
      'JobApplicantsPage enforces pending-applicant exit rule and requires feedback on approve/reject',
      (tester) async {
        final normalPending = JobApplication(
          id: 'job-1_js1',
          jobId: 'job-1',
          jobType: ApplicationJobType.normal,
          applicantUid: 'js1',
          employerUid: 'emp-1',
          jobTitle: 'Mobil Geliştirici',
          applicantName: 'Ayşe Demir',
          cvSnapshot: UserCv(
            uid: 'js1',
            ad: 'Ayşe',
            soyad: 'Demir',
            telefon: '0532 000 11 22',
            mail: 'ayse@mail.com',
            son3Is: const [
              WorkExperience(
                profession: 'yazilim',
                subProfession: 'yazilim.mobil',
                company: 'ABC Yazılım',
                duration: '2 yıl',
                skills: 'Flutter, Dart',
              ),
            ],
          ).toSnapshotMap(),
          status: ApplicationStatus.pending,
          createdAt: DateTime(2026, 12, 1),
        );

        const dailyPending = JobApplication(
          id: 'job-1_js2',
          jobId: 'job-1',
          jobType: ApplicationJobType.daily,
          applicantUid: 'js2',
          employerUid: 'emp-1',
          jobTitle: 'Mobil Geliştirici',
          applicantName: 'Can Kaya',
          applicantSnapshot: ApplicantSnapshot(
            fullName: 'Can Kaya',
            phone: '0533 999 88 77',
            professions: ['yazilim'],
          ),
          status: ApplicationStatus.pending,
        );

        final appsRepo = FakeApplicationsRepository(
          applications: [normalPending, dailyPending],
        );
        final appsCubit = ApplicationsCubit(applicationsRepository: appsRepo);
        final profCubit = ProfessionsCubit(
          professionsRepository: FakeProfessionsRepository(),
        );
        addTearDown(() async {
          await appsCubit.close();
          await profCubit.close();
        });

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider.value(value: appsCubit),
              BlocProvider.value(value: profCubit),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: Builder(
                builder: (context) => Scaffold(
                  body: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const JobApplicantsPage(
                            employerUid: 'emp-1',
                            jobId: 'job-1',
                            jobTitle: 'Mobil Geliştirici',
                            jobCategorySummary: 'Yazılım › Mobil · Full time',
                            isOpen: true,
                          ),
                        ),
                      );
                    },
                    child: const Text('Başvuranları Aç'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Başvuranları Aç'));
        await tester.pumpAndSettle();

        expect(find.text('Ayşe Demir'), findsOneWidget);
        expect(find.text('Can Kaya'), findsOneWidget);
        expect(find.text(AppStrings.pendingApplicantsBanner(2)), findsOneWidget);

        // Bekleyen başvuru varken geri çıkış engellenir
        await tester.tap(find.byIcon(Icons.arrow_back));
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.pendingApplicantsExitTitle), findsOneWidget);

        await tester.tap(find.text(AppStrings.backToApplicantsButton));
        await tester.pumpAndSettle();

        // 1. adayı incele & onayla (boş mesaj doğrulaması + zorunlu mesajla onay)
        await tester.tap(find.text('Ayşe Demir'));
        await tester.pumpAndSettle();
        expect(find.text('ABC Yazılım'), findsOneWidget);

        await tester.tap(find.text(AppStrings.approveButtonLabel));
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.approveApplicationTitle), findsOneWidget);

        // Boş mesaj gönderilemez
        await tester.tap(find.text(AppStrings.approveAndSendButton));
        await tester.pump();
        expect(
          find.text(
            AppStrings.validationFieldRequired(AppStrings.employerFeedbackLabel),
          ),
          findsOneWidget,
        );

        await tester.enterText(
          find.byType(TextFormField),
          'Yarın görüşmeye bekliyoruz.',
        );
        await tester.tap(find.text(AppStrings.approveAndSendButton));
        await tester.pumpAndSettle();

        // Hâlâ 1 bekleyen var -> çıkış yine engelli
        await tester.tap(find.byIcon(Icons.arrow_back));
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.pendingApplicantsExitTitle), findsOneWidget);
        await tester.tap(find.text(AppStrings.backToApplicantsButton));
        await tester.pumpAndSettle();

        // 2. adayı incele & reddet
        await tester.tap(find.text('Can Kaya'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text(AppStrings.rejectButtonLabel));
        await tester.tap(find.text(AppStrings.rejectButtonLabel));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField), 'Pozisyon doldu.');
        await tester.tap(find.text(AppStrings.rejectAndSendButton));
        await tester.pumpAndSettle();

        // Tüm başvurular yanıtlandı -> geri çıkış serbest
        await tester.tap(find.byIcon(Icons.arrow_back));
        await tester.pumpAndSettle();
        expect(find.text('Başvuranları Aç'), findsOneWidget);
      },
    );

    testWidgets(
      'RegisteredJobSeekersPage blocks queries with skeleton view when unsubscribed and shows CV detail when subscribed',
      (tester) async {
        const seeker = AppUser(
          uid: 'js-10',
          role: UserRole.jobSeeker,
          fullName: 'Zeynep Aksoy',
          email: 'zeynep@mail.com',
          phone: '0544 123 45 67',
          professions: ['yazilim'],
          subProfessions: ['yazilim.mobil'],
          consentListing: ListingConsent(accepted: true),
        );
        const seekerCv = UserCv(
          uid: 'js-10',
          ad: 'Zeynep',
          soyad: 'Aksoy',
          telefon: '0544 123 45 67',
          mail: 'zeynep@mail.com',
          son3Is: [
            WorkExperience(
              profession: 'yazilim',
              company: 'Tech Corp',
              duration: '3 yıl',
              skills: 'Dart',
            ),
          ],
        );

        final employersRepo = FakeEmployersRepository(
          users: const [seeker],
          cvs: const {'js-10': seekerCv},
        );
        final employersCubit =
            EmployersCubit(employersRepository: employersRepo);
        final profCubit = ProfessionsCubit(
          professionsRepository: FakeProfessionsRepository(),
        );
        final profileCubit =
            ProfileCubit(profileRepository: FakeProfileRepository());
        final authCubit = AuthCubit(authRepository: FakeAuthRepository());
        addTearDown(() async {
          await employersCubit.close();
          await profCubit.close();
          await profileCubit.close();
          await authCubit.close();
        });

        const unsubscribed = AppUser(
          uid: 'emp-1',
          role: UserRole.employer,
          fullName: 'Mehmet Kaya',
          isSubscribed: false,
        );

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider.value(value: employersCubit),
              BlocProvider.value(value: profCubit),
              BlocProvider.value(value: profileCubit),
              BlocProvider.value(value: authCubit),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const RegisteredJobSeekersPage(user: unsubscribed),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(AppStrings.subscriptionLockedJobSeekersTitle),
          findsOneWidget,
        );
        expect(find.text(AppStrings.viewPlansButton), findsOneWidget);
        expect(employersRepo.fetchCalls, 0);

        // Abone olunca gerçek liste ve aday CV detayı açılır
        final subscribed = unsubscribed.copyWith(
          isSubscribed: true,
          subscriptionPlan: SubscriptionPlans.starterMonthly.id,
          subscriptionEnd: DateTime.now().add(const Duration(days: 30)),
        );

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider.value(value: employersCubit),
              BlocProvider.value(value: profCubit),
              BlocProvider.value(value: profileCubit),
              BlocProvider.value(value: authCubit),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: RegisteredJobSeekersPage(user: subscribed),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(employersRepo.fetchCalls, greaterThanOrEqualTo(1));
        expect(find.text('Zeynep Aksoy'), findsOneWidget);

        await tester.tap(find.text('Zeynep Aksoy'));
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.candidateDetailTitle), findsOneWidget);
        expect(find.text('Tech Corp'), findsOneWidget);
      },
    );

    testWidgets(
      'EmployerAccountPage navigates to employer UpdateUserInfoPage and SettingsPage without Privacy section',
      (tester) async {
        final employer = AppUser(
          uid: 'emp-1',
          role: UserRole.employer,
          fullName: 'Mehmet Kaya',
          companyTitle: 'Kaya Mühendislik',
          contactInfo: '0532 555 66 77',
          email: 'kaya@mail.com',
          isSubscribed: true,
          subscriptionPlan: SubscriptionPlans.businessQuarterly.id,
          subscriptionEnd: DateTime.now().add(const Duration(days: 60)),
        );

        final authCubit = AuthCubit(authRepository: FakeAuthRepository(user: employer));
        final profileCubit = ProfileCubit(
          profileRepository: FakeProfileRepository(user: employer),
        );
        final settingsCubit = SettingsCubit(
          settingsRepository: FakeSettingsRepository(
            settings: FakeSettingsRepository().settings.copyWith(
                  uid: employer.uid,
                  role: UserRole.employer,
                ),
          ),
        );
        addTearDown(() async {
          await authCubit.close();
          await profileCubit.close();
          await settingsCubit.close();
        });

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider.value(value: authCubit),
              BlocProvider.value(value: profileCubit),
              BlocProvider.value(value: settingsCubit),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: EmployerAccountPage(user: employer),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Kaya Mühendislik'), findsAtLeastNWidgets(1));
        expect(find.text(SubscriptionPlans.businessQuarterly.name), findsOneWidget);
        expect(find.text(AppStrings.accountSecurityCardTitle), findsOneWidget);

        // Firma Bilgileri -> Madde 17 iş veren güncelleme ekranı
        await tester.tap(find.text(AppStrings.update));
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.companyInfoCardTitle), findsOneWidget);
        expect(find.text(AppStrings.companyTitleLabel), findsOneWidget);
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        // Ayarlar -> İş veren için Gizlilik (KVKK rıza) bölümü yok
        await tester.tap(find.byIcon(Icons.settings_outlined));
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.settingsNotificationsSection), findsOneWidget);
        expect(find.text(AppStrings.settingsPrivacySection), findsNothing);
      },
    );
  });

  group('Faz 5 Campaign Partner Flows (Screens 32-34)', () {
    testWidgets(
      'MyCampaignsPage shows quota bar without bottom nav, CreateCampaignPage shows live CampaignCard preview, and DeleteCampaignDialog keeps quota unrefunded',
      (tester) async {
        const partnerUser = AppUser(
          uid: 'cp-1',
          role: UserRole.campaignPartner,
          companyName: 'Tatlı Park',
          email: 'partner@mail.com',
        );

        final initialCampaign = Campaign(
          id: 'c-1',
          ownerUid: 'cp-1',
          companyName: 'Tatlı Park',
          product: 'Baklavalarda',
          discountPercent: 15,
          endDate: DateTime.now().add(const Duration(days: 10)),
        );

        final campaignsRepo = FakeCampaignsRepository(
          campaigns: [initialCampaign],
          quota: CampaignQuota.fromCount(
            monthKey: AppDateFormatter.formatUtcMonthKey(DateTime.now()),
            count: 1,
          ),
        );

        await tester.pumpWidget(
          KikApp(
            dependencies: createFakeAppDependencies(
              auth: FakeAuthRepository(
                session: const AuthSessionUser(
                  uid: 'cp-1',
                  email: 'partner@mail.com',
                  emailVerified: true,
                ),
                user: partnerUser,
              ),
              campaigns: campaignsRepo,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Alt menü yok, çıkış ikonu var, kota 1 / 3
        expect(find.byType(AppBottomNavBar), findsNothing);
        expect(find.byIcon(Icons.logout_outlined), findsOneWidget);
        expect(find.text('1 / 3'), findsOneWidget);
        expect(find.text('Baklavalarda %15 indirim'), findsOneWidget);

        // Kampanya Oluştur (Ekran 33) -> canlı CampaignCard önizlemesi + yayınlama
        await tester.tap(find.text(AppStrings.emptyMyCampaignsAction));
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.createCampaignTitle), findsOneWidget);

        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(1), 'Tüm kahvelerde');
        await tester.enterText(fields.at(2), '25');
        await tester.pump();

        expect(find.byType(CampaignCard), findsOneWidget);
        expect(find.text('Tüm kahvelerde %25 indirim'), findsOneWidget);
        expect(find.text('%25'), findsOneWidget);

        // Tarih seçici aç ve onayla (varsayılan +7 gün)
        await tester.tap(fields.at(3));
        await tester.pumpAndSettle();
        await tester.tap(find.text(AppStrings.confirm));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text(AppStrings.publishCampaignButton));
        await tester.tap(find.text(AppStrings.publishCampaignButton));
        await tester.pumpAndSettle();

        // Kampanya oluşturuldu, kota 2 / 3 oldu
        expect(find.text('2 / 3'), findsOneWidget);
        expect(find.text('Tüm kahvelerde %25 indirim'), findsOneWidget);

        // Kampanya Silme Dialog'u (Ekran 34): hak iade edilmez uyarısı + silme kotayı azaltmaz
        await tester.tap(find.text(AppStrings.delete).first);
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.deleteCampaignConfirmTitle), findsOneWidget);
        expect(
          find.textContaining(AppStrings.deleteCampaignConfirmBody),
          findsOneWidget,
        );

        await tester.tap(find.text(AppStrings.delete).last);
        await tester.pumpAndSettle();

        expect(find.text('2 / 3'), findsOneWidget);
      },
    );

    testWidgets(
      'MyCampaignsPage disables Create Campaign button when monthly quota is exhausted (3 / 3)',
      (tester) async {
        const partnerUser = AppUser(
          uid: 'cp-1',
          role: UserRole.campaignPartner,
          companyName: 'Tatlı Park',
          email: 'partner@mail.com',
        );

        final campaignsRepo = FakeCampaignsRepository(
          quota: CampaignQuota.fromCount(
            monthKey: AppDateFormatter.formatUtcMonthKey(DateTime.now()),
            count: 3,
          ),
        );

        await tester.pumpWidget(
          KikApp(
            dependencies: createFakeAppDependencies(
              auth: FakeAuthRepository(
                session: const AuthSessionUser(
                  uid: 'cp-1',
                  email: 'partner@mail.com',
                  emailVerified: true,
                ),
                user: partnerUser,
              ),
              campaigns: campaignsRepo,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('3 / 3'), findsOneWidget);
        expect(find.text(AppStrings.campaignQuotaExhausted), findsOneWidget);

        final createButton = tester.widget<ElevatedButton>(
          find.widgetWithText(
            ElevatedButton,
            AppStrings.emptyMyCampaignsAction,
          ),
        );
        expect(createButton.onPressed, isNull);
      },
    );
  });
}
