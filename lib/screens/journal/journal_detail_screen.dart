import 'package:material_ui/material_ui.dart' hide LoadingIndicator;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../models/journal.dart';
import '../../providers/font_provider.dart';
import '../../providers/journal_provider.dart';
import '../../providers/tag_provider.dart';
import '../../services/export_service.dart';
import '../../services/quote_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../widgets/common/app_button.dart';
import '../../utils/app_date_format.dart';
import '../../widgets/common/app_dialog.dart';
import '../../widgets/common/app_toast.dart';
import '../../widgets/common/fire_delete_overlay.dart';
import '../../widgets/common/loading_indicator.dart';
import '../../widgets/follow_ups/follow_up_reply_bar.dart';
import '../../widgets/follow_ups/follow_up_section.dart';
import '../../widgets/journal/mood_bar.dart';
import '../../widgets/journal/quote_display.dart';
import '../../widgets/journal/quoted_follow_up_preview.dart';
import '../../widgets/journal/quoted_journal_preview.dart';
import '../../widgets/journal/tag_pill.dart';
import '../../utils/mood_utils.dart';

class JournalDetailScreen extends ConsumerStatefulWidget {
  final String journalId;

  const JournalDetailScreen({super.key, required this.journalId});

  @override
  ConsumerState<JournalDetailScreen> createState() =>
      _JournalDetailScreenState();
}

