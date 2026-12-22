import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';

class TagAccordion extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool isRequired;
  final String? statusText;
  final bool showStatus;
  final bool isExpanded;
  final VoidCallback onToggle;
  final Widget child;

  const TagAccordion({
    super.key,
    required this.title,
    required this.icon,
    this.isRequired = false,
    this.statusText,
    this.showStatus = true,
    required this.isExpanded,
    required this.onToggle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.neutral4,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.neutral4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Icon(icon, size: 18, color: AppColors.neutral10),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    title,
                    style: AppTypography.label.copyWith(
                      color: AppColors.neutral12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  if (showStatus) ...[
                    Text(
                      statusText ?? (isRequired ? 'Required' : 'Optional'),
                      style: AppTypography.label.copyWith(
                        color:
                            (statusText != null && statusText!.isNotEmpty) ||
                                isRequired
                            ? AppColors.neutral11
                            : AppColors.neutral8,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                  Icon(
                    isExpanded
                        ? PhosphorIconsRegular.caretUp
                        : PhosphorIconsRegular.caretDown,
                    size: 14,
                    color: AppColors.neutral9,
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded) ...[
            const Divider(color: AppColors.neutral1, height: 5),
            Padding(padding: AppSpacing.paddingMd, child: child),
          ],
        ],
      ),
    );
  }
}
