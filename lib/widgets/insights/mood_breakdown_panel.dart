import 'package:material_ui/material_ui.dart';
import '../../models/journal.dart';
import '../../models/tag.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../utils/mood_utils.dart';
import '../journal/tag_pill.dart';

class MoodBreakdownPanel extends StatelessWidget {
  final Tag selectedTag;
  final List<Journal> matchingJournals;
  final List<MoodCategory> moodCategories;
  final Set<String> selectedMoodNames;
  final ValueChanged<String> onToggleMood;

  const MoodBreakdownPanel({
    super.key,
    required this.selectedTag,
    required this.matchingJournals,
    required this.moodCategories,
    this.selectedMoodNames = const {},
    required this.onToggleMood,
  });

  @override
  Widget build(BuildContext context) {
    final categoryMap =
        <String, ({String name, Color color, Map<String, int> moods})>{};

    for (final journal in matchingJournals) {
      for (final tag in journal.tags) {
        if (tag.type != 'mood') continue;
        final resolved = _resolveCategory(tag);
        final entry = categoryMap.putIfAbsent(
          resolved.name,
          () => (
            name: resolved.name,
            color: resolved.color,
            moods: <String, int>{},
          ),
        );
        final normalizedMood = tag.name.trim();
        entry.moods[normalizedMood] = (entry.moods[normalizedMood] ?? 0) + 1;
      }
    }

    final categories = categoryMap.values.toList()
      ..sort((a, b) {
        final aTotal = a.moods.values.fold<int>(0, (s, c) => s + c);
        final bTotal = b.moods.values.fold<int>(0, (s, c) => s + c);
        return bTotal.compareTo(aTotal);
      });

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            selectedTag.name,
            style: AppTypography.heading5.copyWith(
              color: AppColors.neutral13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Appears in ${matchingJournals.length} ${matchingJournals.length == 1 ? 'entry' : 'entries'}',
            style: AppTypography.caption.copyWith(color: AppColors.neutral10),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (categories.isEmpty)
            Text(
              'No moods were tagged alongside this.',
              style: AppTypography.body.copyWith(color: AppColors.neutral9),
            )
          else ...[
            Builder(
              builder: (context) {
                final grandTotal = categories.fold<int>(
                  0,
                  (sum, c) => sum + c.moods.values.fold<int>(0, (s, v) => s + v),
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(
                        height: 12,
                        child: Row(
                          children: [
                            for (final cat in categories)
                              Expanded(
                                flex: cat.moods.values.fold<int>(
                                  0,
                                  (s, v) => s + v,
                                ),
                                child: Tooltip(
                                  message:
                                      '${cat.name}: ${cat.moods.values.fold<int>(0, (s, v) => s + v)} (${((cat.moods.values.fold<int>(0, (s, v) => s + v) / grandTotal) * 100).round()}%)',
                                  child: Container(color: cat.color),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                );
              },
            ),
            for (final cat in categories) ...[
              Builder(
                builder: (context) {
                  final total = cat.moods.values.fold<int>(0, (s, c) => s + c);
                  final sortedMoods = cat.moods.entries.toList()
                    ..sort(
                      (a, b) =>
                          a.key.toLowerCase().compareTo(b.key.toLowerCase()),
                    );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: cat.color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            '${cat.name} ($total)',
                            style: AppTypography.subtitle.copyWith(
                              color: AppColors.neutral12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: sortedMoods.map((m) {
                          final isMoodSelected = selectedMoodNames.contains(
                            m.key.toLowerCase().trim(),
                          );
                          return TagPill(
                            text: '${m.key} (${m.value})',
                            color: cat.color,
                            isSelected: true,
                            isHighlighted: isMoodSelected,
                            onTap: () => onToggleMood(m.key.toLowerCase().trim()),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                  );
                },
              ),
            ],
          ],
        ],
      ),
    );
  }

  ({String name, Color color}) _resolveCategory(Tag tag) {
    final lower = tag.name.toLowerCase().trim();
    for (final cat in moodCategories) {
      if (cat.id == tag.parentMoodId ||
          cat.id == tag.id ||
          cat.name.toLowerCase().trim() == lower ||
          cat.childTags.any(
            (c) => c.id == tag.id || c.name.toLowerCase().trim() == lower,
          )) {
        return (
          name: cat.name,
          color: MoodUtils.parseColor(cat.color),
        );
      }
    }
    return (name: 'Other', color: AppColors.neutral7);
  }
}
