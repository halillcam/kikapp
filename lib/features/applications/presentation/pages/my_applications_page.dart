import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../cubit/applications_cubit.dart';
import '../../cubit/applications_state.dart';
import '../widgets/application_card.dart';
import 'application_detail_page.dart';

/// İş Arayan "Başvurularım" sekmesi (Ekran 10 — Stitch tasarımı).
///
/// Kullanıcının yaptığı normal ve günlük iş başvurularını sayfalamalı liste
/// ve pull-to-refresh ile gösterir; boş durumda "İlanlara Git" aksiyonu sunar.
class MyApplicationsPage extends StatefulWidget {
  const MyApplicationsPage({
    super.key,
    required this.uid,
    required this.onGoToJobs,
  });

  final String uid;
  final VoidCallback onGoToJobs;

  @override
  State<MyApplicationsPage> createState() => _MyApplicationsPageState();
}

class _MyApplicationsPageState extends State<MyApplicationsPage> {
  @override
  void initState() {
    super.initState();
    context.read<ApplicationsCubit>().loadMyApplications(widget.uid);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.myApplicationsTitle),
        automaticallyImplyLeading: false,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(AppPaddings.dividerThickness),
          child: Divider(),
        ),
      ),
      body: BlocBuilder<ApplicationsCubit, ApplicationsState>(
        builder: (context, state) {
          if (state.isLoadingMyApplications && !state.hasLoadedMyApplications) {
            return const LoadingView();
          }

          if (state.failure != null && state.myApplications.isEmpty) {
            return ErrorView(
              message: state.failure!.message,
              onRetry: () => context
                  .read<ApplicationsCubit>()
                  .loadMyApplications(widget.uid, refresh: true),
            );
          }

          if (state.myApplications.isEmpty) {
            return RefreshIndicator(
              onRefresh: () => context
                  .read<ApplicationsCubit>()
                  .loadMyApplications(widget.uid, refresh: true),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  const SizedBox(height: AppPaddings.xxxl),
                  EmptyStateView(
                    icon: Icons.description_outlined,
                    title: AppStrings.emptyApplicationsTitle,
                    subtitle: AppStrings.emptyApplicationsSubtitle,
                    actionLabel: AppStrings.emptyApplicationsAction,
                    onAction: widget.onGoToJobs,
                  ),
                ],
              ),
            );
          }

          final totalItems = 1 +
              state.myApplications.length +
              (state.isLoadingMoreMyApplications ? 1 : 0);

          return NotificationListener<ScrollNotification>(
            onNotification: (scrollInfo) {
              if (scrollInfo.metrics.pixels >=
                      scrollInfo.metrics.maxScrollExtent - 160 &&
                  state.myHasMore &&
                  !state.isLoadingMoreMyApplications) {
                context
                    .read<ApplicationsCubit>()
                    .loadMoreMyApplications(widget.uid);
              }
              return false;
            },
            child: RefreshIndicator(
              onRefresh: () => context
                  .read<ApplicationsCubit>()
                  .loadMyApplications(widget.uid, refresh: true),
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: AppPaddings.screenList,
                itemCount: totalItems,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppPaddings.sm),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Text(
                      AppStrings.myApplicationsSubtitle,
                      style: AppStyles.bodySmall,
                    );
                  }

                  final appIndex = index - 1;
                  if (appIndex >= state.myApplications.length) {
                    return const LoadingView(isCompact: true);
                  }

                  final application = state.myApplications[appIndex];
                  return ApplicationCard(
                    application: application,
                    onTap: () {
                      context
                          .read<ApplicationsCubit>()
                          .selectApplication(application);
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              ApplicationDetailPage(application: application),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
