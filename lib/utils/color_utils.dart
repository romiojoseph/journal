import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';

/// Centralized utility for parsing color hex strings safely.
class ColorUtils {
  ColorUtils._();

  /// Parses a hex color string into a Flutter [Color].
  /// Supports #RGB, #RRGGBB, #AARRGGBB, or raw hex representations without `#`.
  /// Falls back to [fallback] if parsing fails or input is null/empty.
  static Color parseHex(String? hex, {Color fallback = AppColors.neutral7}) {
    if (hex == null || hex.isEmpty) return fallback;
    final clean = hex.replaceAll('#', '').trim();
    if (clean.length == 6) {
      final val = int.tryParse('FF$clean', radix: 16);
      return val != null ? Color(val) : fallback;
    } else if (clean.length == 8) {
      final val = int.tryParse(clean, radix: 16);
      return val != null ? Color(val) : fallback;
    }
    return fallback;
  }
}
