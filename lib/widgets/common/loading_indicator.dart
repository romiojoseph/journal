import 'package:material_ui/material_ui.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';

class LoadingIndicator extends StatelessWidget {
  final String? message;
  final bool fullPage;

  const LoadingIndicator({
    super.key,
    this.message,
    this.fullPage = false,
  });

  @override
  Widget build(BuildContext context) {
    final content = Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 32,
            height: 32,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary9),
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              message!,
              style: AppTypography.caption.copyWith(color: AppColors.neutral9),
            ),
          ],
        ],
      ),
    );

    if (fullPage) {
      return Scaffold(
        backgroundColor: AppColors.neutral1,
        body: content,
      );
    }

    return content;
  }
}
