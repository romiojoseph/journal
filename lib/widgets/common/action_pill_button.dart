import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';

class ActionPillButton extends StatefulWidget {
  final VoidCallback onTap;
  final dynamic icon;
  final String label;

  const ActionPillButton({
    super.key,
    required this.onTap,
    required this.icon,
    required this.label,
  });

  @override
  State<ActionPillButton> createState() => _ActionPillButtonState();
}

class _ActionPillButtonState extends State<ActionPillButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: _isHovered
                  ? const [
                      AppColors.neutral4,
                      AppColors.neutral5,
                      AppColors.neutral3,
                    ]
                  : const [
                      AppColors.neutral5,
                      AppColors.neutral3,
                      AppColors.neutral1,
                    ],
            ),
            borderRadius: AppRadius.radiusFull,
            border: Border.all(
              color: _isHovered ? AppColors.neutral6 : AppColors.neutral5,
              width: 2,
            ),
            boxShadow: const [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 12,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PhosphorIcon(widget.icon, size: 20, color: AppColors.neutral12),
              const SizedBox(width: AppSpacing.xs),
              Text(
                widget.label,
                style: AppTypography.body.copyWith(
                  color: AppColors.neutral12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
