import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:kikapp/core/config/subscription_plans.dart';
import 'package:kikapp/core/services/jobs_local_cache.dart';
import 'package:kikapp/features/applications/data/models/applicant_snapshot.dart';
import 'package:kikapp/features/applications/data/models/application_job_type.dart';
import 'package:kikapp/features/applications/data/models/application_status.dart';
import 'package:kikapp/features/applications/data/models/job_application.dart';
import 'package:kikapp/features/applications/data/repositories/applications_repository.dart';
import 'package:kikapp/features/auth/data/models/app_user.dart';
import 'package:kikapp/features/auth/data/models/auth_session_user.dart';
import 'package:kikapp/features/auth/data/models/auth_user_bundle.dart';
import 'package:kikapp/features/auth/data/models/listing_consent.dart';
import 'package:kikapp/features/auth/data/models/user_role.dart';
import 'package:kikapp/features/auth/data/repositories/auth_repository.dart';
import 'package:kikapp/features/campaigns/data/models/campaign.dart';
import 'package:kikapp/features/campaigns/data/models/campaign_quota.dart';
import 'package:kikapp/features/campaigns/data/repositories/campaigns_repository.dart';
import 'package:kikapp/features/cv/data/models/user_cv.dart';
import 'package:kikapp/features/cv/data/repositories/cv_repository.dart';
import 'package:kikapp/features/daily_jobs/data/models/daily_job.dart';
import 'package:kikapp/features/daily_jobs/data/repositories/daily_jobs_repository.dart';
import 'package:kikapp/features/employers/data/repositories/employers_repository.dart';
import 'package:kikapp/features/jobs/data/models/job_posting.dart';
import 'package:kikapp/features/jobs/data/models/job_status.dart';
import 'package:kikapp/features/jobs/data/models/job_type.dart';
import 'package:kikapp/features/jobs/data/repositories/jobs_repository.dart';
import 'package:kikapp/features/notifications/data/models/app_notification.dart';
import 'package:kikapp/features/notifications/data/repositories/notifications_repository.dart';
import 'package:kikapp/features/professions/data/models/profession_catalog.dart';
import 'package:kikapp/features/professions/data/repositories/professions_repository.dart';
import 'package:kikapp/features/profile/data/repositories/profile_repository.dart';
import 'package:kikapp/features/reports/data/models/job_report.dart';
import 'package:kikapp/features/reports/data/models/report_job_type.dart';
import 'package:kikapp/features/reports/data/repositories/reports_repository.dart';
import 'package:kikapp/features/settings/data/models/app_settings.dart';
import 'package:kikapp/features/settings/data/repositories/settings_repository.dart';
import 'package:kikapp/main.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.session, this.user});

  AuthSessionUser? session;
  AppUser? user;
  final _controller = StreamController<AuthSessionUser?>.broadcast();
  bool passwordResetSent = false;

  @override
  Stream<AuthSessionUser?> get authStateChanges => _controller.stream;

  @override
  AuthSessionUser? get currentSession => session;

  @override
  Future<AppUser?> getUserProfile(String uid) async => user;

  @override
  Future<AuthUserBundle> registerEmployer({
    required String fullName,
    required String email,
    required String password,
    required String companyTitle,
    required String contactInfo,
  }) async {
    final s = AuthSessionUser(
      uid: 'emp-1',
      email: email,
      emailVerified: false,
    );
    final u = AppUser(
      uid: 'emp-1',
      role: UserRole.employer,
      fullName: fullName,
      email: email,
      companyTitle: companyTitle,
      contactInfo: contactInfo,
    );
    session = s;
    user = u;
    return AuthUserBundle(session: s, user: u);
  }

  @override
  Future<AuthUserBundle> registerJobSeeker({
    required String fullName,
    required String email,
    required String password,
    required String phone,
    required bool consentAccepted,
  }) async {
    final s = AuthSessionUser(
      uid: 'js-1',
      email: email,
      emailVerified: false,
    );
    final u = AppUser(
      uid: 'js-1',
      role: UserRole.jobSeeker,
      fullName: fullName,
      email: email,
      phone: phone,
      consentListing: ListingConsent(
        accepted: consentAccepted,
        acceptedAt: DateTime(2026, 12, 1),
      ),
    );
    session = s;
    user = u;
    return AuthUserBundle(session: s, user: u);
  }

  @override
  Future<AuthSessionUser?> reloadCurrentUser() async => session;

  @override
  Future<void> sendEmailVerification() async {}

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    passwordResetSent = true;
  }

  @override
  Future<AuthUserBundle> signInWithApple({
    required UserRole selectedRole,
    bool consentAccepted = false,
  }) async {
    final s = AuthSessionUser(
      uid: 'apple-1',
      email: 'apple@mail.com',
      emailVerified: true,
      providerIds: const ['apple.com'],
    );
    final u = AppUser(
      uid: 'apple-1',
      role: selectedRole,
      email: 'apple@mail.com',
    );
    session = s;
    user = u;
    return AuthUserBundle(session: s, user: u);
  }

  @override
  Future<AuthUserBundle> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final s = session ??
        AuthSessionUser(uid: 'u-1', email: email, emailVerified: true);
    final u = user ??
        AppUser(
          uid: s.uid,
          role: UserRole.jobSeeker,
          fullName: 'Ayşe Demir',
          email: email,
          professions: const ['yazilim_gelistirici'],
          interestKeys: const ['yazilim_gelistirici'],
        );
    session = s;
    user = u;
    return AuthUserBundle(session: s, user: u);
  }

  @override
  Future<AuthUserBundle> signInWithGoogle({
    required UserRole selectedRole,
    bool consentAccepted = false,
  }) async {
    final s = AuthSessionUser(
      uid: 'google-1',
      email: 'google@mail.com',
      emailVerified: true,
      providerIds: const ['google.com'],
    );
    final u = AppUser(
      uid: 'google-1',
      role: selectedRole,
      fullName: 'Google User',
      email: 'google@mail.com',
    );
    session = s;
    user = u;
    return AuthUserBundle(session: s, user: u);
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {}

  @override
  Future<void> signOut() async {
    session = null;
    user = null;
  }
}

