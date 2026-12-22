import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../models/follow_up.dart';
import '../../providers/font_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../common/app_button.dart';
import '../../utils/app_date_format.dart';

class QuotedFollowUpPreview extends ConsumerWidget {
  final FollowUp? followUp;
  final VoidCallback? onDetach;

  const QuotedFollowUpPreview({super.key, this.followUp, this.onDetach});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (followUp == null) return const SizedBox.shrink();

    final dateStr = AppDateFormat.compactDateTime(followUp!.createdAt);
    final writingFont = ref.watch(fontProvider);

    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 16),
      padding: AppSpacing.paddingMd,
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
                PhosphorIconsDuotone.chatsTeardrop,
                size: 24,
                color: AppColors.primary9,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                'Continuing note from $dateStr',
                style: AppTypography.body.copyWith(
                  color: AppColors.primary9,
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
          const SizedBox(height: AppSpacing.xs),
          Text(
            followUp!.content,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: writingFont.getTextStyle(
              textStyle: AppTypography.caption.copyWith(
                color: AppColors.neutral11,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
