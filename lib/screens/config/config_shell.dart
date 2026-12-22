import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';

class ConfigShell extends StatelessWidget {
  final Widget child;
  final String location;

  const ConfigShell({super.key, required this.child, required this.location});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.neutral1,
      body: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.xl,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Config',
              style: AppTypography.heading3.copyWith(
                color: AppColors.neutral12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Manage tags and import your journal data',
              style: AppTypography.body.copyWith(color: AppColors.neutral10),
            ),
            const SizedBox(height: AppSpacing.lg),

            // Top Horizontal Pill Tab Navigation (Next.js exact .tabNav)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.neutral4,
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(color: AppColors.neutral4, width: 1.5),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ConfigTab(
                      label: 'Tag Manager',
                      isActive: location.contains('/config/tags'),
                      onTap: () => context.go('/config/tags'),
                    ),
                    const SizedBox(width: AppSpacing.xxs),
                    _ConfigTab(
                      label: 'Import Data',
                      isActive: location.contains('/config/import'),
                      onTap: () => context.go('/config/import'),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: AppSpacing.xl),

            // Tab Content
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

class _ConfigTab extends StatefulWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _ConfigTab({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  State<_ConfigTab> createState() => _ConfigTabState();
}

class _ConfigTabState extends State<_ConfigTab> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(100),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: widget.isActive
                ? AppColors.neutral6
                : (_isHovered ? AppColors.neutral4 : Colors.transparent),
            borderRadius: BorderRadius.circular(100),
            border: Border.all(
              color: widget.isActive ? AppColors.neutral6 : Colors.transparent,
              width: 1,
            ),
          ),
          child: Text(
            widget.label,
            style: AppTypography.caption.copyWith(
              fontWeight: widget.isActive ? FontWeight.w600 : FontWeight.normal,
              color: widget.isActive
                  ? AppColors.neutral12
                  : (_isHovered ? AppColors.neutral11 : AppColors.neutral10),
            ),
          ),
        ),
      ),
    );
  }
}
