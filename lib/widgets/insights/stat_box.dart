import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../models/stats.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../utils/color_utils.dart';

/// Mood count cards derived from the live mood taxonomy. Colors and labels
/// come from [JournalStats.moodCounts] / [moodColors]; icons cycle through a
/// fixed shape set by position.
class StatBoxesGrid extends StatelessWidget {
  final JournalStats stats;

  const StatBoxesGrid({super.key, required this.stats});

  static const _iconCycle = [
    PhosphorIconsFill.starFour,
    PhosphorIconsFill.circle,
    PhosphorIconsFill.square,
    PhosphorIconsFill.triangle,
  ];

  Color _parseColor(String? hex) =>
      ColorUtils.parseHex(hex, fallback: AppColors.neutral7);

  @override
  Widget build(BuildContext context) {
    final moods = stats.moodCounts;
    return Row(
      children: [
        for (int i = 0; i < moods.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.md),
          Expanded(
            child: _StatCard(
              mood: moods.keys.elementAt(i),
              count: moods.values.elementAt(i),
              color: _parseColor(stats.moodColors[moods.keys.elementAt(i)]),
              icon: _iconCycle[i % _iconCycle.length],
            ),
          ),
        ],
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String mood;
  final int count;
  final Color color;
  final IconData icon;

  const _StatCard({
    required this.mood,
    required this.count,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppSpacing.paddingLg,
      decoration: BoxDecoration(
        color: AppColors.neutral2,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.neutral4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$count',
            style: AppTypography.heading2.copyWith(
              color: AppColors.neutral12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  mood,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.neutral10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
