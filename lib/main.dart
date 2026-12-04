import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/config/app_env.dart';
import 'core/config/firebase_config.dart';
import 'core/constants/strings.dart';
import 'core/routing/app_router.dart';
import 'core/services/jobs_local_cache.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/date_formatter.dart';
import 'features/applications/cubit/applications_cubit.dart';
import 'features/applications/data/repositories/applications_repository.dart';
import 'features/applications/data/repositories/firestore_applications_repository.dart';
import 'features/auth/cubit/auth_cubit.dart';
import 'features/auth/data/repositories/auth_repository.dart';
import 'features/auth/data/repositories/firebase_auth_repository.dart';
import 'features/campaigns/cubit/campaigns_cubit.dart';
import 'features/campaigns/data/repositories/campaigns_repository.dart';
import 'features/campaigns/data/repositories/firestore_campaigns_repository.dart';
import 'features/cv/cubit/cv_cubit.dart';
import 'features/cv/data/repositories/cv_repository.dart';
import 'features/cv/data/repositories/firestore_cv_repository.dart';
import 'features/daily_jobs/cubit/daily_jobs_cubit.dart';
import 'features/daily_jobs/data/repositories/daily_jobs_repository.dart';
import 'features/daily_jobs/data/repositories/firestore_daily_jobs_repository.dart';
import 'features/employers/cubit/employers_cubit.dart';
import 'features/employers/data/repositories/employers_repository.dart';
import 'features/employers/data/repositories/firestore_employers_repository.dart';
import 'features/jobs/cubit/jobs_cubit.dart';
import 'features/jobs/data/repositories/firestore_jobs_repository.dart';
import 'features/jobs/data/repositories/jobs_repository.dart';
import 'features/notifications/cubit/notifications_cubit.dart';
import 'features/notifications/data/repositories/firestore_notifications_repository.dart';
import 'features/notifications/data/repositories/notifications_repository.dart';
import 'features/professions/cubit/professions_cubit.dart';
import 'features/professions/data/repositories/firestore_professions_repository.dart';
import 'features/professions/data/repositories/professions_repository.dart';
import 'features/profile/cubit/profile_cubit.dart';
import 'features/profile/data/repositories/firebase_profile_repository.dart';
import 'features/profile/data/repositories/profile_repository.dart';
import 'features/reports/cubit/reports_cubit.dart';
import 'features/reports/data/repositories/firestore_reports_repository.dart';
import 'features/reports/data/repositories/reports_repository.dart';
import 'features/settings/cubit/settings_cubit.dart';
import 'features/settings/data/repositories/firebase_settings_repository.dart';
import 'features/settings/data/repositories/settings_repository.dart';

/// KİK App giriş noktası.
///
/// Ortam değişkenlerini yükler, Türkçe tarih biçimlendirmesini başlatır,
/// Firebase bağlantısını [FirebaseConfig] üzerinden kurar ve üst seviye
/// [MultiBlocProvider] ile uygulamayı ayağa kaldırır.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppEnv.load();
  await AppDateFormatter.init();

  try {
    await FirebaseConfig.initialize();
  } catch (error) {
    debugPrint('Firebase başlatılamadı: $error');
  }

  runApp(const KikApp());
}

/// Uygulama genelinde kullanılan Repository bağımlılıkları paketi.
///
/// Üretimde varsayılan Firebase/Firestore implementasyonları kullanılır;
/// widget testlerinde sahte/bellek içi implementasyonlar enjekte edilebilir.
class AppDependencies {
  const AppDependencies({
    this.authRepository,
    this.professionsRepository,
    this.profileRepository,
    this.cvRepository,
    this.settingsRepository,
    this.jobsRepository,
    this.dailyJobsRepository,
    this.applicationsRepository,
    this.notificationsRepository,
    this.campaignsRepository,
    this.employersRepository,
    this.reportsRepository,
    this.jobsLocalCache,
  });

