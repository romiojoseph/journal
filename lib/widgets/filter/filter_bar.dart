import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../providers/journal_provider.dart';
import '../../providers/tag_provider.dart';
import '../../config/app_config.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../utils/app_date_format.dart';
import '../../utils/debouncer.dart';
import '../../utils/mood_utils.dart';
import '../common/app_button.dart';
import '../journal/tag_pill.dart';
import 'filter_modal.dart';

class FilterBar extends ConsumerStatefulWidget {
  const FilterBar({super.key});

  @override
  ConsumerState<FilterBar> createState() => _FilterBarState();
}

class _FilterBarState extends ConsumerState<FilterBar> {
  final TextEditingController _searchController = TextEditingController();
  late final Debouncer _searchDebouncer = Debouncer(AppConfig.searchDebounce);

  @override
  void initState() {
    super.initState();
    _searchController.text = ref.read(journalProvider).filter.searchTerm;
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchDebouncer.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _searchDebouncer.run(() {
      ref.read(journalProvider.notifier).setSearchTerm(query);
    });
  }

  void _openFilterModal() {
    final currentFilter = ref.read(journalProvider).filter;
    showDialog(
      context: context,
      builder: (context) => FilterModal(
        currentFilter: currentFilter,
        onApply: (updated) {
          ref.read(journalProvider.notifier).setFilter(updated);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(journalProvider.select((s) => s.filter));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: const BoxDecoration(
        color: AppColors.neutral1,
        border: Border(
          bottom: BorderSide(color: AppColors.neutral4, width: 2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Search Input (Next.js tactile search box)
              Expanded(
                child: Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.neutral3,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.neutral4, width: 2),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    style: AppTypography.body.copyWith(
                      color: AppColors.neutral12,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search journals & follow-ups...',
                      hintStyle: AppTypography.body.copyWith(
                        color: AppColors.neutral8,
                      ),
                      prefixIcon: const PhosphorIcon(PhosphorIconsDuotone.magnifyingGlass, size: 18, color: AppColors.neutral9),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? AppButton(
                              icon: PhosphorIconsDuotone.x,
                              isIconOnly: true,
                              isCircle: true,
                              size: AppButtonSize.small,
                              variant: AppButtonVariant.ghost,
                              onPressed: () {
                                _searchController.clear();
                                ref.read(journalProvider.notifier).setSearchTerm('');
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: AppSpacing.md),

              // Filter button (Next.js tactile pill button)
              InkWell(
                onTap: _openFilterModal,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: AppColors.neutral3,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: filter.hasAdvancedFilters ? AppColors.primary9 : AppColors.neutral4,
                      width: 2,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PhosphorIcon(
                        filter.hasAdvancedFilters ? PhosphorIconsFill.funnel : PhosphorIconsDuotone.funnel,
                        size: 18,
                        color: filter.hasAdvancedFilters ? AppColors.primary9 : AppColors.neutral10,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        'Filter',
                        style: AppTypography.body.copyWith(
                          color: filter.hasAdvancedFilters ? AppColors.primary9 : AppColors.neutral10,
                          fontWeight: filter.hasAdvancedFilters ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                      if (filter.hasAdvancedFilters) ...[
                        const SizedBox(width: AppSpacing.xs - AppSpacing.xxs),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.primary9,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Active filter chips
          if (filter.hasAdvancedFilters) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xxs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (filter.bookmarkedOnly)
                  TagPill(
                    text: 'Bookmarked',
                    color: AppColors.moodHappy,
                    isSelected: true,
                    onRemove: () {
                      ref.read(journalProvider.notifier).setFilter(
                            filter.copyWith(bookmarkedOnly: false),
                          );
                    },
                  ),
                if (filter.hasFollowUps)
                  TagPill(
                    text: 'Has follow-ups',
                    color: AppColors.primary9,
                    isSelected: true,
                    onRemove: () {
                      ref.read(journalProvider.notifier).setFilter(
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
                      ref.read(journalProvider.notifier).setFilter(
                            filter.copyWith(hasQuotes: false),
                          );
                    },
                  ),
                if (filter.startDate != null && filter.endDate != null)
                  TagPill(
                    text: AppDateFormat.dateRange(filter.startDate!, filter.endDate!),
                    color: AppColors.primary9,
                    isSelected: true,
                    onRemove: () {
                      ref.read(journalProvider.notifier).setFilter(
                            filter.copyWith(clearDates: true),
                          );
                    },
                  ),
                ...filter.selectedMoods.map((m) {
                      final tagCollection = ref.read(tagProvider).collection;
                      Color moodColor = AppColors.primary9;
                      for (final cat in tagCollection.moods) {
                        final match = cat.childTags.where((t) => t.name == m);
                        if (match.isNotEmpty) {
                          moodColor = MoodUtils.getMoodColor(
                            match.first,
                            tagCollection.moods,
                          );
                          break;
                        }
                      }
                      return TagPill(
                        text: m,
                        color: moodColor,
                        isSelected: true,
                        onRemove: () {
                          final updated = List<String>.from(filter.selectedMoods)..remove(m);
                          ref.read(journalProvider.notifier).setFilter(
                                filter.copyWith(selectedMoods: updated),
                              );
                        },
                      );
                    }),
                ...filter.selectedConnectors.map((c) {
                      final tagCollection = ref.read(tagProvider).collection;
                      final Color connectorColor;
                      if (tagCollection.people.any((t) => t.name == c)) {
                        connectorColor = AppColors.connectorPeople;
                      } else if (tagCollection.places.any((t) => t.name == c)) {
                        connectorColor = AppColors.connectorPlaces;
                      } else {
                        connectorColor = AppColors.connectorActivity;
                      }
                      return TagPill(
                        text: c,
                        color: connectorColor,
                        isSelected: true,
                        onRemove: () {
                          final updated = List<String>.from(filter.selectedConnectors)..remove(c);
                          ref.read(journalProvider.notifier).setFilter(
                                filter.copyWith(selectedConnectors: updated),
                              );
                        },
                      );
                    }),
                AppButton(
                  label: 'Clear all',
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.ghost,
                  onPressed: () {
                    ref.read(journalProvider.notifier).clearFilters();
                  },
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
