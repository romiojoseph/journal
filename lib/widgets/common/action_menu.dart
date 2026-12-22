import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_typography.dart';

class ActionMenuItem {
  final String label;
  final dynamic icon;
  final Color? iconColor;
  final bool isDanger;
  final bool isDivider;
  final VoidCallback? onTap;

  const ActionMenuItem({
    required this.label,
    this.icon,
    this.iconColor,
    this.isDanger = false,
    this.onTap,
  }) : isDivider = false;

  const ActionMenuItem.divider()
      : label = '',
        icon = null,
        iconColor = null,
        isDanger = false,
        isDivider = true,
        onTap = null;
}

class ActionMenuButton extends StatefulWidget {
  final List<ActionMenuItem> items;
  final Widget child;
  final String? tooltip;

  const ActionMenuButton({
    super.key,
    required this.items,
    required this.child,
    this.tooltip,
  });

  @override
  State<ActionMenuButton> createState() => _ActionMenuButtonState();
}

class _ActionMenuButtonState extends State<ActionMenuButton> {
  OverlayEntry? _overlayEntry;
  bool _isOpen = false;

  void _hideMenu({bool notify = true}) {
    if (!_isOpen) return;
    _overlayEntry?.remove();
    _overlayEntry = null;
    _isOpen = false;
    if (notify && mounted) setState(() {});
  }

  void _showMenu() {
    if (_isOpen) return;

    final button = context.findRenderObject() as RenderBox?;
    if (button == null) return;

    final overlayState = Overlay.of(context);
    final overlayBox = overlayState.context.findRenderObject() as RenderBox?;
    if (overlayBox == null) return;

    final buttonTopLeft = button.localToGlobal(Offset.zero, ancestor: overlayBox);
    final buttonSize = button.size;
    final overlaySize = overlayBox.size;

    const menuWidth = 196.0;

    // Prefer aligning the right edge of the menu with the right edge of the button
    double left = buttonTopLeft.dx + buttonSize.width - menuWidth;
    if (left < 8.0) {
      left = buttonTopLeft.dx;
    }
    left = left.clamp(8.0, overlaySize.width - menuWidth - 8.0);

    const estimatedMenuHeight = 220.0;
    final bool showAbove = (buttonTopLeft.dy + buttonSize.height + estimatedMenuHeight > overlaySize.height - 16.0);
    final double? top = showAbove ? null : (buttonTopLeft.dy + buttonSize.height + 4.0);
    final double? bottom = showAbove ? (overlaySize.height - buttonTopLeft.dy + 4.0) : null;

    final transformAlignment = showAbove ? Alignment.bottomRight : Alignment.topRight;

    _overlayEntry = OverlayEntry(
      builder: (ctx) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _hideMenu,
              child: const SizedBox.expand(),
            ),
          ),
          Positioned(
            left: left,
            top: top,
            bottom: bottom,
            child: _ActionMenuPopup(
              items: widget.items,
              onClose: _hideMenu,
              transformAlignment: transformAlignment,
            ),
          ),
        ],
      ),
    );

    overlayState.insert(_overlayEntry!);
    setState(() => _isOpen = true);
  }

  @override
  void dispose() {
    _hideMenu(notify: false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final trigger = GestureDetector(
      onTap: () {
        if (_isOpen) {
          _hideMenu();
        } else {
          _showMenu();
        }
      },
      child: widget.child,
    );

    if (widget.tooltip != null) {
      return Tooltip(
        message: widget.tooltip!,
        child: trigger,
      );
    }
    return trigger;
  }
}

class _ActionMenuPopup extends StatefulWidget {
  final List<ActionMenuItem> items;
  final VoidCallback onClose;
  final Alignment transformAlignment;

  const _ActionMenuPopup({
    required this.items,
    required this.onClose,
    this.transformAlignment = Alignment.topRight,
  });

  @override
  State<_ActionMenuPopup> createState() => _ActionMenuPopupState();
}

class _ActionMenuPopupState extends State<_ActionMenuPopup> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
    );
    _scaleAnimation = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: ScaleTransition(
        scale: _scaleAnimation,
        alignment: widget.transformAlignment,
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: 196,
            decoration: BoxDecoration(
              color: AppColors.neutral2,
              borderRadius: AppRadius.radiusMenu,
              border: Border.all(color: AppColors.neutral5, width: 1.5),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.shadow,
                  blurRadius: 24,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            padding: const EdgeInsets.all(6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: widget.items.map((item) {
                if (item.isDivider) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                    child: Divider(color: AppColors.neutral4, height: 1),
                  );
                }
                return _ActionMenuItemRow(
                  item: item,
                  onClose: widget.onClose,
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionMenuItemRow extends StatefulWidget {
  final ActionMenuItem item;
  final VoidCallback onClose;

  const _ActionMenuItemRow({
    required this.item,
    required this.onClose,
  });

  @override
  State<_ActionMenuItemRow> createState() => _ActionMenuItemRowState();
}

class _ActionMenuItemRowState extends State<_ActionMenuItemRow> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final isDanger = item.isDanger;

    Color iconColor;
    Color textColor;
    Color bgColor;

    if (isDanger) {
      iconColor = AppColors.danger;
      textColor = AppColors.danger;
      bgColor = _isHovered ? AppColors.danger.withValues(alpha: 0.12) : Colors.transparent;
    } else {
      iconColor = item.iconColor ?? (_isHovered ? AppColors.neutral13 : AppColors.neutral11);
      textColor = _isHovered ? AppColors.neutral13 : AppColors.neutral12;
      bgColor = _isHovered ? AppColors.neutral4 : Colors.transparent;
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () {
          widget.onClose();
          item.onTap?.call();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: AppRadius.radiusMd,
          ),
          child: Row(
            children: [
              if (item.icon != null) ...[
                PhosphorIcon(
                  item.icon!,
                  size: 16,
                  color: iconColor,
                ),
                const SizedBox(width: AppSpacing.xs + AppSpacing.xxxs),
              ],
              Expanded(
                child: Text(
                  item.label,
                  style: AppTypography.label.copyWith(
                    color: textColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