class FakeProfessionsRepository implements ProfessionsRepository {
  FakeProfessionsRepository({
    ProfessionCatalog? catalog,
    this.onSaved,
  }) : catalog = catalog ?? ProfessionCatalog.fromFallback();

  final ProfessionCatalog catalog;
  final void Function(
    List<String> professions,
    List<String> subProfessions,
    List<String> interestKeys,
  )? onSaved;
  List<String> savedProfessions = [];
  List<String> savedSubProfessions = [];
  List<String> savedInterestKeys = [];

  @override
  Future<ProfessionCatalog> getCatalog({bool forceRefresh = false}) async =>
      catalog;

  @override
  Future<void> saveUserProfessions({
    required String uid,
    required List<String> professions,
    required List<String> subProfessions,
    required List<String> interestKeys,
  }) async {
    savedProfessions = professions;
    savedSubProfessions = subProfessions;
    savedInterestKeys = interestKeys;
    onSaved?.call(professions, subProfessions, interestKeys);
  }
}

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({
    AppUser? user,
    this.onUserUpdated,
  }) : user = user ??
            const AppUser(
              uid: 'u-1',
              role: UserRole.jobSeeker,
              fullName: 'Ayşe Demir',
              email: 'ayse@mail.com',
            );

  AppUser user;
  final ValueChanged<AppUser>? onUserUpdated;
  bool emailChangeRequested = false;

  @override
  Future<AppUser> activateEmployerSubscription({
    required String uid,
    required SubscriptionPlan plan,
  }) async {
    user = user.copyWith(
      isSubscribed: true,
      subscriptionPlan: plan.id,
      subscriptionEnd: DateTime.now().add(Duration(days: plan.durationDays)),
    );
    onUserUpdated?.call(user);
    return user;
  }

  @override
  Future<List<SubscriptionPlan>> getAvailablePlans() async =>
      SubscriptionPlans.all;

  @override
  Future<AppUser> getUserProfile(String uid) async => user;

  @override
  Future<void> requestEmailChange(String newEmail) async {
    emailChangeRequested = true;
  }

  @override
  Future<AppUser> updateEmployerInfo({
    required String uid,
    required String fullName,
    required String companyTitle,
    required String contactInfo,
  }) async {
    user = user.copyWith(
      fullName: fullName,
      companyTitle: companyTitle,
      contactInfo: contactInfo,
    );
    onUserUpdated?.call(user);
    return user;
  }

  @override
  Future<AppUser> updateJobSeekerInfo({
    required String uid,
    required String fullName,
    String? phone,
  }) async {
    user = user.copyWith(fullName: fullName, phone: phone);
    onUserUpdated?.call(user);
    return user;
  }
}

