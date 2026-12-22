import 'package:material_ui/material_ui.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_typography.dart';
import 'app_button.dart';

class AppDialog {
  AppDialog._();

  static Future<void> showAlert({
    required BuildContext context,
    required String title,
    required String message,
    String okLabel = 'OK',
    VoidCallback? onOk,
  }) async {
    return showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AppColors.neutral3,
        shape: ContinuousRectangleBorder(
          borderRadius: AppRadius.radiusModal,
          side: const BorderSide(color: AppColors.neutral5),
        ),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: 460,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 20,
                ),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: AppColors.neutral3)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: AppTypography.heading5.copyWith(
                          color: AppColors.neutral12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  message,
                  style: AppTypography.body.copyWith(
                    color: AppColors.neutral11,
                    height: 1.6,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 16,
                ),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.neutral3)),
                ),
                alignment: Alignment.centerRight,
                child: AppButton(
                  label: okLabel,
                  size: AppButtonSize.medium,
                  variant: AppButtonVariant.primary,
                  onPressed: () {
                    Navigator.of(context).pop();
                    onOk?.call();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Future<bool> showConfirm({
    required BuildContext context,
    required String title,
    required String message,
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
    bool isDanger = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AppColors.neutral1,
        shape: ContinuousRectangleBorder(
          borderRadius: AppRadius.radiusModal,
          side: const BorderSide(color: AppColors.neutral6, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 20,
                ),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: AppColors.neutral3)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: AppTypography.heading5.copyWith(
                          color: isDanger
                              ? AppColors.moodStress
                              : AppColors.neutral12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  message,
                  style: AppTypography.body.copyWith(
                    color: AppColors.neutral11,
                    height: 1.6,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 16,
                ),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.neutral3)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    AppButton(
                      label: cancelLabel,
                      size: AppButtonSize.medium,
                      variant: AppButtonVariant.outline,
                      onPressed: () => Navigator.of(context).pop(false),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    AppButton(
                      label: confirmLabel,
                      size: AppButtonSize.medium,
                      variant: isDanger
                          ? AppButtonVariant.secondary
                          : AppButtonVariant.primary,
                      onPressed: () => Navigator.of(context).pop(true),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return result ?? false;
  }

  static Future<T?> showCustom<T>({
    required BuildContext context,
    required String title,
    required Widget content,
    List<Widget>? actions,
    double width = 500,
  }) async {
    return showDialog<T>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AppColors.neutral3,
        shape: ContinuousRectangleBorder(
          borderRadius: AppRadius.radiusModal,
          side: const BorderSide(color: AppColors.neutral6, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: width,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 20,
                ),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: AppColors.neutral3)),
                ),
                child: Text(
                  title,
                  style: AppTypography.heading5.copyWith(
                    color: AppColors.neutral12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Padding(padding: const EdgeInsets.all(24), child: content),
              if (actions != null && actions.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: AppColors.neutral3)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: actions
                        .map(
                          (a) => Padding(
                            padding: const EdgeInsets.only(left: 12),
                            child: a,
                          ),
                        )
                        .toList(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
