import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../models/tag.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../utils/color_utils.dart';
import '../journal/tag_pill.dart';
import 'tag_accordion.dart';

class TagSidebar extends StatefulWidget {
  final TagCollection tagCollection;
  final List<Tag> selectedTags;
  final ValueChanged<Tag> onTagSelected;
  final ValueChanged<Tag> onTagRemoved;

  const TagSidebar({
    super.key,
    required this.tagCollection,
    required this.selectedTags,
    required this.onTagSelected,
    required this.onTagRemoved,
  });

  @override
  State<TagSidebar> createState() => _TagSidebarState();
}

class _TagSidebarState extends State<TagSidebar> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  late String _activeMoodTab;
  final Set<String> _openAccordions = {'moods'};

  @override
  void initState() {
    super.initState();
    _activeMoodTab = widget.tagCollection.moods.isNotEmpty
        ? widget.tagCollection.moods.first.name
        : '';
  }

  @override
  void didUpdateWidget(covariant TagSidebar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tagCollection.moods.isNotEmpty &&
        !widget.tagCollection.moods.any((m) => m.name == _activeMoodTab)) {
      _activeMoodTab = widget.tagCollection.moods.first.name;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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

  @override
  Widget build(BuildContext context) {
    final collection = widget.tagCollection;
    final isSearching = _searchQuery.isNotEmpty;

    // Filter tags when searching
    final matchingMoodTags = <Tag>[];
    final matchingActivities = <Tag>[];
    final matchingPeople = <Tag>[];
    final matchingPlaces = <Tag>[];

    if (isSearching) {
      final q = _searchQuery.toLowerCase();
      for (final m in collection.moods) {
        for (final child in m.childTags) {
          if (child.name.toLowerCase().contains(q)) {
            matchingMoodTags.add(child);
          }
        }
      }
      matchingActivities.addAll(
        collection.activities.where((t) => t.name.toLowerCase().contains(q)),
      );
      matchingPeople.addAll(
        collection.people.where((t) => t.name.toLowerCase().contains(q)),
      );
      matchingPlaces.addAll(
        collection.places.where((t) => t.name.toLowerCase().contains(q)),
      );
    }

    final activeMoodCategory = collection.moods.firstWhere(
      (m) => m.name == _activeMoodTab,
      orElse: () => collection.moods.isNotEmpty
          ? collection.moods.first
          : const MoodCategory(id: '', name: ''),
    );

    return Container(
      width: 380,
      decoration: const BoxDecoration(
        color: AppColors.neutral2,
        border: Border(left: BorderSide(color: AppColors.neutral5, width: 1)),
      ),
      child: Column(
        children: [
          // Search Input
          Padding(
            padding: AppSpacing.paddingMd,
            child: Container(
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.neutral3,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.neutral4, width: 2),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _searchQuery = val.trim()),
                style: AppTypography.caption.copyWith(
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

          // Tag Accordion Sections
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 24),
              child: Column(
                children: [
                  // Moods Accordion
                  TagAccordion(
                    title: 'Moods',
                    icon: PhosphorIconsRegular.asterisk,
                    isRequired: true,
                    isExpanded: isSearching
                        ? matchingMoodTags.isNotEmpty
                        : _openAccordions.contains('moods'),
                    onToggle: () => _toggleAccordion('moods'),
                    child: isSearching
                        ? Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            children: matchingMoodTags
                                .where(
                                  (tag) => !widget.selectedTags.any(
                                    (t) => t.id == tag.id,
                                  ),
                                )
                                .map((tag) {
                                  return TagPill(
                                    text: tag.name,
                                    color: _parseMoodColor(tag.color),
                                    isSelected: false,
                                    onTap: () => widget.onTagSelected(tag),
                                  );
                                })
                                .toList(),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Mood Tabs Pill Container (Next.js exact .moodTabs)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: AppColors.neutral5,
                                  borderRadius: BorderRadius.circular(100),
                                  border: Border.all(
                                    color: AppColors.neutral5,
                                    width: 2,
                                  ),
                                ),
                                child: Row(
                                  children: collection.moods.map((category) {
                                    final isActive =
                                        _activeMoodTab == category.name;
                                    final catColor = _parseMoodColor(
                                      category.color,
                                    );
                                    return Expanded(
                                      child: GestureDetector(
                                        onTap: () => setState(
                                          () => _activeMoodTab = category.name,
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
                                            borderRadius: BorderRadius.circular(
                                              100,
                                            ),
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
                                spacing: AppSpacing.xs,
                                runSpacing: AppSpacing.xs,
                                children: activeMoodCategory.childTags
                                    .where(
                                      (tag) => !widget.selectedTags.any(
                                        (t) => t.id == tag.id,
                                      ),
                                    )
                                    .map((tag) {
                                      return TagPill(
                                        text: tag.name,
                                        color: _parseMoodColor(
                                          activeMoodCategory.color,
                                        ),
                                        isSelected: false,
                                        onTap: () => widget.onTagSelected(
                                          tag.copyWith(
                                            color: activeMoodCategory.color,
                                          ),
                                        ),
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
                    isExpanded: isSearching
                        ? matchingActivities.isNotEmpty
                        : _openAccordions.contains('activities'),
                    onToggle: () => _toggleAccordion('activities'),
                    child: Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children:
                          (isSearching
                                  ? matchingActivities
                                  : collection.activities)
                              .where(
                                (tag) => !widget.selectedTags.any(
                                  (t) => t.id == tag.id,
                                ),
                              )
                              .map((tag) {
                                return TagPill(
                                  text: tag.name,
                                  color: AppColors.connectorActivity,
                                  isSelected: false,
                                  onTap: () => widget.onTagSelected(tag),
                                );
                              })
                              .toList(),
                    ),
                  ),

                  // People Accordion
                  TagAccordion(
                    title: 'People',
                    icon: PhosphorIconsRegular.users,
                    isExpanded: isSearching
                        ? matchingPeople.isNotEmpty
                        : _openAccordions.contains('people'),
                    onToggle: () => _toggleAccordion('people'),
                    child: Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children:
                          (isSearching ? matchingPeople : collection.people)
                              .where(
                                (tag) => !widget.selectedTags.any(
                                  (t) => t.id == tag.id,
                                ),
                              )
                              .map((tag) {
                                return TagPill(
                                  text: tag.name,
                                  color: AppColors.connectorPeople,
                                  isSelected: false,
                                  onTap: () => widget.onTagSelected(tag),
                                );
                              })
                              .toList(),
                    ),
                  ),

                  // Places Accordion
                  TagAccordion(
                    title: 'Places',
                    icon: PhosphorIconsRegular.mapTrifold,
                    isExpanded: isSearching
                        ? matchingPlaces.isNotEmpty
                        : _openAccordions.contains('places'),
                    onToggle: () => _toggleAccordion('places'),
                    child: Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children:
                          (isSearching ? matchingPlaces : collection.places)
                              .where(
                                (tag) => !widget.selectedTags.any(
                                  (t) => t.id == tag.id,
                                ),
                              )
                              .map((tag) {
                                return TagPill(
                                  text: tag.name,
                                  color: AppColors.connectorPlaces,
                                  isSelected: false,
                                  onTap: () => widget.onTagSelected(tag),
                                );
                              })
                              .toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