class FakeCvRepository implements CvRepository {
  FakeCvRepository({this.cv});

  UserCv? cv;

  @override
  Future<UserCv?> getCv(String uid) async => cv;

  @override
  Future<bool> hasCv(String uid) async => cv != null;

  @override
  Future<UserCv> saveCv(UserCv input) async {
    cv = input.copyWith(updatedAt: DateTime(2026, 12, 1));
    return cv!;
  }
}

class FakeSettingsRepository implements SettingsRepository {
  FakeSettingsRepository({AppSettings? settings})
      : settings = settings ??
            AppSettings(
              uid: 'u-1',
              role: UserRole.jobSeeker,
              notificationsEnabled: true,
              consentListing: ListingConsent(
                accepted: true,
                acceptedAt: DateTime(2026, 12, 1),
              ),
            );

  AppSettings settings;

  @override
  Future<AppSettings> loadSettings(String uid) async => settings;

  @override
  Future<bool> setNotificationsEnabled({
    required String uid,
    required bool enabled,
  }) async {
    settings = settings.copyWith(notificationsEnabled: enabled);
    return enabled;
  }

  @override
  Future<void> signOut() async {}

  @override
  Future<ListingConsent> updateListingConsent({
    required String uid,
    required bool accepted,
  }) async {
    final next = ListingConsent(
      accepted: accepted,
      acceptedAt: DateTime(2026, 12, 1),
    );
    settings = settings.copyWith(consentListing: next);
    return next;
  }
}

class FakeJobsRepository implements JobsRepository {
  FakeJobsRepository({List<JobPosting> jobs = const []})
      : jobs = List<JobPosting>.from(jobs);

  final List<JobPosting> jobs;
  int _nextId = 1;
  int fetchFeedCalls = 0;
  int fetchFeedUpdatesCalls = 0;
  int fetchEmployerJobsCalls = 0;
  int fetchEmployerJobUpdatesCalls = 0;

  @override
  Future<JobPosting> createJob({
    required String ownerUid,
    required String title,
    required String subtitle,
    required String description,
    required String salaryRange,
    required String profession,
    required String subProfession,
    required JobType jobType,
    bool requiresSkills = false,
    String requiredSkills = '',
  }) async {
    final now = DateTime.now();
    final created = JobPosting(
      id: 'job-new-${_nextId++}',
      ownerUid: ownerUid,
      title: title,
      subtitle: subtitle,
      description: description,
      salaryRange: salaryRange,
      profession: profession,
      subProfession: subProfession,
      tags: JobPosting.buildTags(profession, subProfession),
      jobType: jobType,
      requiresSkills: requiresSkills,
      requiredSkills: requiresSkills ? requiredSkills.trim() : '',
      createdAt: now,
      updatedAt: now,
    );
    jobs.insert(0, created);
    return created;
  }

  @override
  Future<JobsPage> fetchEmployerJobs({
    required String ownerUid,
    JobType? jobType,
    Object? lastDoc,
    int limit = JobsRepository.defaultPageSize,
  }) async {
    fetchEmployerJobsCalls++;
    final filtered = jobs.where((job) {
      if (job.ownerUid != ownerUid) return false;
      if (jobType != null && job.jobType != jobType) return false;
      return true;
    }).toList(growable: false);
    return (items: filtered, lastDoc: null, hasMore: false);
  }

  @override
  Future<List<JobPosting>> fetchEmployerJobUpdates({
    required String ownerUid,
    JobType? jobType,
    required DateTime since,
    int limit = JobsRepository.defaultDeltaLimit,
  }) async {
    fetchEmployerJobUpdatesCalls++;
    return jobs.where((job) {
      if (job.ownerUid != ownerUid) return false;
      if (jobType != null && job.jobType != jobType) return false;
      final ts = job.updatedAt ?? job.createdAt;
      return ts != null && ts.isAfter(since);
    }).toList(growable: false);
  }

