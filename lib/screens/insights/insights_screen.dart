import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/journal.dart';
import '../../models/tag.dart';
import '../../providers/journal_provider.dart';
import '../../providers/tag_provider.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../widgets/common/diary_tab_bar.dart';
import '../../widgets/insights/mood_breakdown_panel.dart';
import '../../widgets/insights/tag_group_section.dart';
import '../../widgets/journal/journal_card.dart';

class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  Tag? _selectedTag;
  final Set<String> _selectedMoodNames = {};
  DiaryTab _activeTab = DiaryTab.all;

  void _selectTag(Tag tag) {
    setState(() {
      _selectedTag = tag;
      _selectedMoodNames.clear();
    });
  }

  void _toggleMood(String moodName) {
    final normalized = moodName.toLowerCase().trim();
    setState(() {
      if (!_selectedMoodNames.add(normalized)) {
        _selectedMoodNames.remove(normalized);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final journals = ref
        .watch(journalProvider)
        .allJournals
        .where((j) => j.deletedAt == null)
        .toList();
    final moodCategories = ref.watch(
      tagProvider.select((s) => s.collection.moods),
    );

    final activityCounts = <String, ({Tag tag, int count})>{};
    final peopleCounts = <String, ({Tag tag, int count})>{};
    final placeCounts = <String, ({Tag tag, int count})>{};

    for (final journal in journals) {
      for (final tag in journal.tags) {
        final target = switch (tag.type) {
          'activity' => activityCounts,
          'people' => peopleCounts,
          'place' => placeCounts,
          _ => null,
        };
        if (target == null) continue;
        final existing = target[tag.id];
        target[tag.id] = (
          tag: existing?.tag ?? tag,
          count: (existing?.count ?? 0) + 1,
        );
      }
    }

    List<({Tag tag, int count})> sorted(Map<String, ({Tag tag, int count})> m) {
      final list = m.values.toList()
        ..sort(
          (a, b) =>
              a.tag.name.toLowerCase().compareTo(b.tag.name.toLowerCase()),
        );
      return list;
    }

    final activities = sorted(activityCounts);
    final people = sorted(peopleCounts);
    final places = sorted(placeCounts);
    final hasAnyTags =
        activities.isNotEmpty || people.isNotEmpty || places.isNotEmpty;
    final matchingJournals = _selectedTag == null
        ? const <Journal>[]
        : journals
              .where((j) => j.tags.any((t) => t.id == _selectedTag!.id))
              .toList();

    return Scaffold(
      backgroundColor: AppColors.neutral1,
      body: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: !hasAnyTags
                  ? Center(
                      child: Text(
                        'Tag some entries with activities, people, or places to see insights here.',
                        style: AppTypography.body.copyWith(
                          color: AppColors.neutral9,
                        ),
                      ),
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 25%: Used Tags
                        Expanded(
                          flex: 1,
                          child: SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                TagGroupSection(
                                  title: 'Activities',
                                  items: activities,
                                  color: AppColors.connectorActivity,
                                  selectedTagId: _selectedTag?.id,
                                  onSelect: _selectTag,
                                ),
                                const SizedBox(height: AppSpacing.xxl),
                                TagGroupSection(
                                  title: 'People',
                                  items: people,
                                  color: AppColors.connectorPeople,
                                  selectedTagId: _selectedTag?.id,
                                  onSelect: _selectTag,
                                ),
                                const SizedBox(height: AppSpacing.xxl),
                                TagGroupSection(
                                  title: 'Places',
                                  items: places,
                                  color: AppColors.connectorPlaces,
                                  selectedTagId: _selectedTag?.id,
                                  onSelect: _selectTag,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xl),
                        // 25%: Co-occurring Moods
                        Expanded(
                          flex: 1,
                          child: Container(
                            height: double.infinity,
                            padding: const EdgeInsets.all(24),
                            decoration: ShapeDecoration(
                              color: AppColors.neutral1,
                              shape: ContinuousRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                                side: const BorderSide(
                                  color: AppColors.neutral5,
                                  width: 2,
                                ),
                              ),
                            ),
                            child: _selectedTag == null
                                ? Center(
                                    child: Text(
                                      'Select a tag on the left to inspect its mood breakdown.',
                                      style: AppTypography.body.copyWith(
                                        color: AppColors.neutral9,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  )
                                : MoodBreakdownPanel(
                                    selectedTag: _selectedTag!,
                                    matchingJournals: matchingJournals,
                                    moodCategories: moodCategories,
                                    selectedMoodNames: _selectedMoodNames,
                                    onToggleMood: _toggleMood,
                                  ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xl),
                        // 50%: Matched Journals
                        Expanded(
                          flex: 2,
                          child: _selectedTag == null
                              ? Center(
                                  child: Text(
                                    'Matched journal entries will appear here.',
                                    style: AppTypography.body.copyWith(
                                      color: AppColors.neutral9,
                                    ),
                                  ),
                                )
                              : Builder(
                                  builder: (context) {
                                    final moodFiltered =
                                        _selectedMoodNames.isEmpty
                                        ? matchingJournals
                                        : matchingJournals.where((j) {
                                            return j.tags.any(
                                              (t) =>
                                                  t.type == 'mood' &&
                                                  _selectedMoodNames.contains(
                                                    t.name.toLowerCase().trim(),
                                                  ),
                                            );
                                          }).toList();
                                    final matched = moodFiltered.where((j) {
                                      return switch (_activeTab) {
                                        DiaryTab.diary =>
                                          j.content.trim().isNotEmpty,
                                        DiaryTab.checkIns =>
                                          j.content.trim().isEmpty,
                                        DiaryTab.all => true,
                                      };
                                    }).toList();
                                    final diaryCount = moodFiltered
                                        .where(
                                          (j) => j.content.trim().isNotEmpty,
                                        )
                                        .length;
                                    final checkInCount = moodFiltered
                                        .where((j) => j.content.trim().isEmpty)
                                        .length;
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              '${matched.length} ${matched.length == 1 ? 'entry' : 'entries'} tagged with ${_selectedTag!.name}',
                                              style: AppTypography.body
                                                  .copyWith(
                                                    color: AppColors.neutral11
                                                        .withValues(alpha: 0.8),
                                                  ),
                                            ),
                                            const Spacer(),
                                            DiaryTabBar(
                                              currentTab: _activeTab,
                                              allCount: moodFiltered.length,
                                              diaryCount: diaryCount,
                                              checkInCount: checkInCount,
                                              onTabSelected: (tab) => setState(
                                                () => _activeTab = tab,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: AppSpacing.sm),
                                        if (matched.isEmpty)
                                          Expanded(
                                            child: Center(
                                              child: Text(
                                                'No matching entries.',
                                                style: AppTypography.body
                                                    .copyWith(
                                                      color: AppColors.neutral9,
                                                    ),
                                              ),
                                            ),
                                          )
                                        else
                                          Expanded(
                                            child: ListView.separated(
                                              itemCount: matched.length,
                                              separatorBuilder: (_, _) =>
                                                  const SizedBox(height: AppSpacing.sm),
                                              itemBuilder: (context, index) {
                                                return JournalCard(
                                                  journal: matched[index],
                                                );
                                              },
                                            ),
                                          ),
                                      ],
                                    );
                                  },
                                ),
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
