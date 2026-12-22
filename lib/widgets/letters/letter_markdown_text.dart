import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/font_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';

/// Formatter for letters: displays text with exact 1:1 editor spacing,
/// rendering only timestamps as styled badges.
class LetterMarkdownText extends ConsumerWidget {
  final String text;

  const LetterMarkdownText({super.key, required this.text});

  static final RegExp _timestampPattern = RegExp(
    r'(?:\[([^\]]+, \d{4}(?: • | at |\s+)[^\]]+)\])|(?:### ([^\n]+, \d{4}(?: • | at |\s+)[^\n]+))',
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final writingFont = ref.watch(fontProvider);
    final baseStyle = writingFont.getTextStyle(
      textStyle: AppTypography.heading6.copyWith(
        color: AppColors.neutral11,
        height: 1.8,
      ),
    );

    final spans = <InlineSpan>[];
    int last = 0;

    for (final match in _timestampPattern.allMatches(text)) {
      if (match.start > last) {
        spans.add(TextSpan(text: text.substring(last, match.start)));
      }

      final raw = match.group(0)!;
      final cleanLabel = match.group(1) ?? match.group(2) ?? raw;

      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  cleanLabel.trim(),
                  style: AppTypography.heading3.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary9,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      last = match.end;
    }

    if (last < text.length) {
      spans.add(TextSpan(text: text.substring(last)));
    }

    return SizedBox(
      width: double.infinity,
      child: SelectableText.rich(TextSpan(children: spans, style: baseStyle)),
    );
  }
}
