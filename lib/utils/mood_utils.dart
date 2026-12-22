import 'package:material_ui/material_ui.dart';
import '../models/tag.dart';
import '../theme/app_colors.dart';
import 'color_utils.dart';

class MoodUtils {
  MoodUtils._();

  /// Parses hex color strings safely using [ColorUtils.parseHex].
  static Color parseColor(String? colorStr, {Color fallback = AppColors.neutral7}) =>
      ColorUtils.parseHex(colorStr, fallback: fallback);

  /// Resolves the color for a mood tag dynamically against the database/provider
  /// mood categories, matching Next.js `getMoodColor(tagName, moods)`.
  static Color getMoodColor(Tag tag, [List<MoodCategory> moodCategories = const []]) {
    if (tag.color != null && tag.color!.isNotEmpty) {
      return parseColor(tag.color);
    }

    final tagNameLower = tag.name.toLowerCase().trim();

    for (final cat in moodCategories) {
      final isParentMatch = cat.name.toLowerCase().trim() == tagNameLower ||
          cat.id == tag.id ||
          (tag.parentMoodId != null && cat.id == tag.parentMoodId);

      final isChildMatch = cat.childTags.any(
        (c) => c.name.toLowerCase().trim() == tagNameLower || c.id == tag.id,
      );

      if (isParentMatch || isChildMatch) {
        return parseColor(cat.color);
      }
    }

    return AppColors.neutral7;
  }
}