  @override
  Future<JobsPage> fetchFeed({
    required List<String> interestKeys,
    Object? lastDoc,
    int limit = JobsRepository.defaultPageSize,
  }) async {
    fetchFeedCalls++;
    final cleaned = interestKeys
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet();
    final filtered = cleaned.isEmpty
        ? const <JobPosting>[]
        : jobs
            .where((job) => job.isOpen && job.tags.any(cleaned.contains))
            .toList(growable: false);
    return (items: filtered, lastDoc: null, hasMore: false);
  }

  @override
  Future<List<JobPosting>> fetchFeedUpdates({
    required List<String> interestKeys,
    required DateTime since,
    int limit = JobsRepository.defaultDeltaLimit,
  }) async {
    fetchFeedUpdatesCalls++;
    final cleaned = interestKeys
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet();
    if (cleaned.isEmpty) return const [];
    return jobs.where((job) {
      if (!job.tags.any(cleaned.contains)) return false;
      final ts = job.updatedAt ?? job.createdAt;
      return ts != null && ts.isAfter(since);
    }).toList(growable: false);
  }

  @override
  Future<JobPosting?> getJobById(String jobId) async {
    for (final job in jobs) {
      if (job.id == jobId) return job;
    }
    return null;
  }

  @override
  Future<void> setJobStatus(String jobId, JobStatus status) async {
    final index = jobs.indexWhere((job) => job.id == jobId);
    if (index >= 0) {
      jobs[index] = jobs[index].copyWithEditable(
        status: status,
        updatedAt: DateTime.now(),
      );
    }
  }

  @override
  Future<JobPosting> updateJob({
    required JobPosting currentJob,
    required String title,
    required String subtitle,
    required String description,
    required String salaryRange,
    bool? requiresSkills,
    String? requiredSkills,
    String? profession,
    String? subProfession,
    JobType? jobType,
    List<String>? tags,
  }) async {
    final updated = currentJob.copyWithEditable(
      title: title,
      subtitle: subtitle,
      description: description,
      salaryRange: salaryRange,
      requiresSkills: requiresSkills,
      requiredSkills: requiredSkills,
      updatedAt: DateTime.now(),
    );
    final index = jobs.indexWhere((job) => job.id == currentJob.id);
    if (index >= 0) {
      jobs[index] = updated;
    }
    return updated;
  }
}

class FakeDailyJobsRepository implements DailyJobsRepository {
  FakeDailyJobsRepository({List<DailyJob> jobs = const []})
      : jobs = List<DailyJob>.from(jobs);

  final List<DailyJob> jobs;
  int _nextId = 1;
  int fetchFeedCalls = 0;
  int fetchFeedUpdatesCalls = 0;
  int fetchEmployerCalls = 0;
  int fetchEmployerUpdatesCalls = 0;

  @override
  Future<DailyJob> createDailyJob({
    required String ownerUid,
    required String title,
    required String profession,
    required String subProfession,
    required double dailyBudget,
    String location = '',
    String timeRange = '',
    List<String> requirements = const [],
    bool requiresSkills = false,
    String requiredSkills = '',
  }) async {
    final now = DateTime.now();
    final created = DailyJob(
      id: 'daily-new-${_nextId++}',
      ownerUid: ownerUid,
      title: title,
      profession: profession,
      subProfession: subProfession,
      tags: DailyJob.buildTags(profession, subProfession),
      dailyBudget: dailyBudget,
      location: location,
      timeRange: timeRange,
      requirements: requirements,
      requiresSkills: requiresSkills,
      requiredSkills: requiresSkills ? requiredSkills.trim() : '',
      createdAt: now,
      updatedAt: now,
    );
    jobs.insert(0, created);
    return created;
  }

  @override
  Future<DailyJobsPage> fetchEmployerDailyJobs({
    required String ownerUid,
    Object? lastDoc,
    int limit = DailyJobsRepository.defaultPageSize,
  }) async {
    fetchEmployerCalls++;
    final filtered = jobs
        .where((job) => job.ownerUid == ownerUid)
        .toList(growable: false);
    return (items: filtered, lastDoc: null, hasMore: false);
  }

