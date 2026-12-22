import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:window_manager/window_manager.dart';
import '../../theme/app_spacing.dart';
import '../../utils/platform_utils.dart';

/// macOS-styled window control buttons (Close, Minimize, Maximize/Restore).
class WindowActionButtons extends StatefulWidget {
  final double dotSize;

  const WindowActionButtons({super.key, this.dotSize = 12.0});

  @override
  State<WindowActionButtons> createState() => _WindowActionButtonsState();
}

class _WindowActionButtonsState extends State<WindowActionButtons> {
  bool _isGroupHovered = false;
  ListenerId? _listenerId;
  bool _isMaximized = false;

  @override
  void initState() {
    super.initState();
    if (AppPlatform.isDesktop) {
      _isMaximized = WindowManager.instance.getCurrent()?.isMaximized ?? false;
      _listenerId = WindowManager.instance.addListener(_onWindowEvent);
    }
  }

  @override
  void dispose() {
    if (_listenerId != null) {
      WindowManager.instance.removeListener(_listenerId!);
    }
    super.dispose();
  }

  void _onWindowEvent(WindowEvent event) {
    if (event is WindowMaximizedEvent || event is WindowRestoredEvent) {
      final isMaximized =
          WindowManager.instance.getCurrent()?.isMaximized ?? false;
      if (mounted && isMaximized != _isMaximized) {
        setState(() => _isMaximized = isMaximized);
      }
    }
  }

  void _handleClose() {
    final window = WindowManager.instance.getCurrent();
    window?.close();
  }

  void _handleMinimize() {
    final window = WindowManager.instance.getCurrent();
    if (window == null) return;
    if (window.isMinimized) {
      window.restore();
    } else {
      window.minimize();
    }
  }

  void _handleMaximize() {
    final window = WindowManager.instance.getCurrent();
    if (window == null) return;
    if (window.isMaximized) {
      window.unmaximize();
    } else {
      window.maximize();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!AppPlatform.isDesktop) {
      return const SizedBox.shrink();
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _isGroupHovered = true),
      onExit: (_) => setState(() => _isGroupHovered = false),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Close (Red)
          _MacWindowDot(
            size: widget.dotSize,
            color: const Color(0xFFFF5F56),
            borderColor: const Color(0xFFE0443E),
            isGroupHovered: _isGroupHovered,
            icon: PhosphorIconsBold.x,
            iconColor: const Color(0xFF4A0002),
            tooltip: 'Close',
            onTap: _handleClose,
          ),
          const SizedBox(width: AppSpacing.xs + AppSpacing.xxxs),

          // Minimize (Yellow)
          _MacWindowDot(
            size: widget.dotSize,
            color: const Color(0xFFFFBD2E),
            borderColor: const Color(0xFFDEA123),
            isGroupHovered: _isGroupHovered,
            icon: PhosphorIconsBold.minus,
            iconColor: const Color(0xFF563500),
            tooltip: 'Minimize',
            onTap: _handleMinimize,
          ),
          const SizedBox(width: AppSpacing.xs + AppSpacing.xxxs),

          // Maximize / Restore (Green)
          MaximizeButtonArea(
            child: _MacWindowDot(
              size: widget.dotSize,
              color: const Color(0xFF27C93F),
              borderColor: const Color(0xFF1AAB29),
              isGroupHovered: _isGroupHovered,
              icon: PhosphorIconsBold.plus,
              iconColor: const Color(0xFF003D00),
              tooltip: _isMaximized ? 'Restore' : 'Maximize',
              onTap: _handleMaximize,
            ),
          ),
        ],
      ),
    );
  }
}

class _MacWindowDot extends StatefulWidget {
  final double size;
  final Color color;
  final Color borderColor;
  final bool isGroupHovered;
  final IconData icon;
  final Color iconColor;
  final String tooltip;
  final VoidCallback onTap;

  const _MacWindowDot({
    required this.size,
    required this.color,
    required this.borderColor,
    required this.isGroupHovered,
    required this.icon,
    required this.iconColor,
    required this.tooltip,
    required this.onTap,
  });

  @override
  State<_MacWindowDot> createState() => _MacWindowDotState();
}

class _MacWindowDotState extends State<_MacWindowDot> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final iconSize = (widget.size * 0.58).roundToDouble();

    return Tooltip(
      message: widget.tooltip,
      waitDuration: const Duration(milliseconds: 600),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              color: _isHovered
                  ? widget.color.withValues(alpha: 0.85)
                  : widget.color,
              shape: BoxShape.circle,
              border: Border.all(color: widget.borderColor, width: 0.5),
            ),
            alignment: Alignment.center,
            child: widget.isGroupHovered
                ? PhosphorIcon(
                    widget.icon,
                    size: iconSize,
                    color: widget.iconColor,
                  )
                : null,
          ),
        ),
      ),
    );
  }
}
