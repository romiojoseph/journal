import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../config/app_config.dart';
import '../../models/journal.dart';
import '../../models/tag.dart';
import '../../providers/database_providers.dart';
import '../../providers/font_provider.dart';
import '../../providers/journal_provider.dart';
import '../../providers/tag_provider.dart';
import '../../services/export_service.dart';
import '../../services/quote_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../utils/app_date_format.dart';
import '../../utils/mood_utils.dart';
import '../common/action_menu.dart';
import '../common/app_dialog.dart';
import '../common/app_toast.dart';
import '../common/fire_delete_overlay.dart';
import 'mood_bar.dart';
import 'quote_display.dart';
import 'quoted_follow_up_preview.dart';
import 'quoted_journal_preview.dart';

class JournalCard extends ConsumerStatefulWidget {
  final Journal journal;

  const JournalCard({super.key, required this.journal});

  @override
  ConsumerState<JournalCard> createState() => _JournalCardState();
}

class _JournalCardState extends ConsumerState<JournalCard> {
  bool _isHovered = false;
  bool _isDeleting = false;

  void _handleCopy() {
    Clipboard.setData(ClipboardData(text: widget.journal.content));
    AppToast.show(
      context,
      message: 'Content copied to clipboard',
      type: ToastType.success,
    );
  }

  void _handleBookmark() {
    ref.read(journalProvider.notifier).toggleBookmark(widget.journal.id);
  }

  void _handleEdit() {
    context.push('/journal/${widget.journal.id}/edit');
  }

  void _handleQuote() {
    context.push('/new?quoteId=${widget.journal.id}');
  }

  Future<void> _handleDownload() async {
    try {
      final followUpRepo = ref.read(followUpRepositoryProvider);
      final followUps = await followUpRepo.getFollowUpsForJournal(
        widget.journal.id,
      );
      final moods = ref.read(tagProvider).collection.moods;
      final markdown = ExportService.instance.buildJournalMarkdown(
        journal: widget.journal,
        followUps: followUps,
        moods: moods,
      );
      final path = await ExportService.instance.saveTextFile(
        defaultFileName: ExportService.instance.journalFileName(
          widget.journal.createdAt,
        ),
        content: markdown,
      );
      if (mounted && path != null) {
        AppToast.show(
          context,
          message: 'Entry downloaded as Markdown',
          type: ToastType.success,
        );
      }
    } catch (e) {
      if (mounted) {
        AppToast.show(
          context,
          message: 'Failed to download entry: $e',
          type: ToastType.error,
        );
      }
    }
  }

  void _handleDelete() async {
    final confirm = await AppDialog.showConfirm(
      context: context,
      title: 'Burn Entry?',
      message:
          'Are you sure you want to permanently burn this entry? This cannot be undone.',
      confirmLabel: 'Burn it',
      isDanger: true,
    );

    if (confirm) {
      setState(() => _isDeleting = true);
    }
  }

  void _onAnimationComplete() {
    ref.read(journalProvider.notifier).deleteJournal(widget.journal.id);
  }