  @override
  Future<List<DailyJob>> fetchEmployerDailyJobUpdates({
    required String ownerUid,
    required DateTime since,
    int limit = DailyJobsRepository.defaultDeltaLimit,
  }) async {
    fetchEmployerUpdatesCalls++;
    return jobs.where((job) {
      if (job.ownerUid != ownerUid) return false;
      final ts = job.updatedAt ?? job.createdAt;
      return ts != null && ts.isAfter(since);
    }).toList(growable: false);
  }

  @override
  Future<DailyJobsPage> fetchFeed({
    List<String>? interestKeys,
    Object? lastDoc,
    int limit = DailyJobsRepository.defaultPageSize,
  }) async {
    fetchFeedCalls++;
    final cleaned = (interestKeys ?? const <String>[])
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet();
    final filtered = jobs.where((job) {
      if (!job.isOpen) return false;
      if (cleaned.isEmpty) return true;
      return job.tags.any(cleaned.contains);
    }).toList(growable: false);
    return (items: filtered, lastDoc: null, hasMore: false);
  }

  @override
  Future<List<DailyJob>> fetchFeedUpdates({
    List<String>? interestKeys,
    required DateTime since,
    int limit = DailyJobsRepository.defaultDeltaLimit,
  }) async {
    fetchFeedUpdatesCalls++;
    final cleaned = (interestKeys ?? const <String>[])
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet();
    return jobs.where((job) {
      if (cleaned.isNotEmpty && !job.tags.any(cleaned.contains)) return false;
      final ts = job.updatedAt ?? job.createdAt;
      return ts != null && ts.isAfter(since);
    }).toList(growable: false);
  }

  @override
  Future<DailyJob?> getDailyJobById(String jobId) async {
    for (final job in jobs) {
      if (job.id == jobId) return job;
    }
    return null;
  }

  @override
  Future<void> setDailyJobStatus(String jobId, JobStatus status) async {
    final index = jobs.indexWhere((job) => job.id == jobId);
    if (index >= 0) {
      jobs[index] = jobs[index].copyWithEditable(
        status: status,
        updatedAt: DateTime.now(),
      );
    }
  }

  @override
  Future<DailyJob> updateDailyJob({
    required DailyJob currentJob,
    required String title,
    required double dailyBudget,
    required String location,
    required String timeRange,
    required List<String> requirements,
    bool? requiresSkills,
    String? requiredSkills,
    String? profession,
    String? subProfession,
    List<String>? tags,
  }) async {
    final updated = currentJob.copyWithEditable(
      title: title,
      dailyBudget: dailyBudget,
      location: location,
      timeRange: timeRange,
      requirements: requirements,
      requiresSkills: requiresSkills,
      requiredSkills: requiredSkills,
      updatedAt: DateTime.now(),
    );
    final index = jobs.indexWhere((job) => job.id == currentJob.id);
    if (index >= 0) {
      jobs[index] = updated;
    }
    return updated;
  }
}

class FakeApplicationsRepository implements ApplicationsRepository {
  FakeApplicationsRepository({
    List<JobApplication> applications = const [],
    Set<String>? appliedJobIds,
  })  : applications = List<JobApplication>.from(applications),
        appliedJobIds = appliedJobIds ?? {};

  final List<JobApplication> applications;
  final Set<String> appliedJobIds;

  @override
  Future<JobApplication> applyToDailyJob({
    required String jobId,
    required String applicantUid,
    required String employerUid,
    required String jobTitle,
    required String fullName,
    required String phone,
    List<String> professions = const [],
    required DateTime shareConsentAt,
  }) async {
    appliedJobIds.add(jobId);
    final app = JobApplication(
      id: JobApplication.buildId(jobId, applicantUid),
      jobId: jobId,
      jobType: ApplicationJobType.daily,
      applicantUid: applicantUid,
      employerUid: employerUid,
      jobTitle: jobTitle,
      applicantName: fullName,
      applicantSnapshot: ApplicantSnapshot(
        fullName: fullName,
        phone: phone,
        professions: professions,
      ),
      createdAt: DateTime(2026, 12, 1),
      shareConsentAt: shareConsentAt,
    );
    applications.add(app);
    return app;
  }

