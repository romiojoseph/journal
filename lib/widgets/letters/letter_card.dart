import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../config/app_config.dart';
import '../../models/letter.dart';
import '../../providers/font_provider.dart';
import '../../providers/letter_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../common/app_button.dart';
import '../../utils/app_date_format.dart';
import '../../utils/text_utils.dart';
import '../common/app_dialog.dart';
import '../common/fire_delete_overlay.dart';

class LetterCard extends ConsumerStatefulWidget {
  final Letter letter;

  const LetterCard({super.key, required this.letter});

  @override
  ConsumerState<LetterCard> createState() => _LetterCardState();
}

class _LetterCardState extends ConsumerState<LetterCard> {
  bool _isHovered = false;
  bool _isDeleting = false;

  void _handleDelete() async {
    final confirm = await AppDialog.showConfirm(
      context: context,
      title: 'Burn Letter?',
      message:
          'Are you sure you want to permanently burn this letter? This cannot be undone.',
      confirmLabel: 'Burn it',
      isDanger: true,
    );

    if (confirm) {
      setState(() => _isDeleting = true);
    }
  }

  void _onDeleteComplete() {
    ref.read(letterProvider.notifier).deleteLetter(widget.letter.id);
  }

  String _cleanBodyPreview(String body) {
    var clean = body
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll(RegExp(r'\*\*(.+?)\*\*', dotAll: true), r'$1')
        .replaceAll(RegExp(r'__(.+?)__', dotAll: true), r'$1')
        .replaceAll(RegExp(r'==(.+?)==', dotAll: true), r'$1')
        .replaceAll(RegExp(r'\[[^\]]+\]'), '')
        .replaceAll(RegExp(r'### [^\n]+'), '')
        .replaceAll('**', '')
        .replaceAll('__', '')
        .replaceAll('==', '');
    clean = clean.replaceAll(RegExp(r'\s+'), ' ').trim();
    return clean.isEmpty ? 'No content' : clean;
  }

  @override
  Widget build(BuildContext context) {
    final letter = widget.letter;
    final dateStr = AppDateFormat.compactDateTime(letter.createdAt);
    final isEdited = letter.updatedAt.isAfter(
      letter.createdAt.add(const Duration(minutes: 1)),
    );
    final preview = _cleanBodyPreview(letter.body);
    final writingFont = ref.watch(fontProvider);
    final cleanBody = letter.body.trim();
    final wordCount = TextUtils.wordCount(cleanBody);
    final wordLabel = wordCount == 1 ? 'word' : 'words';

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: Stack(
        children: [
          AnimatedContainer(
            duration: AppConfig.animationNormal,
            transform: Matrix4.translationValues(0, _isHovered ? -4.0 : 0.0, 0),
            padding: const EdgeInsets.all(24),
            decoration: ShapeDecoration(
              color: AppColors.neutral4,
              shape: ContinuousRectangleBorder(
                borderRadius: AppRadius.radiusCard,
                side: BorderSide(
                  color: _isHovered ? AppColors.neutral1 : AppColors.neutral5,
                  width: 2,
                ),
              ),
              shadows: [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: _isHovered ? 0.45 : 0.2,
                  ),
                  blurRadius: _isHovered ? 24 : 10,
                  offset: Offset(0, _isHovered ? 8 : 4),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Main section
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        letter.title.isNotEmpty
                            ? letter.title
                            : 'Untitled Letter',
                        style: writingFont.getTextStyle(
                          textStyle: AppTypography.heading5.copyWith(
                            color: AppColors.neutral12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          preview,
                          style: writingFont.getTextStyle(
                            textStyle: AppTypography.subtitle.copyWith(
                              color: AppColors.neutral10,
                              height: 1.7,
                            ),
                          ),
                          maxLines: 5,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm + AppSpacing.xxs),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  dateStr,
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.neutral9,
                                  ),
                                ),
                                if (isEdited) ...[
                                  const SizedBox(width: AppSpacing.sm),
                                  Flexible(
                                    child: Text(
                                      'Modified ${AppDateFormat.timeAgo(letter.updatedAt)}',
                                      style: AppTypography.caption.copyWith(
                                        color: AppColors.neutral8,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            '$wordCount $wordLabel • ${letter.body.length} chars',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.neutral8,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Glassmorphism Hover Overlay with Quick Actions
          if (_isHovered)
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.65),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AppButton(
                          label: 'Read & Edit',
                          icon: PhosphorIconsDuotone.bookOpen,
                          size: AppButtonSize.medium,
                          variant: AppButtonVariant.neutral,
                          onPressed: () =>
                              context.push('/letters/${letter.id}'),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        AppButton(
                          icon: PhosphorIconsDuotone.trash,
                          isIconOnly: true,
                          isCircle: true,
                          size: AppButtonSize.medium,
                          variant: AppButtonVariant.outline,
                          tooltip: 'Burn Letter',
                          onPressed: _handleDelete,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          if (_isDeleting) FireDeleteOverlay(onComplete: _onDeleteComplete),
        ],
      ),
    );
  }
}
