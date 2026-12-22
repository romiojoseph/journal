import 'package:material_ui/material_ui.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';

enum AppTextFieldSize { small, medium, large }

class AppTextField extends StatefulWidget {
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hintText;
  final AppTextFieldSize size;
  final bool obscureText;
  final TextAlign textAlign;
  final TextStyle? style;
  final TextStyle? hintStyle;
  final bool autofocus;
  final bool enabled;
  final int? maxLines;
  final int? minLines;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  const AppTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.hintText,
    this.size = AppTextFieldSize.medium,
    this.obscureText = false,
    this.textAlign = TextAlign.start,
    this.style,
    this.hintStyle,
    this.autofocus = false,
    this.enabled = true,
    this.maxLines = 1,
    this.minLines,
    this.prefixIcon,
    this.suffixIcon,
    this.onChanged,
    this.onSubmitted,
  });

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  FocusNode? _internalFocusNode;
  bool _isHovered = false;
  bool _isFocused = false;

  FocusNode get _effectiveFocusNode =>
      widget.focusNode ?? (_internalFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _effectiveFocusNode.addListener(_onFocusChange);
    _isFocused = _effectiveFocusNode.hasFocus;
  }

  @override
  void didUpdateWidget(covariant AppTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _internalFocusNode)?.removeListener(
        _onFocusChange,
      );
      _effectiveFocusNode.addListener(_onFocusChange);
      _isFocused = _effectiveFocusNode.hasFocus;
    }
  }

  @override
  void dispose() {
    _effectiveFocusNode.removeListener(_onFocusChange);
    _internalFocusNode?.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (mounted) {
      setState(() => _isFocused = _effectiveFocusNode.hasFocus);
    }
  }

  @override
  Widget build(BuildContext context) {
    final metrics = _metricsFor(widget.size);
    final borderColor = !widget.enabled
        ? AppColors.neutral4
        : (_isFocused
              ? AppColors.neutral7
              : (_isHovered ? AppColors.neutral6 : AppColors.neutral5));

    final border = SquircleInputBorder(
      borderRadius: BorderRadius.circular(metrics.radius),
      borderSide: BorderSide(color: borderColor, width: 2),
    );

    return MouseRegion(
      cursor: widget.enabled
          ? SystemMouseCursors.text
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 140),
        opacity: widget.enabled ? 1.0 : 0.55,
        child: TextField(
          controller: widget.controller,
          focusNode: _effectiveFocusNode,
          obscureText: widget.obscureText,
          textAlign: widget.textAlign,
          autofocus: widget.autofocus,
          enabled: widget.enabled,
          maxLines: widget.maxLines,
          minLines: widget.minLines,
          onChanged: widget.onChanged,
          onSubmitted: widget.onSubmitted,
          style:
              widget.style ??
              metrics.textStyle.copyWith(
                color: AppColors.neutral12,
                fontWeight: FontWeight.normal,
              ),
          decoration: InputDecoration(
            hintText: widget.hintText,
            hintStyle:
                widget.hintStyle ??
                metrics.textStyle.copyWith(
                  color: AppColors.neutral8,
                  fontWeight: FontWeight.normal,
                ),
            prefixIcon: widget.prefixIcon,
            suffixIcon: widget.suffixIcon,
            filled: true,
            fillColor: widget.enabled ? AppColors.neutral2 : AppColors.neutral3,
            contentPadding: metrics.padding,
            border: border,
            enabledBorder: border,
            focusedBorder: border,
            disabledBorder: border,
          ),
        ),
      ),
    );
  }

  _TextFieldMetrics _metricsFor(AppTextFieldSize size) {
    switch (size) {
      case AppTextFieldSize.small:
        return const _TextFieldMetrics(
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          radius: 16,
          textStyle: AppTypography.label,
        );
      case AppTextFieldSize.medium:
        return const _TextFieldMetrics(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          radius: 16,
          textStyle: AppTypography.caption,
        );
      case AppTextFieldSize.large:
        return const _TextFieldMetrics(
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          radius: 24,
          textStyle: AppTypography.body,
        );
    }
  }
}

class _TextFieldMetrics {
  final EdgeInsets padding;
  final double radius;
  final TextStyle textStyle;

  const _TextFieldMetrics({
    required this.padding,
    required this.radius,
    required this.textStyle,
  });
}

/// A continuous-corner ("squircle") [InputBorder] for [TextField].
class SquircleInputBorder extends InputBorder {
  final BorderRadius borderRadius;

  const SquircleInputBorder({
    required this.borderRadius,
    super.borderSide = const BorderSide(),
  });

  @override
  bool get isOutline => true;

  @override
  InputBorder copyWith({BorderSide? borderSide, BorderRadius? borderRadius}) {
    return SquircleInputBorder(
      borderRadius: borderRadius ?? this.borderRadius,
      borderSide: borderSide ?? this.borderSide,
    );
  }

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(borderSide.width);

  @override
  ShapeBorder scale(double t) {
    return SquircleInputBorder(
      borderRadius: borderRadius * t,
      borderSide: borderSide.scale(t),
    );
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return _shapePath(rect.deflate(borderSide.width));
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    return _shapePath(rect);
  }

  Path _shapePath(Rect rect) {
    return ContinuousRectangleBorder(
      borderRadius: borderRadius,
    ).getOuterPath(rect);
  }

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0.0,
    double gapPercentage = 0.0,
    TextDirection? textDirection,
  }) {
    final paint = Paint()
      ..color = borderSide.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderSide.width;
    canvas.drawPath(getOuterPath(rect), paint);
  }

  @override
  bool operator ==(Object other) =>
      other is SquircleInputBorder &&
      other.borderSide == borderSide &&
      other.borderRadius == borderRadius;

  @override
  int get hashCode => Object.hash(borderSide, borderRadius);
}
