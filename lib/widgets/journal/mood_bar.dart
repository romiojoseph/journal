import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/tag.dart';
import '../../providers/tag_provider.dart';
import '../../theme/app_colors.dart';
import '../../utils/mood_utils.dart';

class MoodBar extends ConsumerWidget {
  final List<Tag> moods;
  final List<MoodCategory>? moodCategories;

  const MoodBar({super.key, required this.moods, this.moodCategories});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (moods.isEmpty) return const SizedBox.shrink();

    final List<MoodCategory> categories =
        moodCategories ??
        ref.watch(tagProvider.select((s) => s.collection.moods));

    // Group by color to calculate proportional segment widths exactly matching Next.js
    final Map<Color, int> colorCounts = {};
    for (final m in moods) {
      final color = MoodUtils.getMoodColor(m, categories);
      colorCounts[color] = (colorCounts[color] ?? 0) + 1;
    }

    return Container(
      width: double.infinity,
      height: 5,
      decoration: BoxDecoration(
        color: AppColors.neutral5,
        borderRadius: BorderRadius.circular(100),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: colorCounts.entries.map((entry) {
          return Expanded(
            flex: entry.value,
            child: Container(color: entry.key),
          );
        }).toList(),
      ),
    );
  }
}