  @override
  Future<JobApplication> applyToNormalJob({
    required String jobId,
    required String applicantUid,
    required String employerUid,
    required String jobTitle,
    required DateTime shareConsentAt,
    String? fallbackApplicantName,
  }) async {
    appliedJobIds.add(jobId);
    final app = JobApplication(
      id: JobApplication.buildId(jobId, applicantUid),
      jobId: jobId,
      jobType: ApplicationJobType.normal,
      applicantUid: applicantUid,
      employerUid: employerUid,
      jobTitle: jobTitle,
      applicantName: fallbackApplicantName ?? 'Aday',
      createdAt: DateTime(2026, 12, 1),
      shareConsentAt: shareConsentAt,
    );
    applications.add(app);
    return app;
  }

  @override
  Future<int> countJobApplicants({
    required String employerUid,
    required String jobId,
  }) async =>
      applications.where((a) => a.jobId == jobId).length;

  @override
  Future<ApplicationsPage> fetchJobApplicants({
    required String employerUid,
    required String jobId,
    ApplicationStatus? status,
    Object? lastDoc,
    int limit = ApplicationsRepository.defaultPageSize,
  }) async {
    final filtered = applications.where((a) {
      if (a.jobId != jobId) return false;
      if (status != null && a.status != status) return false;
      return true;
    }).toList(growable: false);
    return (items: filtered, lastDoc: null, hasMore: false);
  }

  @override
  Future<ApplicationsPage> fetchMyApplications({
    required String applicantUid,
    Object? lastDoc,
    int limit = ApplicationsRepository.defaultPageSize,
  }) async {
    return (items: applications, lastDoc: null, hasMore: false);
  }

  @override
  Future<Set<String>> getAppliedJobIds(String applicantUid) async =>
      Set<String>.from(appliedJobIds);

  @override
  Future<JobApplication> respondToApplication({
    required String appId,
    required ApplicationStatus status,
    required String employerMessage,
  }) async {
    final index = applications.indexWhere((a) => a.id == appId);
    final updated = applications[index].copyWith(
      status: status,
      employerMessage: employerMessage,
    );
    applications[index] = updated;
    return updated;
  }
}

class FakeNotificationsRepository implements NotificationsRepository {
  FakeNotificationsRepository({
    this.notifications = const [],
    this.unreadCount = 0,
  });

  final List<AppNotification> notifications;
  int unreadCount;

  @override
  Future<NotificationsPage> fetchNotifications({
    required String uid,
    Object? lastDoc,
    int limit = NotificationsRepository.defaultPageSize,
  }) async {
    return (items: notifications, lastDoc: null, hasMore: false);
  }

  @override
  Future<int> getUnreadCount(String uid) async => unreadCount;

  @override
  Future<void> markAsRead(String notifId) async {
    if (unreadCount > 0) unreadCount -= 1;
  }
}

class FakeCampaignsRepository implements CampaignsRepository {
  FakeCampaignsRepository({
    List<Campaign> campaigns = const [],
    CampaignQuota? quota,
    this.hasNew = false,
  })  : campaigns = List<Campaign>.from(campaigns),
        quota = quota ?? CampaignQuota.empty('202612');

  final List<Campaign> campaigns;
  CampaignQuota quota;
  bool hasNew;
  bool markedSeen = false;
  int _nextId = 1;

  @override
  Future<Campaign> createCampaign({
    required String ownerUid,
    required String companyName,
    required String product,
    required int discountPercent,
    required DateTime endDate,
  }) async {
    final created = Campaign(
      id: 'c-new-${_nextId++}',
      ownerUid: ownerUid,
      companyName: companyName,
      product: product,
      discountPercent: discountPercent,
      endDate: endDate,
      createdAt: DateTime(2026, 12, 1),
    );
    campaigns.add(created);
    quota = quota.increment();
    return created;
  }

  @override
  Future<void> deleteCampaign(String campaignId) async {
    campaigns.removeWhere((c) => c.id == campaignId);
  }

  @override
  Future<CampaignsPage> fetchActiveCampaigns({
    Object? lastDoc,
    int limit = CampaignsRepository.defaultPageSize,
  }) async {
    return (items: campaigns, lastDoc: null, hasMore: false);
  }