class _JournalDetailScreenState extends ConsumerState<JournalDetailScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _isDeleting = false;
  bool _isSidebarOpen = false;
  bool _isSidebarToggleHovered = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _handleCopy(String content) {
    Clipboard.setData(ClipboardData(text: content));
    AppToast.show(
      context,
      message: 'Content copied to clipboard',
      type: ToastType.success,
    );
  }

  void _handleBookmark() {
    ref.read(journalProvider.notifier).toggleBookmark(widget.journalId);
    ref.invalidate(journalDetailProvider(widget.journalId));
  }

  void _handleQuote() {
    context.push('/new?quoteId=${widget.journalId}');
  }

  Future<void> _handleDownload(Journal journal) async {
    try {
      final moods = ref.read(tagProvider).collection.moods;
      final markdown = ExportService.instance.buildJournalMarkdown(
        journal: journal,
        followUps: journal.followUps,
        moods: moods,
      );
      final path = await ExportService.instance.saveTextFile(
        defaultFileName: ExportService.instance.journalFileName(
          journal.createdAt,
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

  void _handleEdit() {
    context.push('/journal/${widget.journalId}/edit');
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
    ref.read(journalProvider.notifier).deleteJournal(widget.journalId);
    context.go('/diary');
  }

  String _formatDate(DateTime dt) {
    return AppDateFormat.compactDateTime(dt);
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(journalDetailProvider(widget.journalId));
    final writingFont = ref.watch(fontProvider);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(
          LogicalKeyboardKey.enter,
          control: true,
          alt: true,
        ): _handleEdit,
        const SingleActivator(
          LogicalKeyboardKey.keyK,
          control: true,
        ): () => setState(() => _isSidebarOpen = !_isSidebarOpen),
      },
      child: Focus(
        autofocus: true,
        child: detailAsync.when(
      skipLoadingOnReload: true,
      data: (journal) {
        if (journal == null) {
          return Scaffold(
            backgroundColor: AppColors.neutral1,
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Journal entry not found',
                    style: AppTypography.heading6.copyWith(
                      color: AppColors.neutral10,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppButton(
                    label: 'Back to Diary',
                    size: AppButtonSize.medium,
                    variant: AppButtonVariant.primary,
                    onPressed: () => context.go('/diary'),
                  ),
                ],
              ),
            ),
          );
        }

        final moodTags = journal.tags.where((t) => t.type == 'mood').toList();
        final activityTags = journal.tags
            .where((t) => t.type == 'activity')
            .toList();
        final peopleTags = journal.tags
            .where((t) => t.type == 'people')
            .toList();
        final placeTags = journal.tags.where((t) => t.type == 'place').toList();
        final moodCategories = ref.watch(
          tagProvider.select((s) => s.collection.moods),
        );

        return Stack(
          children: [
            Scaffold(
              backgroundColor: AppColors.neutral1,
              body: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Main Content Area (Centered horizontally, top-aligned vertically, max-width 728px)
                  Expanded(
                    child: Column(
                      children: [
                        // Fixed Header Top Bar (matching letter_editor_screen)
                        Container(
                          height: 64,
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          decoration: const BoxDecoration(
                            color: AppColors.neutral1,
                            border: Border(
                              bottom: BorderSide(color: AppColors.neutral3),
                            ),
                          ),
                          child: Row(
                            children: [
                              IconButton(
                                icon: const PhosphorIcon(
                                  PhosphorIconsBold.caretLeft,
                                  size: 24,
                                  color: AppColors.neutral10,
                                ),
                                onPressed: () => context.canPop()
                                    ? context.pop()
                                    : context.go('/diary'),
                                tooltip: 'Back to Diary',
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Text(
                                AppDateFormat.weekdayDayMonthTime(
                                  journal.createdAt,
                                ),
                                style: AppTypography.heading5.copyWith(
                                  color: AppColors.neutral12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Scrollable Content
                        Expanded(
                          child: SingleChildScrollView(
                            controller: _scrollController,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 32,
                              vertical: 24,
                            ),
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: Container(
                                constraints: const BoxConstraints(
                                  maxWidth: 728,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Mood Sentence
                                    if (journal.moodSentence != null &&
                                        journal.moodSentence!.isNotEmpty) ...[
                                      Text(
                                        journal.moodSentence!,
                                        style: AppTypography.body.copyWith(
                                          color: AppColors.neutral11,
                                          fontWeight: FontWeight.w500,
                                          height: 1.4,
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.sm),
                                    ],

                                    // Mood Bar
                                    if (moodTags.isNotEmpty) ...[
                                      MoodBar(
                                        moods: moodTags,
                                        moodCategories: moodCategories,
                                      ),
                                      const SizedBox(height: AppSpacing.xl),
                                    ],

                                    // Content Text
                                    if (journal.content.isNotEmpty)
                                      SizedBox(
                                        width: double.infinity,
                                        child: SelectableText(
                                          journal.content,
                                          style: writingFont.getTextStyle(
                                            textStyle: AppTypography.heading5
                                                .copyWith(
                                                  color: AppColors.neutral12
                                                      .withValues(alpha: 0.95),
                                                  height: 1.8,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                          ),
                                        ),
                                      )
                                    else
                                      QuoteDisplay(
                                        mood:
                                            QuoteService.resolveDominantMoodKey(
                                              moodTags,
                                            ) ??
                                            'happy',
                                      ),

                                    // Quoted Previews
                                    if (journal.quotedJournal != null) ...[
                                      const SizedBox(height: AppSpacing.lg),
                                      QuotedJournalPreview(
                                        journal: journal.quotedJournal,
                                      ),
                                    ],

                                    if (journal.quotedFollowUp != null) ...[
                                      const SizedBox(height: AppSpacing.lg),
                                      QuotedFollowUpPreview(
                                        followUp: journal.quotedFollowUp,
                                      ),
                                    ],

                                    const SizedBox(height: AppSpacing.xxxl - AppSpacing.xxs),

                                    // Follow-ups section
                                    FollowUpSection(journalId: journal.id),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Fixed Chat-Style Reply Bar at Bottom
                        Container(
                          width: double.infinity,
                          decoration: const BoxDecoration(
                            color: AppColors.neutral1,
                            border: Border(
                              top: BorderSide(color: AppColors.neutral3),
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 16,
                          ),
                          child: Align(
                            alignment: Alignment.topCenter,
                            child: Container(
                              constraints: const BoxConstraints(maxWidth: 728),
                              child: FollowUpReplyBar(
                                journalId: journal.id,
                                onNoteAdded: () {
                                  WidgetsBinding.instance.addPostFrameCallback((
                                    _,
                                  ) {
                                    if (_scrollController.hasClients) {
                                      _scrollController.animateTo(
                                        _scrollController
                                            .position
                                            .maxScrollExtent,
                                        duration: const Duration(
                                          milliseconds: 300,
                                        ),
                                        curve: Curves.easeOutCubic,
                                      );
                                    }
                                  });
                                },
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Right Sidebar (Next.js layout: width 360px)
                  if (_isSidebarOpen)
                    Container(
                      width: 360,
                      decoration: const BoxDecoration(
                        color: AppColors.neutral2,
                        border: Border(
                          left: BorderSide(color: AppColors.neutral5, width: 1),
                        ),
                      ),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Top Action Grid
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _SidebarActionButton(
                                  icon: PhosphorIconsDuotone.pencilSimple,
                                  label: 'Edit',
                                  onTap: _handleEdit,
                                ),
                                _SidebarActionButton(
                                  icon: PhosphorIconsDuotone.repeat,
                                  label: 'Quote',
                                  onTap: _handleQuote,
                                ),
                                _SidebarActionButton(
                                  icon: journal.isBookmarked
                                      ? PhosphorIconsFill.bookmarkSimple
                                      : PhosphorIconsDuotone.bookmarkSimple,
                                  label: journal.isBookmarked
                                      ? 'Saved'
                                      : 'Bookmark',
                                  color: journal.isBookmarked
                                      ? AppColors.moodHappy
                                      : null,
                                  onTap: _handleBookmark,
                                ),
                                _SidebarActionButton(
                                  icon: PhosphorIconsDuotone.copy,
                                  label: 'Copy',
                                  onTap: () => _handleCopy(journal.content),
                                ),
                                _SidebarActionButton(
                                  icon: PhosphorIconsDuotone.downloadSimple,
                                  label: 'Export',
                                  onTap: () => _handleDownload(journal),
                                ),
                                _SidebarActionButton(
                                  icon: PhosphorIconsDuotone.trash,
                                  label: 'Burn',
                                  color: AppColors.danger,
                                  onTap: _handleDelete,
                                ),
                              ],
                            ),

                            const Divider(
                              color: AppColors.neutral5,
                              height: 32,
                            ),

                            // Timestamps
                            Text(
                              'DATE',
                              style: AppTypography.tagline.copyWith(
                                letterSpacing: 0.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.neutral9,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              _formatDate(journal.createdAt),
                              style: AppTypography.caption.copyWith(
                                color: AppColors.neutral11,
                              ),
                            ),
                            if (journal.updatedAt.isAfter(
                              journal.createdAt.add(const Duration(minutes: 1)),
                            )) ...[
                              const SizedBox(height: AppSpacing.xxs),
                              Text(
                                'Modified: ${_formatDate(journal.updatedAt)}',
                                style: AppTypography.label.copyWith(
                                  color: AppColors.neutral9,
                                ),
                              ),
                            ],

                            const Divider(
                              color: AppColors.neutral5,
                              height: 32,
                            ),

                            // Moods
                            if (moodTags.isNotEmpty) ...[
                              Text(
                                'MOODS',
                                style: AppTypography.tagline.copyWith(
                                  letterSpacing: 0.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.neutral9,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs + AppSpacing.xxxs),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: moodTags
                                    .map(
                                      (t) => TagPill(
                                        text: t.name,
                                        color: MoodUtils.getMoodColor(
                                          t,
                                          moodCategories,
                                        ),
                                        isSelected: true,
                                      ),
                                    )
                                    .toList(),
                              ),
                              const SizedBox(height: AppSpacing.xl),
                            ],

                            // Connectors
                            if (activityTags.isNotEmpty) ...[
                              Text(
                                'ACTIVITIES',
                                style: AppTypography.tagline.copyWith(
                                  letterSpacing: 0.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.neutral9,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: activityTags
                                    .map(
                                      (t) => TagPill(
                                        text: t.name,
                                        color: AppColors.connectorActivity,
                                        isSelected: true,
                                      ),
                                    )
                                    .toList(),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                            ],

                            if (peopleTags.isNotEmpty) ...[
                              Text(
                                'PEOPLE',
                                style: AppTypography.tagline.copyWith(
                                  letterSpacing: 0.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.neutral9,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: peopleTags
                                    .map(
                                      (t) => TagPill(
                                        text: t.name,
                                        color: AppColors.connectorPeople,
                                        isSelected: true,
                                      ),
                                    )
                                    .toList(),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                            ],

                            if (placeTags.isNotEmpty) ...[
                              Text(
                                'PLACES',
                                style: AppTypography.tagline.copyWith(
                                  letterSpacing: 0.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.neutral9,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: placeTags
                                    .map(
                                      (t) => TagPill(
                                        text: t.name,
                                        color: AppColors.connectorPlaces,
                                        isSelected: true,
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Positioned(
              right: _isSidebarOpen ? 380 : 16,
              top: 118,
              child: Tooltip(
                message: _isSidebarOpen
                    ? 'Hide details panel'
                    : 'Show details panel',
                child: MouseRegion(
                  onEnter: (_) =>
                      setState(() => _isSidebarToggleHovered = true),
                  onExit: (_) =>
                      setState(() => _isSidebarToggleHovered = false),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () =>
                          setState(() => _isSidebarOpen = !_isSidebarOpen),
                      borderRadius: BorderRadius.circular(100),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _isSidebarToggleHovered
                              ? AppColors.neutral5
                              : AppColors.neutral2,
                          borderRadius: BorderRadius.circular(100),
                          border: Border.all(
                            color: AppColors.neutral5,
                            width: 1,
                          ),
                        ),
                        child: Transform.flip(
                          flipX: true,
                          child: PhosphorIcon(
                            _isSidebarToggleHovered
                                ? PhosphorIconsFill.sidebarSimple
                                : PhosphorIconsDuotone.sidebarSimple,
                            size: 20,
                            color: AppColors.neutral10,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (_isDeleting)
              FireDeleteOverlay(onComplete: _onAnimationComplete),
          ],
        );
      },
      loading: () =>
          const LoadingIndicator(fullPage: true, message: 'Loading entry...'),
      error: (err, _) => Scaffold(
        backgroundColor: AppColors.neutral1,
        body: Center(
          child: Text(
            'Error: $err',
            style: const TextStyle(color: AppColors.danger),
          ),
        ),
      ),
        ),
      ),
    );
  }
}

class _SidebarActionButton extends StatelessWidget {
  final Object icon;
  final String label;
  final Color? color;
  final VoidCallback onTap;

  const _SidebarActionButton({
    required this.icon,
    required this.label,
    this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? AppColors.neutral11;
    return Tooltip(
      message: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: ShapeDecoration(
            color: AppColors.neutral4,
            shape: ContinuousRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppColors.neutral5),
            ),
          ),
          child: PhosphorIcon(icon, size: 20, color: effectiveColor),
        ),
      ),
    );
  }
}
