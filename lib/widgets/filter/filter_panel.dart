import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../models/tag.dart';
import '../../providers/journal_provider.dart';
import '../../providers/tag_provider.dart';
import '../../config/app_config.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../common/app_button.dart';
import '../../utils/debouncer.dart';
import '../../utils/color_utils.dart';
import '../form/tag_accordion.dart';
import '../journal/tag_pill.dart';

class FilterPanel extends ConsumerStatefulWidget {
  final VoidCallback onClose;

  const FilterPanel({super.key, required this.onClose});

  @override
  ConsumerState<FilterPanel> createState() => _FilterPanelState();
}

class _FilterPanelState extends ConsumerState<FilterPanel> {
  final TextEditingController _searchController = TextEditingController();
  late final Debouncer _searchDebouncer = Debouncer(AppConfig.searchDebounce);
  String _searchQuery = '';
  late String _activeMoodTab;
  final Set<String> _openAccordions = {'moods'};

  @override
  void initState() {
    super.initState();
    _searchController.text = ref.read(journalProvider).filter.searchTerm;
    _searchQuery = _searchController.text;
    final collection = ref.read(tagProvider).collection;
    _activeMoodTab = collection.moods.isNotEmpty
        ? collection.moods.first.name
        : 'Chill';
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchDebouncer.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    setState(() => _searchQuery = query.trim());
    _searchDebouncer.run(() {
      ref.read(journalProvider.notifier).setSearchTerm(query.trim());
    });
  }

  void _toggleAccordion(String key) {
    setState(() {
      if (_openAccordions.contains(key)) {
        _openAccordions.remove(key);
      } else {
        _openAccordions.add(key);
      }
    });
  }

  Color _parseMoodColor(String? colorStr) =>
      ColorUtils.parseHex(colorStr, fallback: AppColors.moodHappy);

  void _toggleBookmarked([bool? explicitValue]) {
    final current = ref.read(journalProvider).filter;
    final newBookmarked = explicitValue ?? !current.bookmarkedOnly;
    if (newBookmarked == current.bookmarkedOnly && explicitValue != null) {
      return;
    }
    ref
        .read(journalProvider.notifier)
        .setFilter(current.copyWith(bookmarkedOnly: newBookmarked));
    ref.read(journalProvider.notifier).loadJournals();
    if (mounted) setState(() {});
  }

  void _toggleHasFollowUps([bool? explicitValue]) {
    final current = ref.read(journalProvider).filter;
    final newValue = explicitValue ?? !current.hasFollowUps;
    if (newValue == current.hasFollowUps && explicitValue != null) return;
    ref
        .read(journalProvider.notifier)
        .setFilter(current.copyWith(hasFollowUps: newValue));
    if (mounted) setState(() {});
  }

  void _toggleHasQuotes([bool? explicitValue]) {
    final current = ref.read(journalProvider).filter;
    final newValue = explicitValue ?? !current.hasQuotes;
    if (newValue == current.hasQuotes && explicitValue != null) return;
    ref
        .read(journalProvider.notifier)
        .setFilter(current.copyWith(hasQuotes: newValue));
    if (mounted) setState(() {});
  }

  void _toggleMood(String name) {
    final current = ref.read(journalProvider).filter;
    final updated = List<String>.from(current.selectedMoods);
    if (updated.contains(name)) {
      updated.remove(name);
    } else {
      updated.add(name);
    }
    ref
        .read(journalProvider.notifier)
        .setFilter(current.copyWith(selectedMoods: updated));
  }

  void _toggleConnector(String name) {
    final current = ref.read(journalProvider).filter;
    final updated = List<String>.from(current.selectedConnectors);
    if (updated.contains(name)) {
      updated.remove(name);
    } else {
      updated.add(name);
    }
    ref
        .read(journalProvider.notifier)
        .setFilter(current.copyWith(selectedConnectors: updated));
  }

  void _clearAll() {
    _searchController.clear();
    setState(() => _searchQuery = '');
    ref.read(journalProvider.notifier).clearAllFilters();
  }

