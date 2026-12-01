import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/initials_avatar.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/data/models/app_user.dart';
import '../../../professions/cubit/professions_cubit.dart';
import '../../../professions/cubit/professions_state.dart';
import '../../../professions/data/models/profession_catalog.dart';
import '../../cubit/employers_cubit.dart';
import '../../cubit/employers_state.dart';
import '../widgets/locked_job_seekers_view.dart';
import '../widgets/subscription_plans_sheet.dart';
import 'registered_seeker_detail_page.dart';

/// İş verenin "İş Arayanlar" (Ekran 21 & 29) sekme ekranı.
///
/// Aktif aboneliği olmayan iş verene gerçek aday sorgusu başlatmadan
/// [LockedJobSeekersView] gösterir; abone iş verene ise açık rıza veren
/// iş arayanları meslek filtresi, ad/meslek araması ve 15'li sayfalama ile sunar.
class RegisteredJobSeekersPage extends StatefulWidget {
  const RegisteredJobSeekersPage({
    super.key,
    required this.user,
    this.onOpenCreateJob,
  });

  final AppUser user;
  final VoidCallback? onOpenCreateJob;

  @override
  State<RegisteredJobSeekersPage> createState() =>
      _RegisteredJobSeekersPageState();
}

class _RegisteredJobSeekersPageState extends State<RegisteredJobSeekersPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedProfessionId;

  @override
  void initState() {
    super.initState();
    context.read<EmployersCubit>().loadJobSeekers(currentUser: widget.user);
    final profState = context.read<ProfessionsCubit>().state;
    if (profState is ProfessionsInitial) {
      context.read<ProfessionsCubit>().loadCatalog();
    }
  }

  @override
  void didUpdateWidget(covariant RegisteredJobSeekersPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.hasActiveSubscription !=
            widget.user.hasActiveSubscription ||
        oldWidget.user.uid != widget.user.uid) {
      context.read<EmployersCubit>().loadJobSeekers(
            currentUser: widget.user,
            professionFilter: _selectedProfessionId,
            refresh: true,
          );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  ProfessionCatalog _resolveCatalog(ProfessionsState state) {
    if (state is ProfessionsLoaded) return state.catalog;
    return ProfessionCatalog.fromFallback();
  }

  void _selectProfessionFilter(String? professionId) {
    if (_selectedProfessionId == professionId) return;
    setState(() => _selectedProfessionId = professionId);
    context.read<EmployersCubit>().loadJobSeekers(
          currentUser: widget.user,
          professionFilter: professionId,
          refresh: true,
        );
  }

  List<AppUser> _applySearch(
    List<AppUser> seekers,
    ProfessionCatalog catalog,
  ) {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return seekers;

    return seekers.where((seeker) {
      if (seeker.fullName.toLowerCase().contains(query)) return true;
      for (final profId in seeker.professions) {
        final name = catalog.findProfession(profId)?.name ?? profId;
        if (name.toLowerCase().contains(query)) return true;
      }
      for (final subId in seeker.subProfessions) {
        final name = catalog.findSubProfession(subId)?.name ?? subId;
        if (name.toLowerCase().contains(query)) return true;
      }
      return false;
    }).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final catalog = _resolveCatalog(context.watch<ProfessionsCubit>().state);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.registeredJobSeekersTitle),
        automaticallyImplyLeading: false,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(AppPaddings.dividerThickness),
          child: Divider(),
        ),
      ),
      body: SafeArea(
        child: BlocBuilder<EmployersCubit, EmployersState>(
          builder: (context, state) {
            if (!widget.user.hasActiveSubscription ||
                state is EmployersSubscriptionLocked) {
              return LockedJobSeekersView(
                onViewPlans: () async {
                  final outcome = await SubscriptionPlansSheet.show(
                    context,
                    user: widget.user,
                  );
                  if (outcome == EmployerSubscriptionOutcome.openCreateJob &&
                      context.mounted) {
                    widget.onOpenCreateJob?.call();
                  }
                },
              );
            }

            if (state is EmployersInitial || state is EmployersLoading) {
              return const LoadingView();
            }

            if (state is EmployersError) {
              return ErrorView(
                message: state.failure.message,
                onRetry: () => context.read<EmployersCubit>().loadJobSeekers(
                      currentUser: widget.user,
                      professionFilter: _selectedProfessionId,
                      refresh: true,
                    ),
              );
            }

            final loaded = state as EmployersLoaded;
            final filteredSeekers = _applySearch(loaded.jobSeekers, catalog);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppPaddings.lg,
                    AppPaddings.md,
                    AppPaddings.lg,
                    AppPaddings.xs,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.registeredJobSeekersSubtitle,
                        style: AppStyles.bodySmall,
                      ),
                      const SizedBox(height: AppPaddings.sm),
                      AppTextField(
                        controller: _searchController,
                        hintText: AppStrings.searchJobSeekersHint,
                        prefixIcon: Icons.search,
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                                icon: const Icon(
                                  Icons.close,
                                  size: AppPaddings.iconSm,
                                  color: AppColors.textSecondary,
                                ),
                              )
                            : null,
                        onChanged: (value) =>
                            setState(() => _searchQuery = value),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 44,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppPaddings.lg,
                    ),
                    children: [
                      _FilterPill(
                        label: AppStrings.allProfessionsFilter,
                        isSelected: _selectedProfessionId == null,
                        onTap: () => _selectProfessionFilter(null),
                      ),
                      ...catalog.items.map(
                        (profession) => Padding(
                          padding:
                              const EdgeInsets.only(left: AppPaddings.xs),
                          child: _FilterPill(
                            label: profession.name,
                            isSelected: _selectedProfessionId == profession.id,
                            onTap: () => _selectProfessionFilter(profession.id),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppPaddings.xs),
                Expanded(
                  child: _buildSeekersList(
                    context,
                    loaded: loaded,
                    filteredSeekers: filteredSeekers,
                    catalog: catalog,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSeekersList(
    BuildContext context, {
    required EmployersLoaded loaded,
    required List<AppUser> filteredSeekers,
    required ProfessionCatalog catalog,
  }) {
    if (filteredSeekers.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => context.read<EmployersCubit>().loadJobSeekers(
              currentUser: widget.user,
              professionFilter: _selectedProfessionId,
              refresh: true,
            ),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppPaddings.screenList,
          children: const [
            SizedBox(height: AppPaddings.xl),
            EmptyStateView(
              icon: Icons.badge_outlined,
              title: AppStrings.emptyJobSeekersTitle,
              subtitle: AppStrings.emptyJobSeekersSubtitle,
            ),
          ],
        ),
      );
    }

    final totalCount =
        filteredSeekers.length + (loaded.isLoadingMore ? 1 : 0);

    return NotificationListener<ScrollNotification>(
      onNotification: (scrollInfo) {
        if (scrollInfo.metrics.pixels >=
                scrollInfo.metrics.maxScrollExtent - 160 &&
            loaded.hasMore &&
            !loaded.isLoadingMore) {
          context
              .read<EmployersCubit>()
              .loadMoreJobSeekers(currentUser: widget.user);
        }
        return false;
      },
      child: RefreshIndicator(
        onRefresh: () => context.read<EmployersCubit>().loadJobSeekers(
              currentUser: widget.user,
              professionFilter: _selectedProfessionId,
              refresh: true,
            ),
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppPaddings.screenList,
          itemCount: totalCount,
          separatorBuilder: (_, _) => const SizedBox(height: AppPaddings.sm),
          itemBuilder: (context, index) {
            if (index >= filteredSeekers.length) {
              return const LoadingView(isCompact: true);
            }

            final seeker = filteredSeekers[index];
            return _RegisteredSeekerCard(
              seeker: seeker,
              catalog: catalog,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => RegisteredSeekerDetailPage(
                      currentUser: widget.user,
                      seeker: seeker,
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: InkWell(
        onTap: onTap,
        borderRadius: AppPaddings.borderRadiusFull,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppPaddings.md,
            vertical: AppPaddings.xs,
          ),
          decoration: isSelected
              ? AppStyles.selectedPillDecoration
              : AppStyles.pillDecoration,
          child: Text(
            label,
            style: AppStyles.labelMedium.copyWith(
              color:
                  isSelected ? AppColors.onPrimary : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _RegisteredSeekerCard extends StatelessWidget {
  const _RegisteredSeekerCard({
    required this.seeker,
    required this.catalog,
    required this.onTap,
  });

  final AppUser seeker;
  final ProfessionCatalog catalog;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final displayName =
        seeker.hasFullName ? seeker.fullName : AppStrings.notAdded;

    return Material(
      color: AppColors.surface,
      borderRadius: AppPaddings.borderRadiusLg,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppPaddings.borderRadiusLg,
        child: Container(
          width: double.infinity,
          padding: AppPaddings.card,
          decoration: AppStyles.cardDecoration,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              InitialsAvatar(
                name: displayName,
                size: AppPaddings.avatarSm,
              ),
              const SizedBox(width: AppPaddings.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      style: AppStyles.titleSmall.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (seeker.hasPhone) ...[
                      const SizedBox(height: AppPaddings.xxs),
                      Text(
                        seeker.phone!,
                        style: AppStyles.bodySmall,
                      ),
                    ],
                    if (seeker.professions.isNotEmpty) ...[
                      const SizedBox(height: AppPaddings.xs),
                      Wrap(
                        spacing: AppPaddings.xxs,
                        runSpacing: AppPaddings.xxs,
                        children: seeker.professions.map((id) {
                          final name = catalog.findProfession(id)?.name ?? id;
                          return StatusBadge(
                            label: name,
                            tone: StatusBadgeTone.neutral,
                          );
                        }).toList(growable: false),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppPaddings.xs),
              const Icon(
                Icons.chevron_right,
                size: AppPaddings.iconMd,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
