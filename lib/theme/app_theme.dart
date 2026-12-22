import 'package:material_ui/material_ui.dart';
import 'app_colors.dart';
import 'app_radius.dart';
import 'app_typography.dart';

export 'app_radius.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get darkTheme => buildDarkTheme();

  static ThemeData buildDarkTheme() {
    final baseTextTheme = ThemeData.dark().textTheme.apply(
      bodyColor: AppColors.neutral12,
      displayColor: AppColors.neutral12,
      fontFamily: 'Google Sans',
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: 'Google Sans',
      scaffoldBackgroundColor: AppColors.neutral1,
      cardColor: AppColors.neutral2,
      canvasColor: AppColors.neutral1,
      dividerColor: AppColors.neutral4,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary9,
        onPrimary: AppColors.neutral1,
        primaryContainer: AppColors.neutral3,
        onPrimaryContainer: AppColors.primary9,
        secondary: AppColors.primary8,
        onSecondary: AppColors.neutral1,
        surface: AppColors.neutral2,
        onSurface: AppColors.neutral12,
        surfaceContainerHighest: AppColors.neutral3,
        outline: AppColors.neutral4,
        outlineVariant: AppColors.neutral5,
        error: AppColors.danger,
        onError: Colors.white,
      ),
      textTheme: baseTextTheme,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.neutral2,
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: AppRadius.radiusMd,
          borderSide: BorderSide(color: AppColors.neutral4),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.radiusMd,
          borderSide: BorderSide(color: AppColors.neutral4),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.radiusMd,
          borderSide: BorderSide(color: AppColors.primary9, width: 1.5),
        ),
        hintStyle: AppTypography.caption.copyWith(
          color: AppColors.neutral8,
        ),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.neutral2,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.radiusXl,
          side: BorderSide(color: AppColors.neutral4),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.neutral4,
          borderRadius: AppRadius.radiusSm,
        ),
        textStyle: AppTypography.label.copyWith(
          color: AppColors.neutral12,
          fontWeight: FontWeight.normal,
        ),
      ),
      scrollbarTheme: ScrollbarThemeData(
        interactive: true,
        thickness: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered) || states.contains(WidgetState.dragged)) {
            return 14.0;
          }
          return 10.0;
        }),
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.dragged)) {
            return AppColors.primary9;
          }
          if (states.contains(WidgetState.hovered)) {
            return AppColors.neutral9;
          }
          return AppColors.neutral7;
        }),
        trackVisibility: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.hovered) || states.contains(WidgetState.dragged);
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered) || states.contains(WidgetState.dragged)) {
            return AppColors.neutral3.withValues(alpha: 0.6);
          }
          return Colors.transparent;
        }),
        radius: const Radius.circular(6),
        crossAxisMargin: 2.0,
      ),
    );
  }
}
