import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:window_manager/window_manager.dart';
import '../../config/app_config.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../utils/platform_utils.dart';
import 'vault_timer.dart';
import 'window_action_buttons.dart';

class SideNav extends ConsumerWidget {
  final String currentPath;

  const SideNav({super.key, required this.currentPath});

  bool _isActive(String path) {
    if (path == '/diary') {
      return currentPath == '/' ||
          currentPath == '/diary' ||
          currentPath.startsWith('/journal');
    }
    return currentPath.startsWith(path);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDesktop = AppPlatform.isDesktop;

    return Container(
      width: 200,
      decoration: const BoxDecoration(
        color: AppColors.neutral1,
        border: Border(
          right: BorderSide(color: AppColors.neutral4, width: 2.4),
        ),
      ),
      padding: EdgeInsets.fromLTRB(16, isDesktop ? 16 : 24, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // macOS-style Window Action Buttons (Close, Minimize, Maximize)
          if (isDesktop) ...[
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 20),
              child: Row(
                children: [
                  const WindowActionButtons(),
                  Expanded(
                    child: DragToMoveArea(child: const SizedBox(height: AppSpacing.lg)),
                  ),
                ],
              ),
            ),
          ],

          // Header / Logo
          DragToMoveArea(
            child: Padding(
              padding: const EdgeInsets.only(left: 4, top: 16, bottom: 20),
              child: SvgPicture.asset(
                'assets/images/sidebar-logo.svg',
                height: 42,
                alignment: Alignment.centerLeft,
              ),
            ),
          ),

          // Nav Items
          _NavItem(
            label: 'Calendar',
            iconRegular: PhosphorIconsDuotone.calendarDots,
            iconActive: PhosphorIconsFill.calendarDots,
            isActive: _isActive('/calendar'),
            onTap: () => context.go('/calendar'),
          ),
          const SizedBox(height: AppSpacing.xs - AppSpacing.xxs),
          _NavItem(
            label: 'Diary',
            iconRegular: PhosphorIconsDuotone.notebook,
            iconActive: PhosphorIconsFill.notebook,
            isActive: _isActive('/diary'),
            onTap: () => context.go('/diary'),
          ),
          const SizedBox(height: AppSpacing.xs - AppSpacing.xxs),
          _NavItem(
            label: 'Letters',
            iconRegular: PhosphorIconsDuotone.mailbox,
            iconActive: PhosphorIconsFill.mailbox,
            isActive: _isActive('/letters'),
            onTap: () => context.go('/letters'),
          ),
          const SizedBox(height: AppSpacing.xs - AppSpacing.xxs),
          _NavItem(
            label: 'Config',
            iconRegular: PhosphorIconsDuotone.gearSix,
            iconActive: PhosphorIconsFill.gearSix,
            isActive: _isActive('/config'),
            onTap: () => context.go('/config/tags'),
          ),
          const SizedBox(height: AppSpacing.xs - AppSpacing.xxs),
          _NavItem(
            label: 'Security',
            iconRegular: PhosphorIconsDuotone.lockKey,
            iconActive: PhosphorIconsFill.lockKey,
            isActive: _isActive('/security'),
            onTap: () => context.go('/security'),
          ),
          const SizedBox(height: AppSpacing.xs - AppSpacing.xxs),
          _NavItem(
            label: 'About',
            iconRegular: PhosphorIconsDuotone.info,
            iconActive: PhosphorIconsFill.info,
            isActive: _isActive('/about'),
            onTap: () => context.go('/about'),
          ),

          const Spacer(),

          // Vault Session Timer
          const VaultTimerWidget(),
        ],
      ),
    );
  }
}

class _NavItem extends StatefulWidget {
  final String label;
  final Object iconRegular;
  final Object iconActive;
  final bool isActive;
  final VoidCallback onTap;

  const _NavItem({
    required this.label,
    required this.iconRegular,
    required this.iconActive,
    required this.isActive,
    required this.onTap,
  });

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final color = widget.isActive
        ? AppColors.neutral13
        : (_isHovered ? AppColors.neutral12 : AppColors.neutral11);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(8),
        child: AnimatedContainer(
          duration: AppConfig.animationFast,
          transform: Matrix4.translationValues(_isHovered ? 2.0 : 0.0, 0, 0),
          padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 8),
          child: Row(
            children: [
              PhosphorIcon(
                widget.isActive ? widget.iconActive : widget.iconRegular,
                size: 20,
                color: color,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                widget.label,
                style: AppTypography.body.copyWith(
                  color: color,
                  fontWeight: widget.isActive
                      ? FontWeight.w600
                      : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