  final AuthRepository? authRepository;
  final ProfessionsRepository? professionsRepository;
  final ProfileRepository? profileRepository;
  final CvRepository? cvRepository;
  final SettingsRepository? settingsRepository;
  final JobsRepository? jobsRepository;
  final DailyJobsRepository? dailyJobsRepository;
  final ApplicationsRepository? applicationsRepository;
  final NotificationsRepository? notificationsRepository;
  final CampaignsRepository? campaignsRepository;
  final EmployersRepository? employersRepository;
  final ReportsRepository? reportsRepository;
  final JobsLocalCache? jobsLocalCache;
}

class KikApp extends StatelessWidget {
  const KikApp({
    super.key,
    this.dependencies = const AppDependencies(),
    this.initializeAuth = true,
    this.requireEmailVerification,
  });

  final AppDependencies dependencies;
  final bool initializeAuth;
  final bool? requireEmailVerification;

  @override
  Widget build(BuildContext context) {
    final authRepo = dependencies.authRepository ?? FirebaseAuthRepository();
    final professionsRepo =
        dependencies.professionsRepository ?? FirestoreProfessionsRepository();
    final profileRepo =
        dependencies.profileRepository ?? FirebaseProfileRepository();
    final cvRepo = dependencies.cvRepository ?? FirestoreCvRepository();
    final settingsRepo = dependencies.settingsRepository ??
        FirebaseSettingsRepository(authRepository: authRepo);
    final jobsRepo = dependencies.jobsRepository ?? FirestoreJobsRepository();
    final dailyJobsRepo =
        dependencies.dailyJobsRepository ?? FirestoreDailyJobsRepository();
    final applicationsRepo = dependencies.applicationsRepository ??
        FirestoreApplicationsRepository();
    final notificationsRepo = dependencies.notificationsRepository ??
        FirestoreNotificationsRepository();
    final campaignsRepo =
        dependencies.campaignsRepository ?? FirestoreCampaignsRepository();
    final employersRepo =
        dependencies.employersRepository ?? FirestoreEmployersRepository();
    final reportsRepo =
        dependencies.reportsRepository ?? FirestoreReportsRepository();
    final jobsCache =
        dependencies.jobsLocalCache ?? const SecureJobsLocalCache();

    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthCubit>(
          create: (_) {
            final cubit = AuthCubit(
              authRepository: authRepo,
              requireEmailVerification:
                  requireEmailVerification ?? AppEnv.requireEmailVerification,
            );
            if (initializeAuth) {
              cubit.initialize();
            }
            return cubit;
          },
        ),
        BlocProvider<ProfessionsCubit>(
          create: (_) =>
              ProfessionsCubit(professionsRepository: professionsRepo),
        ),
        BlocProvider<ProfileCubit>(
          create: (_) => ProfileCubit(profileRepository: profileRepo),
        ),
        BlocProvider<CvCubit>(
          create: (_) => CvCubit(cvRepository: cvRepo),
        ),
        BlocProvider<SettingsCubit>(
          create: (_) => SettingsCubit(settingsRepository: settingsRepo),
        ),
        BlocProvider<JobsCubit>(
          create: (_) => JobsCubit(
            jobsRepository: jobsRepo,
            localCache: jobsCache,
          ),
        ),
        BlocProvider<DailyJobsCubit>(
          create: (_) => DailyJobsCubit(
            dailyJobsRepository: dailyJobsRepo,
            localCache: jobsCache,
          ),
        ),
        BlocProvider<ApplicationsCubit>(
          create: (_) =>
              ApplicationsCubit(applicationsRepository: applicationsRepo),
        ),
        BlocProvider<NotificationsCubit>(
          create: (_) =>
              NotificationsCubit(notificationsRepository: notificationsRepo),
        ),
        BlocProvider<CampaignsCubit>(
          create: (_) => CampaignsCubit(campaignsRepository: campaignsRepo),
        ),
        BlocProvider<EmployersCubit>(
          create: (_) => EmployersCubit(employersRepository: employersRepo),
        ),
        BlocProvider<ReportsCubit>(
          create: (_) => ReportsCubit(reportsRepository: reportsRepo),
        ),
      ],
      child: MaterialApp(
        title: AppStrings.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const AppRouter(),
      ),
    );
  }
}
