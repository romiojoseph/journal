import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../config/app_config.dart';
import '../../providers/vault_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../common/app_button.dart';
import '../common/app_toast.dart';

class VaultTimerWidget extends ConsumerStatefulWidget {
  const VaultTimerWidget({super.key});

  @override
  ConsumerState<VaultTimerWidget> createState() => _VaultTimerWidgetState();
}

class _VaultTimerWidgetState extends ConsumerState<VaultTimerWidget> {
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;

  @override
  void dispose() {
    _removeOverlay();
    super.dispose();
  }

  void _togglePopover() {
    if (_overlayEntry == null) {
      _showOverlay();
    } else {
      _removeOverlay();
    }
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void _showOverlay() {
    final overlay = Overlay.of(context);
    _overlayEntry = OverlayEntry(
      builder: (ctx) => Stack(
        children: [
          // Dismiss background
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _removeOverlay,
            ),
          ),
          // Popover anchored to sidebar button
          Positioned(
            width: 230,
            child: CompositedTransformFollower(
              link: _layerLink,
              showWhenUnlinked: false,
              offset: const Offset(0, -170),
              child: Material(
                elevation: 12,
                color: AppColors.neutral2,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: AppSpacing.paddingMd,
                  decoration: ShapeDecoration(
                    color: AppColors.neutral5,
                    shape: const ContinuousRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(24)),
                      side: BorderSide(color: AppColors.neutral6, width: 2),
                    ),
                    shadows: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.4),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Lock Button
                      AppButton(
                        label: 'Lock Vault Now',
                        icon: PhosphorIconsFill.lockKey,
                        size: AppButtonSize.medium,
                        variant: AppButtonVariant.neutral,
                        onPressed: () {
                          _removeOverlay();
                          ref.read(vaultProvider.notifier).lock();
                          AppToast.show(
                            context,
                            message: 'Vault locked',
                            type: ToastType.info,
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'EXTEND SESSION',
                        style: AppTypography.tagline.copyWith(
                          color: AppColors.neutral10,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      // Extension options grid
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: AppConfig.sessionExtendOptionsMinutes.map((
                          mins,
                        ) {
                          return InkWell(
                            onTap: () {
                              ref
                                  .read(vaultProvider.notifier)
                                  .extendSession(mins);
                              _removeOverlay();
                              AppToast.show(
                                context,
                                message: 'Session extended by +$mins min',
                                type: ToastType.success,
                              );
                            },
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: ShapeDecoration(
                                color: AppColors.neutral1,
                                shape: ContinuousRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: const BorderSide(
                                    color: AppColors.neutral6,
                                  ),
                                ),
                              ),
                              child: Text(
                                '+$mins Min',
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.neutral11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    overlay.insert(_overlayEntry!);
  }

  @override
  Widget build(BuildContext context) {
    final vaultState = ref.watch(vaultProvider);

    if (!vaultState.isPinEnabled || !vaultState.isUnlocked) {
      return const SizedBox.shrink();
    }

    final remaining = vaultState.remainingTime;
    final minutes = remaining.inMinutes;
    final seconds = (remaining.inSeconds % 60).toString().padLeft(2, '0');
    final isAlert = vaultState.isAlert;

    return CompositedTransformTarget(
      link: _layerLink,

      child: InkWell(
        onTap: _togglePopover,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          decoration: ShapeDecoration(
            color: isAlert
                ? AppColors.danger.withValues(alpha: 0.15)
                : AppColors.neutral5,
            shape: ContinuousRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: BorderSide(
                color: isAlert
                    ? AppColors.danger.withValues(alpha: 0.5)
                    : AppColors.neutral4,
              ),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              isAlert
                  ? const PhosphorIcon(
                      PhosphorIconsFill.warningCircle,
                      size: 16,
                      color: AppColors.danger,
                    )
                  : const PhosphorIcon(
                      PhosphorIconsDuotone.timer,
                      size: 16,
                      color: AppColors.neutral10,
                    ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                '$minutes:$seconds',
                style: AppTypography.label.copyWith(
                  color: isAlert ? AppColors.danger : AppColors.neutral11,
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
