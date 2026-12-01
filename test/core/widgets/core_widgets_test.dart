import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kikapp/core/constants/strings.dart';
import 'package:kikapp/core/theme/app_theme.dart';
import 'package:kikapp/core/widgets/app_button.dart';
import 'package:kikapp/core/widgets/app_text_field.dart';
import 'package:kikapp/core/widgets/campaign_card.dart';
import 'package:kikapp/core/widgets/consent_dialog.dart';
import 'package:kikapp/core/widgets/daily_job_card.dart';
import 'package:kikapp/core/widgets/empty_state_view.dart';
import 'package:kikapp/core/widgets/initials_avatar.dart';
import 'package:kikapp/core/widgets/job_card.dart';
import 'package:kikapp/core/widgets/status_badge.dart';
import 'package:kikapp/features/applications/data/models/application_status.dart';
import 'package:kikapp/features/campaigns/data/models/campaign.dart';
import 'package:kikapp/features/daily_jobs/data/models/daily_job.dart';
import 'package:kikapp/features/jobs/data/models/job_posting.dart';
import 'package:kikapp/features/jobs/data/models/job_type.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(body: Center(child: child)),
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Core Widgets', () {
    testWidgets('InitialsAvatar extracts Turkish uppercase initials', (
      tester,
    ) async {
      await tester.pumpWidget(_wrap(const InitialsAvatar(name: 'İrem Demir')));
      expect(find.text('İD'), findsOneWidget);

      expect(InitialsAvatar.extractInitials('Tek'), 'TE');
      expect(InitialsAvatar.extractInitials('   '), '?');
    });

    testWidgets('AppButton shows loading spinner and blocks taps', (
      tester,
    ) async {
      var tapped = false;
      await tester.pumpWidget(
        _wrap(
          AppButton(
            label: 'Kaydet',
            isLoading: true,
            onPressed: () => tapped = true,
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(ElevatedButton));
      expect(tapped, isFalse);
    });

    testWidgets('AppTextField toggles password visibility', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const AppTextField(
            label: AppStrings.passwordLabel,
            obscureText: true,
          ),
        ),
      );

      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pump();
      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
    });

    testWidgets('JobCard displays applied banner when hasApplied is true', (
      tester,
    ) async {
      const job = JobPosting(
        id: 'j-1',
        ownerUid: 'e-1',
        title: 'Flutter Geliştirici',
        subtitle: 'Mobil ekip için deneyimli geliştirici.',
        salaryRange: '₺45.000 - ₺60.000',
        profession: 'yazilim_gelistirici',
        subProfession: 'yazilim_gelistirici.mobil',
        tags: ['yazilim_gelistirici', 'yazilim_gelistirici.mobil'],
        jobType: JobType.fullTime,
      );

      await tester.pumpWidget(
        _wrap(
          const JobCard(
            job: job,
            professionLabel: 'Yazılım Geliştirici',
            subProfessionLabel: 'Mobil',
            hasApplied: true,
          ),
        ),
      );

      expect(find.text('Flutter Geliştirici'), findsOneWidget);
      expect(find.text('₺45.000 - ₺60.000'), findsOneWidget);
      expect(find.text(AppStrings.alreadyAppliedBadge), findsOneWidget);
      expect(find.text(AppStrings.fullTimeLabel), findsOneWidget);
    });

    testWidgets('DailyJobCard formats daily budget and requirements', (
      tester,
    ) async {
      const dailyJob = DailyJob(
        id: 'd-1',
        ownerUid: 'e-1',
        title: 'Gün Boyu Moto Kurye',
        profession: 'kurye',
        subProfession: 'kurye.moto',
        tags: ['kurye', 'kurye.moto'],
        dailyBudget: 1800,
        location: 'Kadıköy, İstanbul',
        timeRange: '10:00 - 20:00',
        requirements: ['Motor', 'Kask'],
      );

      await tester.pumpWidget(
        _wrap(
          const DailyJobCard(
            job: dailyJob,
            professionLabel: 'Kurye',
            subProfessionLabel: 'Moto Kurye',
          ),
        ),
      );

      expect(find.text('Gün Boyu Moto Kurye'), findsOneWidget);
      expect(find.text('₺1.800 / gün'), findsOneWidget);
      expect(find.text('Kadıköy, İstanbul'), findsOneWidget);
      expect(find.textContaining('Motor, Kask'), findsOneWidget);
    });

    testWidgets('CampaignCard shows company, discount badge and end date', (
      tester,
    ) async {
      final campaign = Campaign(
        id: 'c-1',
        ownerUid: 'cp-1',
        companyName: 'Tatlı Park',
        product: 'Tüm tatlılarda',
        discountPercent: 10,
        endDate: DateTime.now().add(const Duration(days: 15)),
      );

      await tester.pumpWidget(_wrap(CampaignCard(campaign: campaign)));

      expect(find.text('Tatlı Park'), findsOneWidget);
      expect(find.text('%10'), findsOneWidget);
      expect(find.text('Tüm tatlılarda %10 indirim'), findsOneWidget);
      expect(find.textContaining('Son gün:'), findsOneWidget);
    });

    testWidgets('EmptyStateView invokes optional action callback', (
      tester,
    ) async {
      var clicked = false;
      await tester.pumpWidget(
        _wrap(
          EmptyStateView(
            icon: Icons.work_outline,
            title: AppStrings.emptyJobsTitle,
            subtitle: AppStrings.emptyJobsSubtitle,
            actionLabel: AppStrings.emptyJobsAction,
            onAction: () => clicked = true,
          ),
        ),
      );

      await tester.tap(find.text(AppStrings.emptyJobsAction));
      expect(clicked, isTrue);
    });

    testWidgets('StatusBadge renders pending, approved, rejected states', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              StatusBadge.fromApplicationStatus(ApplicationStatus.pending),
              StatusBadge.fromApplicationStatus(ApplicationStatus.approved),
              StatusBadge.fromApplicationStatus(ApplicationStatus.rejected),
            ],
          ),
        ),
      );

      expect(find.text(AppStrings.applicationStatusPendingLabel), findsOneWidget);
      expect(
        find.text(AppStrings.applicationStatusApprovedLabel),
        findsOneWidget,
      );
      expect(
        find.text(AppStrings.applicationStatusRejectedLabel),
        findsOneWidget,
      );
    });

    testWidgets('ConsentDialog displays KVKK and open consent content', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => ConsentDialog.showListingConsentInfo(context),
                child: const Text('Aç'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Aç'));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.consentListingTitle), findsOneWidget);
      expect(find.text(AppStrings.kvkkClarificationTitle), findsOneWidget);
    });
  });
}
