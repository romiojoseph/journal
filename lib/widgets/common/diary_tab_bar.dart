import 'package:material_ui/material_ui.dart';
import '../../providers/journal_provider.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';

class DiaryTabBar extends StatelessWidget {
  final DiaryTab currentTab;
  final int allCount;
  final int diaryCount;
  final int checkInCount;
  final ValueChanged<DiaryTab> onTabSelected;

  const DiaryTabBar({
    super.key,
    required this.currentTab,
    required this.allCount,
    required this.diaryCount,
    required this.checkInCount,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.neutral4,
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: AppColors.neutral4, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _DiaryTabItem(
            label: 'Diary',
            count: diaryCount,
            isSelected: currentTab == DiaryTab.diary,
            onTap: () => onTabSelected(DiaryTab.diary),
          ),
          const SizedBox(width: AppSpacing.xxxs),
          _DiaryTabItem(
            label: 'Check-ins',
            count: checkInCount,
            isSelected: currentTab == DiaryTab.checkIns,
            onTap: () => onTabSelected(DiaryTab.checkIns),
          ),
          const SizedBox(width: AppSpacing.xxxs),
          _DiaryTabItem(
            label: 'All',
            count: allCount,
            isSelected: currentTab == DiaryTab.all,
            onTap: () => onTabSelected(DiaryTab.all),
          ),
        ],
      ),
    );
  }
}

class _DiaryTabItem extends StatefulWidget {
  final String label;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  const _DiaryTabItem({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_DiaryTabItem> createState() => _DiaryTabItemState();
}

class _DiaryTabItemState extends State<_DiaryTabItem> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final isSelected = widget.isSelected;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.neutral6
                : (_isHovered
                      ? AppColors.neutral6.withValues(alpha: 0.5)
                      : Colors.transparent),
            borderRadius: BorderRadius.circular(100),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.label,
                style: AppTypography.label.copyWith(
                  color: isSelected
                      ? AppColors.neutral13
                      : (_isHovered ? AppColors.neutral11 : AppColors.neutral9),
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
              const SizedBox(width: AppSpacing.xs - AppSpacing.xxs),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.neutral3
                      : AppColors.neutral2.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.neutral6
                        : AppColors.neutral4.withValues(alpha: 0.5),
                    width: 1,
                  ),
                ),
                child: Text(
                  '${widget.count}',
                  style: AppTypography.tagline.copyWith(
                    color: isSelected
                        ? AppColors.neutral12
                        : AppColors.neutral8,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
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
