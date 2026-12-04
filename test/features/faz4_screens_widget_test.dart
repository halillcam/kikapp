import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kikapp/core/constants/strings.dart';
import 'package:kikapp/core/theme/app_theme.dart';
import 'package:kikapp/features/applications/cubit/applications_cubit.dart';
import 'package:kikapp/features/auth/cubit/auth_cubit.dart';
import 'package:kikapp/features/auth/data/models/app_user.dart';
import 'package:kikapp/features/auth/data/models/auth_session_user.dart';
import 'package:kikapp/features/auth/data/models/user_role.dart';
import 'package:kikapp/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:kikapp/features/auth/presentation/pages/register_page.dart';
import 'package:kikapp/features/campaigns/data/models/campaign.dart';
import 'package:kikapp/features/daily_jobs/cubit/daily_jobs_cubit.dart';
import 'package:kikapp/features/daily_jobs/data/models/daily_job.dart';
import 'package:kikapp/features/daily_jobs/presentation/pages/daily_job_detail_page.dart';
import 'package:kikapp/features/jobs/data/models/job_posting.dart';
import 'package:kikapp/features/jobs/data/models/job_type.dart';
import 'package:kikapp/features/notifications/data/models/app_notification.dart';
import 'package:kikapp/features/reports/cubit/reports_cubit.dart';
import 'package:kikapp/features/reports/data/models/report_job_type.dart';
import 'package:kikapp/features/reports/presentation/widgets/report_job_bottom_sheet.dart';
import 'package:kikapp/features/settings/cubit/settings_cubit.dart';
import 'package:kikapp/features/settings/presentation/pages/settings_page.dart';
import 'package:kikapp/main.dart';