  @override
  Widget build(BuildContext context) {
    final journal = widget.journal;
    final moodTags = journal.tags.where((t) => t.type == 'mood').toList();
    final activityTags = journal.tags
        .where((t) => t.type == 'activity')
        .toList();
    final peopleTags = journal.tags.where((t) => t.type == 'people').toList();
    final placeTags = journal.tags.where((t) => t.type == 'place').toList();
    final moodCategories = ref.watch(
      tagProvider.select((s) => s.collection.moods),
    );
    final quoteMoodKey = QuoteService.resolveDominantMoodKey(
      moodTags,
      moods: moodCategories,
    );
    final writingFont = ref.watch(fontProvider);

    return Stack(
      children: [
        MouseRegion(
          onEnter: (_) => setState(() => _isHovered = true),
          onExit: (_) => setState(() => _isHovered = false),
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: () => context.push('/journal/${journal.id}'),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: _isHovered ? AppColors.neutral3 : AppColors.neutral1,
                border: const Border(
                  bottom: BorderSide(color: AppColors.neutral4, width: 2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Card Header: Mood Sentence & Mood Bar
                  if (journal.moodSentence != null &&
                      journal.moodSentence!.isNotEmpty) ...[
                    Text(
                      journal.moodSentence!,
                      style: AppTypography.body.copyWith(
                        color: AppColors.neutral11.withValues(alpha: 0.8),
                        fontWeight: FontWeight.w400,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs + AppSpacing.xxxs),
                  ],

                  if (moodTags.isNotEmpty) ...[
                    MoodBar(moods: moodTags, moodCategories: moodCategories),
                    const SizedBox(height: AppSpacing.lg),
                  ],

                  // Body Content
                  if (journal.content.isNotEmpty)
                    Text(
                      journal.content,
                      maxLines: 6,
                      overflow: TextOverflow.ellipsis,
                      style: writingFont.getTextStyle(
                        textStyle: AppTypography.heading6.copyWith(
                          color: AppColors.neutral12.withValues(alpha: 0.9),
                          fontWeight: FontWeight.w500,
                          height: 1.6,
                        ),
                      ),
                    )
                  else
                    QuoteDisplay(mood: quoteMoodKey ?? 'happy'),

                  // Quoted Previews
                  if (journal.quotedJournal != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: QuotedJournalPreview(
                        journal: journal.quotedJournal,
                      ),
                    ),
                  if (journal.quotedFollowUp != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: QuotedFollowUpPreview(
                        followUp: journal.quotedFollowUp,
                      ),
                    ),

                  const SizedBox(height: AppSpacing.md),

                  // Footer: Category Badges + Actions Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Category Summary Badges
                      Row(
                        children: [
                          if (moodTags.isNotEmpty)
                            _TagCategoryBadge(
                              icon: PhosphorIconsDuotone.asterisk,
                              categoryType: 'mood',
                              tags: moodTags,
                              moodCategories: moodCategories,
                            ),
                          if (activityTags.isNotEmpty)
                            _TagCategoryBadge(
                              icon: PhosphorIconsDuotone.personSimpleBike,
                              categoryType: 'activity',
                              tags: activityTags,
                            ),
                          if (peopleTags.isNotEmpty)
                            _TagCategoryBadge(
                              icon: PhosphorIconsDuotone.users,
                              categoryType: 'people',
                              tags: peopleTags,
                            ),
                          if (placeTags.isNotEmpty)
                            _TagCategoryBadge(
                              icon: PhosphorIconsDuotone.mapTrifold,
                              categoryType: 'place',
                              tags: placeTags,
                            ),
                        ],
                      ),

                      // Action Badges
                      Row(
                        children: [
                          if (journal.isBookmarked) ...[
                            Tooltip(
                              message: 'Bookmarked entry',
                              child: InkWell(
                                onTap: _handleBookmark,
                                borderRadius: BorderRadius.circular(100),
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  margin: const EdgeInsets.only(right: 8),
                                  decoration: BoxDecoration(
                                    color: AppColors.moodHappy.withValues(
                                      alpha: 0.15,
                                    ),
                                    borderRadius: BorderRadius.circular(100),
                                    border: Border.all(
                                      color: AppColors.moodHappy.withValues(
                                        alpha: 0.4,
                                      ),
                                    ),
                                  ),
                                  child: const Center(
                                    child: PhosphorIcon(
                                      PhosphorIconsFill.bookmarkSimple,
                                      size: 15,
                                      color: AppColors.moodHappy,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],

                          // Follow-ups count badge (always visible, matching Next.js)
                          _CategoryBadge(
                            icon: PhosphorIconsDuotone.chatCenteredDots,
                            count: journal.followUpCount > 0
                                ? journal.followUpCount
                                : null,
                            tooltip: '${journal.followUpCount} follow-ups',
                          ),

                          // Quote button
                          InkWell(
                            onTap: _handleQuote,
                            borderRadius: BorderRadius.circular(100),
                            child: _CategoryBadge(
                              icon: PhosphorIconsDuotone.repeat,
                              count: journal.quoteCount > 0
                                  ? journal.quoteCount
                                  : null,
                              tooltip: 'Quote Entry',
                            ),
                          ),

                          // 3-Dots Menu Dropdown
                          ActionMenuButton(
                            tooltip: 'Entry actions',
                            items: [
                              ActionMenuItem(
                                label: journal.isBookmarked
                                    ? 'Remove Bookmark'
                                    : 'Bookmark',
                                icon: journal.isBookmarked
                                    ? PhosphorIconsFill.bookmarkSimple
                                    : PhosphorIconsDuotone.bookmarkSimple,
                                iconColor: journal.isBookmarked
                                    ? AppColors.moodHappy
                                    : null,
                                onTap: _handleBookmark,
                              ),
                              ActionMenuItem(
                                label: 'Edit',
                                icon: PhosphorIconsDuotone.pencilSimple,
                                onTap: _handleEdit,
                              ),
                              ActionMenuItem(
                                label: 'Copy Content',
                                icon: PhosphorIconsDuotone.copy,
                                onTap: _handleCopy,
                              ),
                              ActionMenuItem(
                                label: 'Download MD',
                                icon: PhosphorIconsDuotone.downloadSimple,
                                onTap: _handleDownload,
                              ),
                              const ActionMenuItem.divider(),
                              ActionMenuItem(
                                label: 'Delete',
                                icon: PhosphorIconsDuotone.trash,
                                isDanger: true,
                                onTap: _handleDelete,
                              ),
                            ],
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: AppColors.neutral5,
                                borderRadius: BorderRadius.circular(100),
                                border: Border.all(color: AppColors.neutral6),
                              ),
                              child: const Center(
                                child: PhosphorIcon(
                                  PhosphorIconsDuotone.dotsThreeVertical,
                                  size: 15,
                                  color: AppColors.neutral10,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: AppSpacing.sm),

                  // Timestamps Row
                  Row(
                    children: [
                      Text(
                        AppDateFormat.detailedDateTime(journal.createdAt),
                        style: AppTypography.caption.copyWith(
                          color: AppColors.neutral10.withValues(alpha: 0.8),
                        ),
                      ),
                      if (journal.updatedAt.isAfter(
                        journal.createdAt.add(const Duration(minutes: 1)),
                      )) ...[
                        const SizedBox(width: AppSpacing.md),
                        Text(
                          'Last modified ${AppDateFormat.timeAgo(journal.updatedAt)}',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.neutral9.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),

        if (_isDeleting) FireDeleteOverlay(onComplete: _onAnimationComplete),
      ],
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  final Object icon;
  final int? count;
  final String tooltip;

  const _CategoryBadge({required this.icon, this.count, required this.tooltip});

  @override
  Widget build(BuildContext context) {
    final hasCount = count != null;

    return Tooltip(
      message: tooltip,
      child: Container(
        height: 32,
        margin: const EdgeInsets.only(right: 8),
        padding: EdgeInsets.symmetric(horizontal: hasCount ? 10 : 0),
        constraints: const BoxConstraints(minWidth: 32),
        decoration: BoxDecoration(
          color: AppColors.neutral5,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: AppColors.neutral6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            PhosphorIcon(icon, size: 15, color: AppColors.neutral10),
            if (hasCount) ...[
              const SizedBox(width: AppSpacing.xs - AppSpacing.xxs),
              Text(
                '$count',
                style: AppTypography.label.copyWith(
                  color: AppColors.neutral10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TagCategoryBadge extends StatefulWidget {
  final Object icon;
  final String categoryType;
  final List<Tag> tags;
  final List<MoodCategory> moodCategories;

  const _TagCategoryBadge({
    required this.icon,
    required this.categoryType,
    required this.tags,
    this.moodCategories = const [],
  });

  @override
  State<_TagCategoryBadge> createState() => _TagCategoryBadgeState();
}

class _TagCategoryBadgeState extends State<_TagCategoryBadge> {
  final OverlayPortalController _portalController = OverlayPortalController();
  final LayerLink _layerLink = LayerLink();
  bool _isHoveringBadge = false;
  bool _isHoveringPopover = false;
  Timer? _dismissTimer;

  void _onBadgeEnter() {
    _dismissTimer?.cancel();
    _isHoveringBadge = true;
    if (!_portalController.isShowing) {
      _portalController.show();
    }
    setState(() {});
  }

  void _onBadgeExit() {
    _isHoveringBadge = false;
    _scheduleDismiss();
    setState(() {});
  }

  void _onPopoverEnter() {
    _dismissTimer?.cancel();
    _isHoveringPopover = true;
    setState(() {});
  }

  void _onPopoverExit() {
    _isHoveringPopover = false;
    _scheduleDismiss();
    setState(() {});
  }

  void _scheduleDismiss() {
    _dismissTimer?.cancel();
    _dismissTimer = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      if (!_isHoveringBadge && !_isHoveringPopover) {
        if (_portalController.isShowing) {
          _portalController.hide();
        }
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    if (_portalController.isShowing) {
      _portalController.hide();
    }
    super.dispose();
  }

  String _getTitle() {
    final count = widget.tags.length;
    switch (widget.categoryType.toLowerCase()) {
      case 'mood':
        return count > 1 ? 'MOODS' : 'MOOD';
      case 'activity':
        return count > 1 ? 'ACTIVITIES' : 'ACTIVITY';
      case 'people':
        return 'PEOPLE';
      case 'place':
        return count > 1 ? 'PLACES' : 'PLACE';
      default:
        final base = widget.categoryType.toUpperCase();
        return count > 1 ? '${base}S' : base;
    }
  }

  Color _resolveMoodColor(Tag tag) {
    return MoodUtils.getMoodColor(tag, widget.moodCategories);
  }

  @override
  Widget build(BuildContext context) {
    final isHovered = _isHoveringBadge || _isHoveringPopover;

    return CompositedTransformTarget(
      link: _layerLink,
      child: MouseRegion(
        onEnter: (_) => _onBadgeEnter(),
        onExit: (_) => _onBadgeExit(),
        cursor: SystemMouseCursors.click,
        child: OverlayPortal(
          controller: _portalController,
          overlayChildBuilder: (context) {
            final renderBox = this.context.findRenderObject() as RenderBox?;
            final globalOffset =
                renderBox?.localToGlobal(Offset.zero) ?? Offset.zero;
            final showBelow = globalOffset.dy < 360;

            return Align(
              alignment: Alignment.topLeft,
              child: CompositedTransformFollower(
                link: _layerLink,
                showWhenUnlinked: false,
                targetAnchor: showBelow
                    ? Alignment.bottomCenter
                    : Alignment.topCenter,
                followerAnchor: showBelow
                    ? Alignment.topCenter
                    : Alignment.bottomCenter,
                offset: Offset(0, showBelow ? 6 : -6),
                child: Material(
                  color: Colors.transparent,
                  child: MouseRegion(
                    onEnter: (_) => _onPopoverEnter(),
                    onExit: (_) => _onPopoverExit(),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (showBelow)
                          CustomPaint(
                            size: const Size(12, 6),
                            painter: _TrianglePainter(
                              color: AppColors.neutral6,
                              pointsDown: false,
                            ),
                          ),
                        Container(
                          constraints: const BoxConstraints(
                            minWidth: 240,
                            maxWidth: 380,
                          ),
                          padding: const EdgeInsets.all(16),
                          decoration: ShapeDecoration(
                            color: AppColors.neutral4,
                            shape: const ContinuousRectangleBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(24),
                              ),
                              side: BorderSide(
                                color: AppColors.neutral5,
                                width: 2,
                              ),
                            ),
                            shadows: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.55),
                                blurRadius: 24,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(
                                padding: const EdgeInsets.only(bottom: 12),
                                margin: const EdgeInsets.only(bottom: 16),
                                decoration: const BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: AppColors.neutral1,
                                      width: 2,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  _getTitle(),
                                  style: AppTypography.tagline.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.neutral9,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxHeight: 256,
                                ),
                                child: SingleChildScrollView(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      for (
                                        int i = 0;
                                        i < widget.tags.length;
                                        i++
                                      ) ...[
                                        if (i > 0)
                                          const SizedBox(height: AppSpacing.sm),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            if (widget.categoryType ==
                                                'mood') ...[
                                              Container(
                                                width: 8,
                                                height: 8,
                                                decoration: BoxDecoration(
                                                  color: _resolveMoodColor(
                                                    widget.tags[i],
                                                  ),
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                              const SizedBox(
                                                width: AppSpacing.sm,
                                              ),
                                            ],
                                            Flexible(
                                              child: Text(
                                                widget.tags[i].name,
                                                style: AppTypography.caption
                                                    .copyWith(
                                                      color:
                                                          AppColors.neutral11,
                                                    ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!showBelow)
                          CustomPaint(
                            size: const Size(12, 6),
                            painter: _TrianglePainter(
                              color: AppColors.neutral6,
                              pointsDown: true,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (_portalController.isShowing) {
                _portalController.hide();
              } else {
                _portalController.show();
              }
              setState(() {});
            },
            child: AnimatedContainer(
              duration: AppConfig.animationNormal,
              height: 32,
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              constraints: const BoxConstraints(minWidth: 32),
              decoration: BoxDecoration(
                color: isHovered ? AppColors.neutral6 : AppColors.neutral5,
                borderRadius: BorderRadius.circular(100),
                border: Border.all(color: AppColors.neutral6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  PhosphorIcon(
                    widget.icon,
                    size: 15,
                    color: isHovered
                        ? AppColors.neutral13
                        : AppColors.neutral10,
                  ),
                  const SizedBox(width: AppSpacing.xs - AppSpacing.xxs),
                  Text(
                    '${widget.tags.length}',
                    style: AppTypography.label.copyWith(
                      color: isHovered
                          ? AppColors.neutral13
                          : AppColors.neutral10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TrianglePainter extends CustomPainter {
  final Color color;
  final bool pointsDown;
  _TrianglePainter({required this.color, this.pointsDown = true});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final path = Path();
    if (pointsDown) {
      path
        ..moveTo(0, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width / 2, size.height)
        ..close();
    } else {
      path
        ..moveTo(0, size.height)
        ..lineTo(size.width, size.height)
        ..lineTo(size.width / 2, 0)
        ..close();
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _TrianglePainter oldDelegate) =>
      color != oldDelegate.color || pointsDown != oldDelegate.pointsDown;
}
