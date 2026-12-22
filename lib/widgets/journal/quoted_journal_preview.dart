import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../models/journal.dart';
import '../../providers/font_provider.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_typography.dart';
import '../common/app_button.dart';
import '../../utils/app_date_format.dart';

class QuotedJournalPreview extends ConsumerWidget {
  final Journal? journal;
  final VoidCallback? onDetach;

  const QuotedJournalPreview({super.key, this.journal, this.onDetach});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (journal == null) return const SizedBox.shrink();

    final dateStr = AppDateFormat.compactDateTime(journal!.createdAt);
    final writingFont = ref.watch(fontProvider);

    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 16),
      padding: const EdgeInsets.all(24),
      decoration: ShapeDecoration(
        color: AppColors.neutral4,
        shape: ContinuousRectangleBorder(
          borderRadius: AppRadius.radiusCard,
          side: const BorderSide(color: AppColors.neutral5, width: 2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const PhosphorIcon(
                PhosphorIconsDuotone.repeat,
                size: 24,
                color: AppColors.secondary6,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                'Reflecting on $dateStr',
                style: AppTypography.body.copyWith(
                  color: AppColors.secondary6,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              if (onDetach != null)
                AppButton(
                  icon: PhosphorIconsDuotone.x,
                  isIconOnly: true,
                  isCircle: true,
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.ghost,
                  tooltip: 'Detach quote',
                  onPressed: onDetach,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            journal!.content,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: writingFont.getTextStyle(
              textStyle: AppTypography.body.copyWith(
                color: AppColors.neutral11,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
