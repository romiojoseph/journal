import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';

class TagPill extends StatefulWidget {
  final String text;
  final Color? color;
  final VoidCallback? onRemove;
  final VoidCallback? onTap;
  final bool isSelected;
  final bool isHighlighted;
  final double fontSize;

  const TagPill({
    super.key,
    required this.text,
    this.color,
    this.onRemove,
    this.onTap,
    this.isSelected = false,
    this.isHighlighted = false,
    this.fontSize = AppTypography.labelSize,
  });

  @override
  State<TagPill> createState() => _TagPillState();
}

class _TagPillState extends State<TagPill> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = widget.color ?? AppColors.neutral11;
    final showFull = widget.isHighlighted || (widget.isSelected && _isHovered);
    final bg = showFull
        ? effectiveColor
        : (widget.isSelected
              ? effectiveColor.withValues(alpha: 0.14)
              : (_isHovered ? AppColors.neutral4 : AppColors.neutral1));
    final textColor = showFull ? AppColors.neutral1 : AppColors.neutral12;
    final border = showFull
        ? effectiveColor
        : (widget.isSelected
              ? effectiveColor.withValues(alpha: 0.35)
              : (_isHovered ? AppColors.neutral6 : AppColors.neutral5));

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(100),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: ShapeDecoration(
            color: bg,
            shape: ContinuousRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: border, width: 1.5),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.text,
                style: AppTypography.label.copyWith(
                  color: textColor,
                  fontWeight: widget.isSelected
                      ? FontWeight.bold
                      : FontWeight.w500,
                ),
              ),
              if (widget.onRemove != null) ...[
                const SizedBox(width: AppSpacing.xs - AppSpacing.xxs),
                GestureDetector(
                  onTap: widget.onRemove,
                  child: PhosphorIcon(
                    PhosphorIconsBold.x,
                    size: 13,
                    color: textColor,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
