import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../config/app_config.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';

enum ToastType { info, success, error }

class AppToast {
  AppToast._();

  static OverlayEntry? _activeEntry;
  static Timer? _dismissTimer;

  static void show(
    BuildContext context, {
    required String message,
    String? title,
    ToastType type = ToastType.info,
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    _dismissTimer?.cancel();
    _activeEntry?.remove();
    _activeEntry = null;

    final Color accentColor = switch (type) {
      ToastType.success => AppColors.success,
      ToastType.error => AppColors.moodStress,
      ToastType.info => AppColors.primary9,
    };

    final dynamic icon = switch (type) {
      ToastType.success => PhosphorIconsFill.checkCircle,
      ToastType.error => PhosphorIconsFill.warningCircle,
      ToastType.info => PhosphorIconsFill.info,
    };

    final String heading = title ??
        switch (type) {
          ToastType.success => 'Success',
          ToastType.error => 'Error',
          ToastType.info => 'Notice',
        };

    final entry = OverlayEntry(
      builder: (ctx) => Positioned(
        top: 48,
        right: 32,
        width: 340,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: ShapeDecoration(
              color: AppColors.neutral2,
              shape: ContinuousRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: AppColors.neutral4, width: 2),
              ),
              shadows: const [
                BoxShadow(
                  color: AppColors.shadow,
                  blurRadius: 16,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: PhosphorIcon(icon, size: 20, color: accentColor),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        heading,
                        style: AppTypography.label.copyWith(
                          color: AppColors.neutral13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxxs),
                      Text(
                        message,
                        style: AppTypography.label.copyWith(
                          color: AppColors.neutral11,
                          fontWeight: FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    _activeEntry = entry;
    overlay.insert(entry);
    _dismissTimer = Timer(AppConfig.toastDuration, () {
      _activeEntry?.remove();
      _activeEntry = null;
    });
  }
}
