import 'dart:math' as math;
import 'package:material_ui/material_ui.dart' hide LoadingIndicator;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:window_manager/window_manager.dart';
import '../../providers/journal_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/diary_tab_bar.dart';
import '../../utils/app_date_format.dart';
import '../../widgets/common/action_pill_button.dart';
import '../../widgets/common/loading_indicator.dart';
import '../../widgets/filter/filter_panel.dart';
import '../../widgets/journal/journal_card.dart';
import '../../widgets/journal/tag_pill.dart';

class DiaryScreen extends ConsumerStatefulWidget {
  const DiaryScreen({super.key});

  @override
  ConsumerState<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends ConsumerState<DiaryScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _isFilterPanelOpen = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(journalProvider.notifier).loadJournals();
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(journalProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final journalState = ref.watch(journalProvider);
    final filter = journalState.filter;
    final hasActiveFilters =
        filter.hasAdvancedFilters || filter.searchTerm.isNotEmpty;
    final activeFilterCount =
        (filter.searchTerm.isNotEmpty ? 1 : 0) +
        (filter.bookmarkedOnly ? 1 : 0) +
        (filter.hasFollowUps ? 1 : 0) +
        (filter.hasQuotes ? 1 : 0) +
        (filter.startDate != null ? 1 : 0) +
        filter.selectedMoods.length +
        filter.selectedConnectors.length;

    final screenWidth = MediaQuery.of(context).size.width;
    final panelWidth = math.min(screenWidth * 0.9, 380.0);

    return Scaffold(
      backgroundColor: AppColors.neutral1,
      body: Stack(
        children: [
          // Main Diary Timeline Column
          Column(
            children: [
              // Sticky Header Bar at top of timeline
              Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 768),
                  decoration: const BoxDecoration(
                    color: AppColors.neutral1,
                    border: Border(
                      left: BorderSide(color: AppColors.neutral4, width: 2),
                      right: BorderSide(color: AppColors.neutral4, width: 2),
                      bottom: BorderSide(color: AppColors.neutral4, width: 2),
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          DiaryTabBar(
                            currentTab: filter.tab,
                            diaryCount: journalState.diaryCount,
                            checkInCount: journalState.checkInsCount,
                            allCount: journalState.allCount,
                            onTabSelected: (tab) {
                              ref.read(journalProvider.notifier).setTab(tab);
                            },
                          ),

                          Expanded(
                            child: DragToMoveArea(
                              child: const SizedBox(height: AppSpacing.xxxl - AppSpacing.xxxs),
                            ),
                          ),

                          // Search & Filter Trigger Button
                          InkWell(
                            onTap: () {
                              setState(() {
                                _isFilterPanelOpen = !_isFilterPanelOpen;
                              });
                            },
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              height: 40,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              decoration: ShapeDecoration(
                                color: (hasActiveFilters || _isFilterPanelOpen)
                                    ? AppColors.neutral4
                                    : AppColors.neutral3,
                                shape: ContinuousRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: BorderSide(
                                    color:
                                        (hasActiveFilters || _isFilterPanelOpen)
                                        ? AppColors.neutral6
                                        : AppColors.neutral5,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  PhosphorIcon(
                                    hasActiveFilters
                                        ? PhosphorIconsFill.funnel
                                        : PhosphorIconsDuotone.funnel,
                                    size: 16,
                                    color:
                                        (hasActiveFilters || _isFilterPanelOpen)
                                        ? AppColors.neutral12
                                        : AppColors.neutral10,
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Text(
                                    'Search & Filter',
                                    style: AppTypography.label.copyWith(
                                      color:
                                          (hasActiveFilters ||
                                              _isFilterPanelOpen)
                                          ? AppColors.neutral12
                                          : AppColors.neutral11,
                                      fontWeight:
                                          (hasActiveFilters ||
                                              _isFilterPanelOpen)
                                          ? FontWeight.w600
                                          : FontWeight.w500,
                                    ),
                                  ),
                                  if (hasActiveFilters) ...[
                                    const SizedBox(width: AppSpacing.xs),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 1,
                                      ),
                                      decoration: ShapeDecoration(
                                        color: AppColors.primary9,
                                        shape: ContinuousRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        '$activeFilterCount',
                                        style: AppTypography.tagline.copyWith(
                                          color: AppColors.neutral1,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),

                      // Active filter chips preview
                      if (hasActiveFilters) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xxs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (filter.searchTerm.isNotEmpty)
                              TagPill(
                                text: '"${filter.searchTerm}"',
                                color: AppColors.primary9,
                                isSelected: true,
                                onRemove: () {
                                  ref
                                      .read(journalProvider.notifier)
                                      .setSearchTerm('');
                                },
                              ),
                            if (filter.bookmarkedOnly)
                              TagPill(
                                text: 'Bookmarked',
                                color: AppColors.moodHappy,
                                isSelected: true,
                                onRemove: () {
                                  ref
                                      .read(journalProvider.notifier)
                                      .setFilter(
                                        filter.copyWith(bookmarkedOnly: false),
                                      );
                                  ref
                                      .read(journalProvider.notifier)
                                      .loadJournals();
                                },
                              ),
                            if (filter.hasFollowUps)
                              TagPill(
                                text: 'Has follow-ups',
                                color: AppColors.primary9,
                                isSelected: true,
                                onRemove: () {
                                  ref
                                      .read(journalProvider.notifier)
                                      .setFilter(
                                        filter.copyWith(hasFollowUps: false),
                                      );
                                },
                              ),
                            if (filter.hasQuotes)
                              TagPill(
                                text: 'Has quotes',
                                color: AppColors.connectorActivity,
                                isSelected: true,
                                onRemove: () {
                                  ref
                                      .read(journalProvider.notifier)
                                      .setFilter(
                                        filter.copyWith(hasQuotes: false),
                                      );
                                },
                              ),
                            if (filter.startDate != null &&
                                filter.endDate != null)
                              TagPill(
                                text: AppDateFormat.dateRange(
                                  filter.startDate!,
                                  filter.endDate!,
                                ),
                                color: AppColors.primary9,
                                isSelected: true,
                                onRemove: () {
                                  ref
                                      .read(journalProvider.notifier)
                                      .setFilter(
                                        filter.copyWith(clearDates: true),
                                      );
                                },
                              ),
                            ...filter.selectedMoods.map(
                              (m) => TagPill(
                                text: m,
                                color: AppColors.primary9,
                                isSelected: true,
                                onRemove: () {
                                  final updated = List<String>.from(
                                    filter.selectedMoods,
                                  )..remove(m);
                                  ref
                                      .read(journalProvider.notifier)
                                      .setFilter(
                                        filter.copyWith(selectedMoods: updated),
                                      );
                                },
                              ),
                            ),
                            ...filter.selectedConnectors.map(
                              (c) => TagPill(
                                text: c,
                                color: AppColors.connectorActivity,
                                isSelected: true,
                                onRemove: () {
                                  final updated = List<String>.from(
                                    filter.selectedConnectors,
                                  )..remove(c);
                                  ref
                                      .read(journalProvider.notifier)
                                      .setFilter(
                                        filter.copyWith(
                                          selectedConnectors: updated,
                                        ),
                                      );
                                },
                              ),
                            ),
                            AppButton(
                              label: 'Clear all',
                              size: AppButtonSize.small,
                              variant: AppButtonVariant.ghost,
                              onPressed: () {
                                ref
                                    .read(journalProvider.notifier)
                                    .clearAllFilters();
                              },
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // Timeline Content (full width so scrollbar is aligned to the right edge of the screen)
              Expanded(
                child:
                    journalState.isLoading && journalState.allJournals.isEmpty
                    ? Align(
                        alignment: Alignment.topCenter,
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 768),
                          width: double.infinity,
                          height: double.infinity,
                          decoration: const BoxDecoration(
                            color: AppColors.neutral1,
                            border: Border(
                              left: BorderSide(
                                color: AppColors.neutral4,
                                width: 2,
                              ),
                              right: BorderSide(
                                color: AppColors.neutral4,
                                width: 2,
                              ),
                              bottom: BorderSide(
                                color: AppColors.neutral4,
                                width: 2,
                              ),
                            ),
                          ),
                          child: const LoadingIndicator(
                            message: 'Loading your diary...',
                          ),
                        ),
                      )
                    : journalState.error != null &&
                          journalState.allJournals.isEmpty
                    ? Align(
                        alignment: Alignment.topCenter,
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 768),
                          width: double.infinity,
                          height: double.infinity,
                          decoration: const BoxDecoration(
                            color: AppColors.neutral1,
                            border: Border(
                              left: BorderSide(
                                color: AppColors.neutral4,
                                width: 2,
                              ),
                              right: BorderSide(
                                color: AppColors.neutral4,
                                width: 2,
                              ),
                              bottom: BorderSide(
                                color: AppColors.neutral4,
                                width: 2,
                              ),
                            ),
                          ),
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const PhosphorIcon(
                                  PhosphorIconsDuotone.warningCircle,
                                  size: 48,
                                  color: AppColors.moodStress,
                                ),
                                const SizedBox(height: AppSpacing.md),
                                Text(
                                  'Failed to load diary entries',
                                  style: AppTypography.heading6.copyWith(
                                    color: AppColors.neutral12,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  journalState.error!,
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.neutral10,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: AppSpacing.md),
                                AppButton(
                                  label: 'Retry',
                                  size: AppButtonSize.medium,
                                  variant: AppButtonVariant.primary,
                                  onPressed: () => ref
                                      .read(journalProvider.notifier)
                                      .loadJournals(),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : journalState.filteredJournals.isEmpty
                    ? Align(
                        alignment: Alignment.topCenter,
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 768),
                          width: double.infinity,
                          height: double.infinity,
                          decoration: const BoxDecoration(
                            color: AppColors.neutral1,
                            border: Border(
                              left: BorderSide(
                                color: AppColors.neutral4,
                                width: 2,
                              ),
                              right: BorderSide(
                                color: AppColors.neutral4,
                                width: 2,
                              ),
                              bottom: BorderSide(
                                color: AppColors.neutral4,
                                width: 2,
                              ),
                            ),
                          ),
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          child: Container(
                            width: double.infinity,
                            height: double.infinity,
                            decoration: ShapeDecoration(
                              gradient: const RadialGradient(
                                radius: 0.8,
                                colors: [
                                  AppColors.surfaceGradientStart,
                                  AppColors.surfaceGradientEnd,
                                ],
                              ),
                              shape: ContinuousRectangleBorder(
                                borderRadius: AppRadius.radiusModal,
                                side: const BorderSide(
                                  color: AppColors.neutral4,
                                  style: BorderStyle.solid,
                                  width: 2,
                                ),
                              ),
                            ),
                            child: Center(
                              child: SingleChildScrollView(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    PhosphorIcon(
                                      journalState.filter.tab ==
                                              DiaryTab.checkIns
                                          ? PhosphorIconsDuotone.tag
                                          : PhosphorIconsDuotone.notePencil,
                                      size: 56,
                                      color: AppColors.neutral8,
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    Text(
                                      journalState.filter.hasAdvancedFilters ||
                                              journalState
                                                  .filter
                                                  .searchTerm
                                                  .isNotEmpty
                                          ? (journalState.filter.tab ==
                                                    DiaryTab.checkIns
                                                ? 'No check-ins match your filters'
                                                : 'No journal entries match your filters')
                                          : (journalState.filter.tab ==
                                                    DiaryTab.checkIns
                                                ? 'No check-ins yet'
                                                : 'Your diary is currently empty'),
                                      style: AppTypography.heading6.copyWith(
                                        color: AppColors.neutral10,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      journalState.filter.tab ==
                                              DiaryTab.checkIns
                                          ? 'Entries without text (tags only) will appear here.'
                                          : 'Click "New Journal" in the sidebar to write an entry.',
                                      style: AppTypography.body.copyWith(
                                        color: AppColors.neutral8,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                    : Scrollbar(
                        controller: _scrollController,
                        interactive: true,
                        thumbVisibility: true,
                        child: ListView.builder(
                          controller: _scrollController,
                          itemCount:
                              journalState.filteredJournals.length +
                              (journalState.hasMore ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index >= journalState.filteredJournals.length) {
                              return Center(
                                child: Container(
                                  constraints: const BoxConstraints(
                                    maxWidth: 768,
                                  ),
                                  decoration: const BoxDecoration(
                                    border: Border(
                                      left: BorderSide(
                                        color: AppColors.neutral4,
                                        width: 2,
                                      ),
                                      right: BorderSide(
                                        color: AppColors.neutral4,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 32,
                                  ),
                                  child: const Center(
                                    child: SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.neutral9,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }

                            final journal =
                                journalState.filteredJournals[index];
                            return Center(
                              child: Container(
                                constraints: const BoxConstraints(
                                  maxWidth: 768,
                                ),
                                decoration: const BoxDecoration(
                                  border: Border(
                                    left: BorderSide(
                                      color: AppColors.neutral4,
                                      width: 2,
                                    ),
                                    right: BorderSide(
                                      color: AppColors.neutral4,
                                      width: 2,
                                    ),
                                  ),
                                ),
                                child: JournalCard(
                                  key: ValueKey(journal.id),
                                  journal: journal,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ],
          ),

          // Bottom Right Floating Action Pill
          Positioned(
            right: 28,
            bottom: 28,
            child: ActionPillButton(
              label: 'New Journal',
              icon: PhosphorIconsFill.notepad,
              onTap: () => context.push('/new'),
            ),
          ),

          // Backdrop barrier (closes panel when clicked outside)
          if (_isFilterPanelOpen)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  setState(() {
                    _isFilterPanelOpen = false;
                  });
                },
                child: const SizedBox.expand(),
              ),
            ),

          // Right-side Filter Panel
          AnimatedPositioned(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            top: 0,
            bottom: 0,
            right: _isFilterPanelOpen ? 0 : -panelWidth,
            width: panelWidth,
            child: IgnorePointer(
              ignoring: !_isFilterPanelOpen,
              child: FilterPanel(
                onClose: () {
                  setState(() {
                    _isFilterPanelOpen = false;
                  });
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
