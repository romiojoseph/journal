import 'package:material_ui/material_ui.dart';
import '../../models/tag.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../journal/tag_pill.dart';

class TagGroupSection extends StatelessWidget {
  final String title;
  final List<({Tag tag, int count})> items;
  final Color color;
  final String? selectedTagId;
  final ValueChanged<Tag> onSelect;

  const TagGroupSection({
    super.key,
    required this.title,
    required this.items,
    required this.color,
    required this.selectedTagId,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final totalUses = items.fold<int>(0, (sum, item) => sum + item.count);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$title (${items.length} · $totalUses uses)',
          style: AppTypography.body.copyWith(
            color: AppColors.neutral12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        if (items.isEmpty)
          Text(
            'No used $title yet.',
            style: AppTypography.caption.copyWith(color: AppColors.neutral8),
          )
        else
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: items.map((item) {
              final isSelected = item.tag.id == selectedTagId;
              return TagPill(
                text: '${item.tag.name} (${item.count})',
                color: color,
                isSelected: true,
                isHighlighted: isSelected,
                onTap: () => onSelect(item.tag),
              );
            }).toList(),
          ),
      ],
    );
  }
}