  @override
  Widget build(BuildContext context) {
    final journalState = ref.watch(journalProvider);
    final filter = journalState.filter;
    final tagCollection = ref.watch(tagProvider).collection;
    final isSearching = _searchQuery.isNotEmpty;
    final hasAnyFilter =
        filter.hasAdvancedFilters || filter.searchTerm.isNotEmpty;

    // Keep search field in sync if modified externally
    ref.listen(journalProvider.select((s) => s.filter.searchTerm), (_, next) {
      if (_searchController.text != next) {
        _searchController.text = next;
        setState(() => _searchQuery = next);
      }
    });

    // Ensure active mood tab exists
    if (tagCollection.moods.isNotEmpty &&
        !tagCollection.moods.any((m) => m.name == _activeMoodTab)) {
      _activeMoodTab = tagCollection.moods.first.name;
    }

    final activeMoodCategory = tagCollection.moods.firstWhere(
      (m) => m.name == _activeMoodTab,
      orElse: () => tagCollection.moods.isNotEmpty
          ? tagCollection.moods.first
          : const MoodCategory(id: '', name: 'Chill'),
    );

    // Filter tags when searching
    final matchingMoodTags = <Tag>[];
    final matchingActivities = <Tag>[];
    final matchingPeople = <Tag>[];
    final matchingPlaces = <Tag>[];

    if (isSearching) {
      final q = _searchQuery.toLowerCase();
      for (final m in tagCollection.moods) {
        for (final child in m.childTags) {
          if (child.name.toLowerCase().contains(q)) {
            matchingMoodTags.add(child.copyWith(color: m.color));
          }
        }
      }
      matchingActivities.addAll(
        tagCollection.activities.where((t) => t.name.toLowerCase().contains(q)),
      );
      matchingPeople.addAll(
        tagCollection.people.where((t) => t.name.toLowerCase().contains(q)),
      );
      matchingPlaces.addAll(
        tagCollection.places.where((t) => t.name.toLowerCase().contains(q)),
      );
    }

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.neutral2,
        border: Border(left: BorderSide(color: AppColors.neutral4, width: 2)),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 24,
            offset: Offset(-4, 0),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          children: [
            // Panel Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppColors.neutral4, width: 1.5),
                ),
              ),
              child: Row(
                children: [
                  Text(
                    'Search & Filter',
                    style: AppTypography.subtitle.copyWith(
                      color: AppColors.neutral11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  if (hasAnyFilter)
                    AppButton(
                      label: 'Reset',
                      size: AppButtonSize.small,
                      variant: AppButtonVariant.ghost,
                      onPressed: _clearAll,
                    ),
                  AppButton(
                    icon: PhosphorIconsRegular.x,
                    isIconOnly: true,
                    isCircle: true,
                    size: AppButtonSize.small,
                    variant: AppButtonVariant.ghost,
                    onPressed: widget.onClose,
                  ),
                ],
              ),
            ),

            // Search Input (exact TagSidebar design)
            Padding(
              padding: AppSpacing.paddingMd.copyWith(bottom: 0),
              child: Container(
                height: 42,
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
                    hintText: 'Search tags...',
                    hintStyle: AppTypography.caption.copyWith(
                      color: AppColors.neutral8,
                    ),
                    prefixIcon: const Icon(
                      PhosphorIconsRegular.magnifyingGlass,
                      size: 16,
                      color: AppColors.neutral9,
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? GestureDetector(
                            onTap: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                              ref
                                  .read(journalProvider.notifier)
                                  .setSearchTerm('');
                            },
                            child: const Icon(
                              PhosphorIconsRegular.x,
                              size: 14,
                              color: AppColors.neutral9,
                            ),
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
            ),

            // Tag Accordions List
            Expanded(
              child: SingleChildScrollView(
                padding: AppSpacing.paddingMd,
                child: Column(
                  children: [
                    // Bookmarked Switch Row
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: InkWell(
                        onTap: _toggleBookmarked,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: filter.bookmarkedOnly
                                ? AppColors.moodHappy.withValues(alpha: 0.12)
                                : AppColors.neutral4,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: filter.bookmarkedOnly
                                  ? AppColors.moodHappy.withValues(alpha: 0.4)
                                  : AppColors.neutral4,
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                filter.bookmarkedOnly
                                    ? PhosphorIconsFill.bookmarkSimple
                                    : PhosphorIconsRegular.bookmarkSimple,
                                size: 18,
                                color: filter.bookmarkedOnly
                                    ? AppColors.moodHappy
                                    : AppColors.neutral9,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  'Bookmarked only',
                                  style: AppTypography.label.copyWith(
                                    color: filter.bookmarkedOnly
                                        ? AppColors.moodHappy
                                        : AppColors.neutral12,
                                    fontWeight: filter.bookmarkedOnly
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                              Switch(
                                value: filter.bookmarkedOnly,
                                activeThumbColor: AppColors.moodHappy,
                                activeTrackColor: AppColors.moodHappy
                                    .withValues(alpha: 0.35),
                                inactiveThumbColor: AppColors.neutral9,
                                inactiveTrackColor: AppColors.neutral3,
                                trackOutlineColor:
                                    WidgetStateProperty.resolveWith((states) {
                                      if (states.contains(
                                        WidgetState.selected,
                                      )) {
                                        return AppColors.moodHappy;
                                      }
                                      return AppColors.neutral6;
                                    }),
                                trackOutlineWidth: WidgetStateProperty.all(1.5),
                                overlayColor: WidgetStateProperty.resolveWith((
                                  states,
                                ) {
                                  if (states.contains(WidgetState.hovered)) {
                                    return AppColors.moodHappy.withValues(
                                      alpha: 0.08,
                                    );
                                  }
                                  if (states.contains(WidgetState.pressed)) {
                                    return AppColors.moodHappy.withValues(
                                      alpha: 0.12,
                                    );
                                  }
                                  return null;
                                }),
                                onChanged: (val) => _toggleBookmarked(val),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Has Follow-ups Switch Row
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: InkWell(
                        onTap: _toggleHasFollowUps,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: filter.hasFollowUps
                                ? AppColors.primary9.withValues(alpha: 0.12)
                                : AppColors.neutral4,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: filter.hasFollowUps
                                  ? AppColors.primary9.withValues(alpha: 0.4)
                                  : AppColors.neutral4,
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                filter.hasFollowUps
                                    ? PhosphorIconsFill.chatCenteredDots
                                    : PhosphorIconsRegular.chatCenteredDots,
                                size: 18,
                                color: filter.hasFollowUps
                                    ? AppColors.primary9
                                    : AppColors.neutral9,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  'Has follow-ups',
                                  style: AppTypography.label.copyWith(
                                    color: filter.hasFollowUps
                                        ? AppColors.primary9
                                        : AppColors.neutral12,
                                    fontWeight: filter.hasFollowUps
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                              Switch(
                                value: filter.hasFollowUps,
                                activeThumbColor: AppColors.primary9,
                                activeTrackColor: AppColors.primary9.withValues(
                                  alpha: 0.35,
                                ),
                                inactiveThumbColor: AppColors.neutral9,
                                inactiveTrackColor: AppColors.neutral3,
                                trackOutlineColor:
                                    WidgetStateProperty.resolveWith((states) {
                                      if (states.contains(
                                        WidgetState.selected,
                                      )) {
                                        return AppColors.primary9;
                                      }
                                      return AppColors.neutral6;
                                    }),
                                trackOutlineWidth: WidgetStateProperty.all(1.5),
                                overlayColor: WidgetStateProperty.resolveWith((
                                  states,
                                ) {
                                  if (states.contains(WidgetState.hovered)) {
                                    return AppColors.primary9.withValues(
                                      alpha: 0.08,
                                    );
                                  }
                                  if (states.contains(WidgetState.pressed)) {
                                    return AppColors.primary9.withValues(
                                      alpha: 0.12,
                                    );
                                  }
                                  return null;
                                }),
                                onChanged: (val) => _toggleHasFollowUps(val),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Has Quotes Switch Row
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: InkWell(
                        onTap: _toggleHasQuotes,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: filter.hasQuotes
                                ? AppColors.connectorActivity.withValues(
                                    alpha: 0.12,
                                  )
                                : AppColors.neutral4,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: filter.hasQuotes
                                  ? AppColors.connectorActivity.withValues(
                                      alpha: 0.4,
                                    )
                                  : AppColors.neutral4,
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                filter.hasQuotes
                                    ? PhosphorIconsBold.repeat
                                    : PhosphorIconsRegular.repeat,
                                size: 18,
                                color: filter.hasQuotes
                                    ? AppColors.connectorActivity
                                    : AppColors.neutral9,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  'Has quotes',
                                  style: AppTypography.label.copyWith(
                                    color: filter.hasQuotes
                                        ? AppColors.connectorActivity
                                        : AppColors.neutral12,
                                    fontWeight: filter.hasQuotes
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                              Switch(
                                value: filter.hasQuotes,
                                activeThumbColor: AppColors.connectorActivity,
                                activeTrackColor: AppColors.connectorActivity
                                    .withValues(alpha: 0.35),
                                inactiveThumbColor: AppColors.neutral9,
                                inactiveTrackColor: AppColors.neutral3,
                                trackOutlineColor:
                                    WidgetStateProperty.resolveWith((states) {
                                      if (states.contains(
                                        WidgetState.selected,
                                      )) {
                                        return AppColors.connectorActivity;
                                      }
                                      return AppColors.neutral6;
                                    }),
                                trackOutlineWidth: WidgetStateProperty.all(1.5),
                                overlayColor: WidgetStateProperty.resolveWith((
                                  states,
                                ) {
                                  if (states.contains(WidgetState.hovered)) {
                                    return AppColors.connectorActivity
                                        .withValues(alpha: 0.08);
                                  }
                                  if (states.contains(WidgetState.pressed)) {
                                    return AppColors.connectorActivity
                                        .withValues(alpha: 0.12);
                                  }
                                  return null;
                                }),
                                onChanged: (val) => _toggleHasQuotes(val),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Moods Accordion (exact UI matching screenshot)
                    TagAccordion(
                      title: 'Moods',
                      icon: PhosphorIconsRegular.asterisk,
                      showStatus: false,
                      isExpanded: isSearching
                          ? matchingMoodTags.isNotEmpty
                          : _openAccordions.contains('moods'),
                      onToggle: () => _toggleAccordion('moods'),
                      child: isSearching
                          ? (matchingMoodTags.isEmpty
                                ? Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    child: Text(
                                      'No matching moods',
                                      style: AppTypography.caption.copyWith(
                                        color: AppColors.neutral8,
                                      ),
                                    ),
                                  )
                                : Wrap(
                                    spacing: AppSpacing.xxs,
                                    runSpacing: AppSpacing.xxs,
                                    children: matchingMoodTags
                                        .where(
                                          (tag) => !filter.selectedMoods
                                              .contains(tag.name),
                                        )
                                        .map((tag) {
                                          return TagPill(
                                            text: tag.name,
                                            color: _parseMoodColor(tag.color),
                                            isSelected: false,
                                            onTap: () => _toggleMood(tag.name),
                                          );
                                        })
                                        .toList(),
                                  ))
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Mood Tabs Pill Container
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: AppColors.neutral3,
                                    borderRadius: BorderRadius.circular(100),
                                    border: Border.all(
                                      color: AppColors.neutral5,
                                      width: 2,
                                    ),
                                  ),
                                  child: Row(
                                    children: tagCollection.moods.map((
                                      category,
                                    ) {
                                      final isActive =
                                          _activeMoodTab == category.name;
                                      final catColor = _parseMoodColor(
                                        category.color,
                                      );
                                      return Expanded(
                                        child: GestureDetector(
                                          onTap: () => setState(
                                            () =>
                                                _activeMoodTab = category.name,
                                          ),
                                          child: AnimatedContainer(
                                            duration: const Duration(
                                              milliseconds: 180,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isActive
                                                  ? catColor
                                                  : Colors.transparent,
                                              borderRadius:
                                                  BorderRadius.circular(100),
                                            ),
                                            child: Center(
                                              child: Text(
                                                category.name,
                                                style: AppTypography.label.copyWith(
                                                  color: isActive
                                                      ? AppColors.neutral1
                                                      : AppColors.neutral10,
                                                  fontWeight: isActive
                                                      ? FontWeight.bold
                                                      : FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm + AppSpacing.xxs),
                                Wrap(
                                  spacing: AppSpacing.xxs,
                                  runSpacing: AppSpacing.xxs,
                                  children: activeMoodCategory.childTags
                                      .where(
                                        (tag) => !filter.selectedMoods.contains(
                                          tag.name,
                                        ),
                                      )
                                      .map((tag) {
                                        return TagPill(
                                          text: tag.name,
                                          color: _parseMoodColor(
                                            activeMoodCategory.color,
                                          ),
                                          isSelected: false,
                                          onTap: () => _toggleMood(tag.name),
                                        );
                                      })
                                      .toList(),
                                ),
                              ],
                            ),
                    ),

                    // Activities Accordion
                    TagAccordion(
                      title: 'Activities',
                      icon: PhosphorIconsRegular.personSimpleBike,
                      showStatus: false,
                      isExpanded: isSearching
                          ? matchingActivities.isNotEmpty
                          : _openAccordions.contains('activities'),
                      onToggle: () => _toggleAccordion('activities'),
                      child: (isSearching && matchingActivities.isEmpty)
                          ? Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                'No matching activities',
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.neutral8,
                                ),
                              ),
                            )
                          : Wrap(
                              spacing: AppSpacing.xxs,
                              runSpacing: AppSpacing.xxs,
                              children:
                                  (isSearching
                                          ? matchingActivities
                                          : tagCollection.activities)
                                      .where(
                                        (tag) => !filter.selectedConnectors
                                            .contains(tag.name),
                                      )
                                      .map((tag) {
                                        return TagPill(
                                          text: tag.name,
                                          color: AppColors.connectorActivity,
                                          isSelected: false,
                                          onTap: () =>
                                              _toggleConnector(tag.name),
                                        );
                                      })
                                      .toList(),
                            ),
                    ),

                    // People Accordion
                    TagAccordion(
                      title: 'People',
                      icon: PhosphorIconsRegular.users,
                      showStatus: false,
                      isExpanded: isSearching
                          ? matchingPeople.isNotEmpty
                          : _openAccordions.contains('people'),
                      onToggle: () => _toggleAccordion('people'),
                      child: (isSearching && matchingPeople.isEmpty)
                          ? Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                'No matching people',
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.neutral8,
                                ),
                              ),
                            )
                          : Wrap(
                              spacing: AppSpacing.xxs,
                              runSpacing: AppSpacing.xxs,
                              children:
                                  (isSearching
                                          ? matchingPeople
                                          : tagCollection.people)
                                      .where(
                                        (tag) => !filter.selectedConnectors
                                            .contains(tag.name),
                                      )
                                      .map((tag) {
                                        return TagPill(
                                          text: tag.name,
                                          color: AppColors.connectorPeople,
                                          isSelected: false,
                                          onTap: () =>
                                              _toggleConnector(tag.name),
                                        );
                                      })
                                      .toList(),
                            ),
                    ),

                    // Places Accordion
                    TagAccordion(
                      title: 'Places',
                      icon: PhosphorIconsRegular.mapTrifold,
                      showStatus: false,
                      isExpanded: isSearching
                          ? matchingPlaces.isNotEmpty
                          : _openAccordions.contains('places'),
                      onToggle: () => _toggleAccordion('places'),
                      child: (isSearching && matchingPlaces.isEmpty)
                          ? Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                'No matching places',
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.neutral8,
                                ),
                              ),
                            )
                          : Wrap(
                              spacing: AppSpacing.xxs,
                              runSpacing: AppSpacing.xxs,
                              children:
                                  (isSearching
                                          ? matchingPlaces
                                          : tagCollection.places)
                                      .where(
                                        (tag) => !filter.selectedConnectors
                                            .contains(tag.name),
                                      )
                                      .map((tag) {
                                        return TagPill(
                                          text: tag.name,
                                          color: AppColors.connectorPlaces,
                                          isSelected: false,
                                          onTap: () =>
                                              _toggleConnector(tag.name),
                                        );
                                      })
                                      .toList(),
                            ),
                    ),
                  ],
                ),
              ),
            ),

            // Footer
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: AppColors.neutral4, width: 1.5),
                ),
              ),
              child: Row(
                children: [
                  Text(
                    '${journalState.filteredJournals.length} entries match',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.neutral10,
                    ),
                  ),
                  const Spacer(),
                  AppButton(
                    label: 'Done',
                    size: AppButtonSize.medium,
                    variant: AppButtonVariant.primary,
                    onPressed: widget.onClose,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