  @override
  Future<List<Campaign>> fetchPartnerCampaigns(String ownerUid) async =>
      campaigns.where((c) => c.ownerUid == ownerUid).toList(growable: false);

  @override
  Future<CampaignQuota> getPartnerMonthlyQuota(String ownerUid) async => quota;

  @override
  Future<bool> hasNewCampaigns(DateTime? campaignsSeenAt) async => hasNew;

  @override
  Future<DateTime> markCampaignsSeen(String uid) async {
    markedSeen = true;
    hasNew = false;
    return DateTime(2026, 12, 1);
  }
}

class FakeEmployersRepository implements EmployersRepository {
  FakeEmployersRepository({
    List<AppUser> users = const [],
    Map<String, UserCv> cvs = const {},
  })  : users = List<AppUser>.from(users),
        cvs = Map<String, UserCv>.from(cvs);

  final List<AppUser> users;
  final Map<String, UserCv> cvs;
  int fetchCalls = 0;
  int getCvCalls = 0;

  @override
  Future<ConsentedJobSeekersPage> fetchConsentedJobSeekers({
    Object? lastDoc,
    int limit = EmployersRepository.defaultPageSize,
    String? professionFilter,
  }) async {
    fetchCalls += 1;
    final filtered = users.where((user) {
      if (!user.isJobSeeker || !user.hasListingConsent) return false;
      if (professionFilter != null && professionFilter.isNotEmpty) {
        return user.professions.contains(professionFilter);
      }
      return true;
    }).toList(growable: false);

    final start = lastDoc is int ? lastDoc : 0;
    final pageItems = filtered.skip(start).take(limit).toList(growable: false);
    final nextCursor = start + pageItems.length;
    return (
      items: pageItems,
      lastDoc: nextCursor,
      hasMore: pageItems.length == limit && nextCursor < filtered.length,
    );
  }

  @override
  Future<UserCv?> getJobSeekerCv(String uid) async {
    getCvCalls += 1;
    return cvs[uid];
  }
}

class FakeReportsRepository implements ReportsRepository {
  final List<JobReport> submitted = [];

  @override
  Future<JobReport> submitReport({
    required String jobId,
    required ReportJobType jobType,
    required String reporterUid,
    required String reason,
    String? note,
  }) async {
    final report = JobReport(
      id: JobReport.buildId(jobId, reporterUid),
      jobId: jobId,
      jobType: jobType,
      reporterUid: reporterUid,
      reason: reason,
      note: note ?? '',
      createdAt: DateTime(2026, 12, 1),
    );
    submitted.add(report);
    return report;
  }
}

AppDependencies createFakeAppDependencies({
  FakeAuthRepository? auth,
  FakeProfessionsRepository? professions,
  FakeProfileRepository? profile,
  FakeCvRepository? cv,
  FakeSettingsRepository? settings,
  FakeJobsRepository? jobs,
  FakeDailyJobsRepository? dailyJobs,
  FakeApplicationsRepository? applications,
  FakeNotificationsRepository? notifications,
  FakeCampaignsRepository? campaigns,
  FakeEmployersRepository? employers,
  FakeReportsRepository? reports,
  JobsLocalCache? jobsLocalCache,
}) {
  return AppDependencies(
    authRepository: auth ?? FakeAuthRepository(),
    professionsRepository: professions ?? FakeProfessionsRepository(),
    profileRepository: profile ?? FakeProfileRepository(),
    cvRepository: cv ?? FakeCvRepository(),
    settingsRepository: settings ?? FakeSettingsRepository(),
    jobsRepository: jobs ?? FakeJobsRepository(),
    dailyJobsRepository: dailyJobs ?? FakeDailyJobsRepository(),
    applicationsRepository: applications ?? FakeApplicationsRepository(),
    notificationsRepository: notifications ?? FakeNotificationsRepository(),
    campaignsRepository: campaigns ?? FakeCampaignsRepository(),
    employersRepository: employers ?? FakeEmployersRepository(),
    reportsRepository: reports ?? FakeReportsRepository(),
    jobsLocalCache: jobsLocalCache ?? InMemoryJobsLocalCache(),
  );
}