import '../helpers/fake_repositories.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('AppRouter & 5-Tab JobSeekerShell', () {
    testWidgets('routes unverified email user to EmailVerificationPage', (
      tester,
    ) async {
      final authRepo = FakeAuthRepository(
        session: const AuthSessionUser(
          uid: 'u-1',
          email: 'test@mail.com',
          emailVerified: false,
        ),
        user: const AppUser(
          uid: 'u-1',
          role: UserRole.jobSeeker,
          fullName: 'Test Kullanıcı',
          email: 'test@mail.com',
        ),
      );

      await tester.pumpWidget(
        KikApp(
          dependencies: createFakeAppDependencies(auth: authRepo),
          requireEmailVerification: true,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.verifyEmailHeading), findsOneWidget);
      expect(find.text(AppStrings.emailVerificationSpamNote), findsOneWidget);
    });

    testWidgets('routes jobSeeker without professions to ProfessionSelectionPage', (
      tester,
    ) async {
      final authRepo = FakeAuthRepository(
        session: const AuthSessionUser(
          uid: 'u-1',
          email: 'test@mail.com',
          emailVerified: true,
        ),
        user: const AppUser(
          uid: 'u-1',
          role: UserRole.jobSeeker,
          fullName: 'Test Kullanıcı',
          email: 'test@mail.com',
        ),
      );

      await tester.pumpWidget(
        KikApp(
          dependencies: createFakeAppDependencies(auth: authRepo),
          requireEmailVerification: true,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.selectProfessionsHeading), findsOneWidget);
      expect(find.text('0/2 seçildi'), findsOneWidget);
    });

    testWidgets(
      'routes ready jobSeeker to 5-tab shell with badges and IndexedStack',
      (tester) async {
        final authRepo = FakeAuthRepository(
          session: const AuthSessionUser(
            uid: 'js-1',
            email: 'ayse@mail.com',
            emailVerified: true,
          ),
          user: const AppUser(
            uid: 'js-1',
            role: UserRole.jobSeeker,
            fullName: 'Ayşe Demir',
            email: 'ayse@mail.com',
            professions: ['yazilim_gelistirici'],
            interestKeys: ['yazilim_gelistirici'],
          ),
        );
        final jobsRepo = FakeJobsRepository(
          jobs: const [
            JobPosting(
              id: 'job-1',
              ownerUid: 'emp-1',
              title: 'Flutter Geliştirici',
              subtitle: 'Mobil uygulama ekibi',
              salaryRange: '₺50.000',
              profession: 'yazilim_gelistirici',
              subProfession: 'yazilim_gelistirici.mobil',
              tags: ['yazilim_gelistirici', 'yazilim_gelistirici.mobil'],
              jobType: JobType.fullTime,
            ),
          ],
        );
        final campaignsRepo = FakeCampaignsRepository(
          hasNew: true,
          campaigns: [
            Campaign(
              id: 'camp-1',
              ownerUid: 'cp-1',
              companyName: 'Tatlı Park',
              product: 'Tüm tatlılarda',
              discountPercent: 10,
              endDate: DateTime.now().add(const Duration(days: 10)),
            ),
          ],
        );
        final notificationsRepo = FakeNotificationsRepository(
          unreadCount: 3,
          notifications: [
            AppNotification(
              id: 'n-1',
              toUid: 'js-1',
              title: 'Başvurunuz onaylandı',
              subtitle: 'Flutter Geliştirici',
              createdAt: DateTime.now(),
              read: false,
            ),
          ],
        );

        await tester.pumpWidget(
          KikApp(
            dependencies: createFakeAppDependencies(
              auth: authRepo,
              jobs: jobsRepo,
              campaigns: campaignsRepo,
              notifications: notificationsRepo,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 5 sekmeli alt menü + okunmamış bildirim sayacı
        expect(find.text(AppStrings.navJobs), findsOneWidget);
        expect(find.text(AppStrings.navMyApplications), findsOneWidget);
        expect(find.text(AppStrings.navCampaigns), findsOneWidget);
        expect(find.text(AppStrings.navNotifications), findsOneWidget);
        expect(find.text(AppStrings.navProfile), findsOneWidget);
        expect(find.text('3'), findsOneWidget);
        expect(find.text('Flutter Geliştirici'), findsOneWidget);

        // Kampanyalar sekmesine geçince görüldü işaretlemesi tetiklenir
        await tester.tap(find.text(AppStrings.navCampaigns));
        await tester.pumpAndSettle();
        expect(campaignsRepo.markedSeen, isTrue);
        expect(find.text(AppStrings.campaignsInfoBanner), findsOneWidget);
        expect(find.text('Tatlı Park'), findsOneWidget);

        // Profil sekmesinde telefon eklenmedi boş durumu görünür
        await tester.tap(find.text(AppStrings.navProfile));
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.addPhoneButton), findsOneWidget);
        expect(find.text(AppStrings.cvCreateButton), findsOneWidget);
      },
    );

    testWidgets('routes employer & campaignPartner to Faz 5 shells', (
      tester,
    ) async {
      final employerAuth = FakeAuthRepository(
        session: const AuthSessionUser(
          uid: 'emp-1',
          email: 'firma@mail.com',
          emailVerified: true,
        ),
        user: const AppUser(
          uid: 'emp-1',
          role: UserRole.employer,
          fullName: 'Mehmet Kaya',
          companyTitle: 'Teknoloji A.Ş.',
          email: 'firma@mail.com',
        ),
      );

      await tester.pumpWidget(
        KikApp(
          key: const ValueKey('employer_app'),
          dependencies: createFakeAppDependencies(auth: employerAuth),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.navMyJobs), findsAtLeastNWidgets(1));
      expect(find.text(AppStrings.selectPlanHeading), findsOneWidget);

      final partnerAuth = FakeAuthRepository(
        session: const AuthSessionUser(
          uid: 'cp-1',
          email: 'partner@mail.com',
          emailVerified: false,
        ),
        user: const AppUser(
          uid: 'cp-1',
          role: UserRole.campaignPartner,
          companyName: 'Tatlı Park',
          email: 'partner@mail.com',
        ),
      );

      await tester.pumpWidget(
        KikApp(
          key: const ValueKey('partner_app'),
          dependencies: createFakeAppDependencies(auth: partnerAuth),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.navMyCampaigns), findsOneWidget);
      expect(find.text(AppStrings.campaignMonthlyQuotaTitle), findsOneWidget);
    });
  });

  group('Critical Screen Interactions', () {
    testWidgets('RegisterPage toggles between İş Arayan and İş Veren forms', (
      tester,
    ) async {
      final authCubit = AuthCubit(authRepository: FakeAuthRepository());
      addTearDown(authCubit.close);

      await tester.pumpWidget(
        BlocProvider.value(
          value: authCubit,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const RegisterPage(),
          ),
        ),
      );

      expect(find.text(AppStrings.registerConsentCheckbox), findsOneWidget);
      expect(find.text(AppStrings.companyTitleLabel), findsNothing);

      await tester.tap(find.text(AppStrings.roleEmployer));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.companyTitleLabel), findsOneWidget);
      expect(find.text(AppStrings.contactInfoLabel), findsOneWidget);
    });

    testWidgets('ForgotPasswordPage enables reset button when email entered', (
      tester,
    ) async {
      final authCubit = AuthCubit(authRepository: FakeAuthRepository());
      addTearDown(authCubit.close);

      await tester.pumpWidget(
        BlocProvider.value(
          value: authCubit,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const ForgotPasswordPage(),
          ),
        ),
      );

      ElevatedButton button() =>
          tester.widget<ElevatedButton>(find.byType(ElevatedButton));

      expect(button().onPressed, isNull);

      await tester.enterText(find.byType(TextFormField), 'user@mail.com');
      await tester.pump();

      expect(button().onPressed, isNotNull);
    });

    testWidgets(
      'DailyJobDetailPage activates apply only after all requirements checked and prompts missing phone',
      (tester) async {
        final authCubit = AuthCubit(authRepository: FakeAuthRepository());
        final dailyJobsCubit =
            DailyJobsCubit(dailyJobsRepository: FakeDailyJobsRepository());
        final applicationsCubit = ApplicationsCubit(
          applicationsRepository: FakeApplicationsRepository(),
        );
        final reportsCubit =
            ReportsCubit(reportsRepository: FakeReportsRepository());
        addTearDown(() async {
          await authCubit.close();
          await dailyJobsCubit.close();
          await applicationsCubit.close();
          await reportsCubit.close();
        });

        const dailyJob = DailyJob(
          id: 'd-1',
          ownerUid: 'emp-1',
          title: 'Moto Kurye',
          profession: 'kurye',
          subProfession: 'kurye.moto',
          tags: ['kurye', 'kurye.moto'],
          dailyBudget: 1500,
          location: 'Kadıköy',
          timeRange: '10:00 - 18:00',
          requirements: ['Motor', 'Kask'],
        );

        const userWithoutPhone = AppUser(
          uid: 'js-1',
          role: UserRole.jobSeeker,
          fullName: 'Ayşe Demir',
          email: 'ayse@mail.com',
        );

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider.value(value: authCubit),
              BlocProvider.value(value: dailyJobsCubit),
              BlocProvider.value(value: applicationsCubit),
              BlocProvider.value(value: reportsCubit),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const DailyJobDetailPage(
                job: dailyJob,
                currentUser: userWithoutPhone,
                professionLabel: 'Kurye',
                subProfessionLabel: 'Moto Kurye',
              ),
            ),
          ),
        );

        ElevatedButton applyButton() =>
            tester.widget<ElevatedButton>(find.byType(ElevatedButton));

        expect(applyButton().onPressed, isNull);

        await tester.ensureVisible(find.text('Motor'));
        await tester.tap(find.text('Motor'));
        await tester.pump();
        expect(applyButton().onPressed, isNull);

        await tester.ensureVisible(find.text('Kask'));
        await tester.tap(find.text('Kask'));
        await tester.pump();
        expect(applyButton().onPressed, isNotNull);

        await tester.tap(find.text(AppStrings.applyDailyJobButton));
        await tester.pumpAndSettle();

        // Kayıtlı ad soyad bilgi satırı, eksik telefon ise giriş alanı olarak açılır
        expect(find.text(AppStrings.applyConfirmTitle), findsOneWidget);
        expect(find.text('Ayşe Demir'), findsOneWidget);
        expect(find.byType(TextFormField), findsOneWidget);
      },
    );

    testWidgets('ReportJobBottomSheet submits selected reason and note', (
      tester,
    ) async {
      final reportsRepo = FakeReportsRepository();
      final reportsCubit = ReportsCubit(reportsRepository: reportsRepo);
      addTearDown(reportsCubit.close);

      await tester.pumpWidget(
        BlocProvider.value(
          value: reportsCubit,
          child: MaterialApp(
            theme: AppTheme.light,
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () => ReportJobBottomSheet.show(
                    context,
                    jobId: 'job-1',
                    jobType: ReportJobType.normal,
                    reporterUid: 'js-1',
                  ),
                  child: const Text('Şikayet Aç'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Şikayet Aç'));
      await tester.pumpAndSettle();

      await tester.tap(find.text(AppStrings.reportReasons.first));
      await tester.pump();
      await tester.enterText(find.byType(TextFormField), 'Yanıltıcı ücret');
      await tester.tap(find.text(AppStrings.send));
      await tester.pumpAndSettle();

      expect(reportsRepo.submitted, hasLength(1));
      expect(reportsRepo.submitted.first.reason, AppStrings.reportReasons.first);
    });

    testWidgets('SettingsPage prompts confirmation before revoking consent', (
      tester,
    ) async {
      final authCubit = AuthCubit(authRepository: FakeAuthRepository());
      final settingsCubit =
          SettingsCubit(settingsRepository: FakeSettingsRepository());
      addTearDown(() async {
        await authCubit.close();
        await settingsCubit.close();
      });

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider.value(value: authCubit),
            BlocProvider.value(value: settingsCubit),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const SettingsPage(uid: 'u-1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.listingConsentSwitchTitle), findsOneWidget);

      // İkinci Switch KVKK gizlilik anahtarıdır
      await tester.tap(find.byType(Switch).last);
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.revokeConsentDialogTitle), findsOneWidget);
    });
  });
}
