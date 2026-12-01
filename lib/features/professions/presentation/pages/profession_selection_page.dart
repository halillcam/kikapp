import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/constants/paddings.dart';
import '../../../../core/constants/strings.dart';
import '../../../../core/constants/styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/cubit/auth_cubit.dart';
import '../../cubit/professions_cubit.dart';
import '../../cubit/professions_state.dart';
import '../../data/models/interest_keys_builder.dart';
import '../widgets/profession_selector_tile.dart';

/// Profil tamamlama / meslek ve alt kategori seçimi ekranı (Ekran 5).
///
/// Hem ilk kayıt sonrası kurulumda (`isOnboarding: true`) hem de Profil/İlanlar
/// ekranından meslek düzenlerken (`isOnboarding: false`) ortak olarak kullanılır.
class ProfessionSelectionPage extends StatefulWidget {
  const ProfessionSelectionPage({
    super.key,
    required this.uid,
    this.initialProfessions = const [],
    this.initialSubProfessions = const [],
    this.isOnboarding = false,
  });

  final String uid;
  final List<String> initialProfessions;
  final List<String> initialSubProfessions;
  final bool isOnboarding;

  @override
  State<ProfessionSelectionPage> createState() =>
      _ProfessionSelectionPageState();
}

class _ProfessionSelectionPageState extends State<ProfessionSelectionPage> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    context.read<ProfessionsCubit>().loadCatalog(
          initialProfessions: widget.initialProfessions,
          initialSubProfessions: widget.initialSubProfessions,
        );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    final professionsCubit = context.read<ProfessionsCubit>();
    final authCubit = context.read<AuthCubit>();

    final saved = await professionsCubit.saveProfessions(widget.uid);
    if (!saved || !mounted) return;

    await authCubit.refreshUserProfile();
    if (!mounted) return;

    if (!widget.isOnboarding) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text(AppStrings.professionsUpdatedMessage)),
        );
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isOnboarding
              ? AppStrings.appName
              : AppStrings.selectProfessionsTitle,
        ),
        centerTitle: widget.isOnboarding,
        automaticallyImplyLeading: !widget.isOnboarding,
        actions: widget.isOnboarding
            ? [
                TextButton(
                  onPressed: () => context.read<AuthCubit>().signOut(),
                  child: Text(
                    AppStrings.logout,
                    style: AppStyles.labelMedium,
                  ),
                ),
              ]
            : null,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(AppPaddings.dividerThickness),
          child: Divider(),
        ),
      ),
      body: BlocConsumer<ProfessionsCubit, ProfessionsState>(
        listener: (context, state) {
          if (state is ProfessionsLoaded && state.failure != null) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text(state.failure!.message)),
              );
          }
        },
        builder: (context, state) {
          if (state is ProfessionsInitial || state is ProfessionsLoading) {
            return const LoadingView();
          }

          if (state is ProfessionsError) {
            return ErrorView(
              message: state.failure.message,
              onRetry: () => context.read<ProfessionsCubit>().loadCatalog(
                    initialProfessions: widget.initialProfessions,
                    initialSubProfessions: widget.initialSubProfessions,
                    forceRefresh: true,
                  ),
            );
          }

          final loaded = state as ProfessionsLoaded;
          final query = _searchQuery.trim().toLowerCase();
          final filteredItems = query.isEmpty
              ? loaded.catalog.items
              : loaded.catalog.items.where((profession) {
                  if (profession.name.toLowerCase().contains(query)) {
                    return true;
                  }
                  return profession.subs.any(
                    (sub) => sub.name.toLowerCase().contains(query),
                  );
                }).toList(growable: false);

          return SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: AppPaddings.screenList,
                    children: [
                      Text(
                        AppStrings.selectProfessionsHeading,
                        style: AppStyles.headline,
                      ),
                      const SizedBox(height: AppPaddings.xxs),
                      Text(
                        AppStrings.selectProfessionsSubtitle,
                        style: AppStyles.bodySmall,
                      ),
                      const SizedBox(height: AppPaddings.md),
                      AppTextField(
                        controller: _searchController,
                        hintText: AppStrings.searchProfessionsHint,
                        prefixIcon: Icons.search,
                        onChanged: (value) =>
                            setState(() => _searchQuery = value),
                      ),
                      if (loaded.isMaxProfessionsReached) ...[
                        const SizedBox(height: AppPaddings.sm),
                        Container(
                          padding: AppPaddings.cardCompact,
                          decoration: AppStyles.infoBannerDecoration,
                          child: Row(
                            children: [
                              const Icon(
                                Icons.info_outline,
                                size: AppPaddings.iconSm,
                                color: AppColors.textPrimary,
                              ),
                              const SizedBox(width: AppPaddings.xs),
                              Expanded(
                                child: Text(
                                  AppStrings.maxProfessionsBanner,
                                  style: AppStyles.bodySmall.copyWith(
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: AppPaddings.lg),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            AppStrings.professionListSectionLabel,
                            style: AppStyles.sectionLabel,
                          ),
                          StatusBadge(
                            label: AppStrings.selectedProfessionsCount(
                              loaded.selectedCount,
                              InterestKeysBuilder.maxProfessions,
                            ),
                            tone: loaded.isMaxProfessionsReached
                                ? StatusBadgeTone.solidDark
                                : StatusBadgeTone.neutral,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppPaddings.sm),
                      ...filteredItems.map((profession) {
                        final isSelected =
                            loaded.isProfessionSelected(profession.id);
                        final isDisabled =
                            loaded.isMaxProfessionsReached && !isSelected;

                        return Padding(
                          padding:
                              const EdgeInsets.only(bottom: AppPaddings.sm),
                          child: ProfessionSelectorTile(
                            profession: profession,
                            isSelected: isSelected,
                            isDisabled: isDisabled,
                            selectedSubIds: loaded.selectedSubProfessions,
                            onToggleProfession: () => context
                                .read<ProfessionsCubit>()
                                .toggleProfession(profession.id),
                            onToggleSubProfession: (subId) => context
                                .read<ProfessionsCubit>()
                                .toggleSubProfession(profession.id, subId),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                Container(
                  padding: AppPaddings.screen,
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(
                      top: BorderSide(
                        color: AppColors.border,
                        width: AppPaddings.borderWidth,
                      ),
                    ),
                  ),
                  child: AppButton(
                    label: widget.isOnboarding
                        ? AppStrings.continueText
                        : AppStrings.saveChanges,
                    isLoading: loaded.isSaving,
                    onPressed: loaded.canSave ? _handleSave : null,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
