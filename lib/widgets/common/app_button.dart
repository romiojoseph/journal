import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';

enum AppButtonSize { small, medium, large }

enum AppButtonVariant { primary, secondary, neutral, ghost, outline, danger }

class AppButton extends StatefulWidget {
  final String? label;
  final Object? icon;
  final bool trailingIcon;
  final AppButtonSize size;
  final AppButtonVariant variant;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isIconOnly;
  final bool isCircle;
  final String? tooltip;

  const AppButton({
    super.key,
    this.label,
    this.icon,
    this.trailingIcon = false,
    this.size = AppButtonSize.medium,
    this.variant = AppButtonVariant.primary,
    this.onPressed,
    this.isLoading = false,
    this.isIconOnly = false,
    this.isCircle = false,
    this.tooltip,
  }) : assert(
         label != null || icon != null,
         'AppButton requires at least a label or an icon.',
       ),
       assert(
         !isIconOnly || icon != null,
         'AppButton requires an icon when isIconOnly is true.',
       );

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _isHovered = false;

  bool get _isEnabled => widget.onPressed != null && !widget.isLoading;

  @override
  Widget build(BuildContext context) {
    final metrics = _metricsFor(widget.size);
    final colors = _colorsFor(widget.variant, _isHovered && _isEnabled);

    final ShapeBorder shape = widget.isIconOnly && widget.isCircle
        ? CircleBorder(side: colors.borderSide)
        : ContinuousRectangleBorder(
            borderRadius: BorderRadius.circular(metrics.radius),
            side: colors.borderSide,
          );

    Widget content;
    if (widget.isLoading) {
      content = SizedBox(
        width: metrics.iconSize,
        height: metrics.iconSize,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: AlwaysStoppedAnimation<Color>(colors.foreground),
        ),
      );
    } else if (widget.isIconOnly) {
      content = _buildIcon(widget.icon!, metrics.iconSize, colors.foreground);
    } else {
      final icon = widget.icon;
      final hasIcon = icon != null;
      final hasLabel = widget.label != null && widget.label!.isNotEmpty;
      final iconWidget = hasIcon
          ? _buildIcon(icon, metrics.iconSize, colors.foreground)
          : null;
      final labelWidget = hasLabel
          ? Text(
              widget.label!,
              style: metrics.textStyle.copyWith(
                color: colors.foreground,
                fontWeight: FontWeight.w600,
              ),
            )
          : null;

      if (iconWidget != null && labelWidget != null) {
        content = Row(
          mainAxisSize: MainAxisSize.min,
          children: widget.trailingIcon
              ? [labelWidget, const SizedBox(width: AppSpacing.xs), iconWidget]
              : [iconWidget, const SizedBox(width: AppSpacing.xs), labelWidget],
        );
      } else {
        content = iconWidget ?? labelWidget!;
      }
    }

    Widget button = MouseRegion(
      cursor: _isEnabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: _isEnabled ? widget.onPressed : null,
        child: Opacity(
          opacity: _isEnabled ? 1.0 : 0.45,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            width: widget.isIconOnly ? metrics.iconOnlySize : null,
            height: widget.isIconOnly ? metrics.iconOnlySize : null,
            padding: widget.isIconOnly ? EdgeInsets.zero : metrics.padding,
            alignment: widget.isIconOnly ? Alignment.center : null,
            decoration: ShapeDecoration(color: colors.background, shape: shape),
            child: Center(widthFactor: 1, heightFactor: 1, child: content),
          ),
        ),
      ),
    );

    if (widget.tooltip != null) {
      button = Tooltip(message: widget.tooltip!, child: button);
    }

    return button;
  }

  Widget _buildIcon(Object icon, double size, Color color) {
    if (icon is IconData) {
      return Icon(icon, size: size, color: color);
    }
    return PhosphorIcon(icon, size: size, color: color);
  }

  _ButtonMetrics _metricsFor(AppButtonSize size) {
    switch (size) {
      case AppButtonSize.small:
        return const _ButtonMetrics(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          radius: 16,
          textStyle: AppTypography.label,
          iconSize: 15,
          iconOnlySize: 32,
        );
      case AppButtonSize.medium:
        return const _ButtonMetrics(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          radius: 20,
          textStyle: AppTypography.caption,
          iconSize: 18,
          iconOnlySize: 40,
        );
      case AppButtonSize.large:
        return const _ButtonMetrics(
          padding: EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          radius: 24,
          textStyle: AppTypography.body,
          iconSize: 20,
          iconOnlySize: 48,
        );
    }
  }

  _ButtonColors _colorsFor(AppButtonVariant variant, bool hovered) {
    switch (variant) {
      case AppButtonVariant.primary:
        return _ButtonColors(
          background: hovered ? AppColors.primary10 : AppColors.primary9,
          foreground: AppColors.neutral1,
          borderSide: BorderSide.none,
        );
      case AppButtonVariant.secondary:
        return _ButtonColors(
          background: hovered ? AppColors.secondary8 : AppColors.secondary7,
          foreground: AppColors.neutral1,
          borderSide: BorderSide.none,
        );
      case AppButtonVariant.neutral:
        return _ButtonColors(
          background: hovered ? AppColors.neutral13 : AppColors.neutral12,
          foreground: AppColors.neutral1,
          borderSide: BorderSide.none,
        );
      case AppButtonVariant.ghost:
        return _ButtonColors(
          background: hovered ? AppColors.neutral3 : Colors.transparent,
          foreground: hovered ? AppColors.neutral13 : AppColors.neutral11,
          borderSide: BorderSide.none,
        );
      case AppButtonVariant.outline:
        return _ButtonColors(
          background: hovered ? AppColors.neutral2 : Colors.transparent,
          foreground: AppColors.neutral12,
          borderSide: BorderSide(
            color: hovered ? AppColors.neutral7 : AppColors.neutral5,
            width: 1.5,
          ),
        );
      case AppButtonVariant.danger:
        return _ButtonColors(
          background: hovered
              ? AppColors.danger.withValues(alpha: 0.85)
              : AppColors.danger,
          foreground: AppColors.neutral1,
          borderSide: BorderSide.none,
        );
    }
  }
}

class _ButtonMetrics {
  final EdgeInsets padding;
  final double radius;
  final TextStyle textStyle;
  final double iconSize;
  final double iconOnlySize;

  const _ButtonMetrics({
    required this.padding,
    required this.radius,
    required this.textStyle,
    required this.iconSize,
    required this.iconOnlySize,
  });
}

class _ButtonColors {
  final Color background;
  final Color foreground;
  final BorderSide borderSide;

  const _ButtonColors({
    required this.background,
    required this.foreground,
    required this.borderSide,
  });
}
