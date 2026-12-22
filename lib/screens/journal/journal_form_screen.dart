import 'dart:async';
import 'package:material_ui/material_ui.dart' hide LoadingIndicator;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../config/app_config.dart';
import '../../models/follow_up.dart';
import '../../models/journal.dart';
import '../../models/tag.dart';
import '../../providers/database_providers.dart';
import '../../providers/font_provider.dart';
import '../../providers/journal_provider.dart';
import '../../providers/tag_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../utils/app_date_format.dart';
import '../../utils/mood_utils.dart';
import '../../utils/text_utils.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_dialog.dart';
import '../../widgets/common/app_toast.dart';
import '../../widgets/common/loading_indicator.dart';
import '../../widgets/form/tag_sidebar.dart';
import '../../widgets/journal/quoted_follow_up_preview.dart';
import '../../widgets/journal/quoted_journal_preview.dart';
import '../../widgets/journal/tag_pill.dart';
import '../main_shell.dart';

class JournalFormScreen extends ConsumerStatefulWidget {
  final String? editJournalId;
  final String? quoteId;
  final String? quoteFollowUpId;

  const JournalFormScreen({
    super.key,
    this.editJournalId,
    this.quoteId,
    this.quoteFollowUpId,
  });

  @override
  ConsumerState<JournalFormScreen> createState() => _JournalFormScreenState();
}

class _JournalFormScreenState extends ConsumerState<JournalFormScreen> {
  final TextEditingController _contentController = TextEditingController();
  final FocusNode _contentFocusNode = FocusNode();
  List<Tag> _selectedTags = [];
  Journal? _quotedJournal;
  FollowUp? _quotedFollowUp;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _saveStatus; // 'saving' | 'saved' | null
  Timer? _draftTimer;
  String _initialContent = '';
  List<String> _initialTagIds = [];
  late final FocusModeNotifier _focusModeNotifier;

  bool get isEditMode => widget.editJournalId != null;

  @override
  void initState() {
    super.initState();
    _focusModeNotifier = ref.read(focusModeProvider.notifier);
    _contentFocusNode.addListener(_onFocusChange);
    _loadInitialData();
  }

  void _onFocusChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusModeNotifier.reset();
    });
    _draftTimer?.cancel();
    _contentFocusNode.removeListener(_onFocusChange);
    _contentFocusNode.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    final journalRepo = ref.read(journalRepositoryProvider);
    final followUpRepo = ref.read(followUpRepositoryProvider);
    final settingsRepo = ref.read(settingsRepositoryProvider);

    if (isEditMode) {
      final existing = await journalRepo.getJournalById(widget.editJournalId!);
      if (existing != null && mounted) {
        _contentController.text = existing.content;
        _selectedTags = List.from(existing.tags);
        _quotedJournal = existing.quotedJournal;
        _quotedFollowUp = existing.quotedFollowUp;
        _initialContent = existing.content.trim();
        _initialTagIds = existing.tags.map((t) => t.id).toList();
      }
    } else {
      // Load quote targets if specified
      if (widget.quoteId != null) {
        _quotedJournal = await journalRepo.getJournalById(widget.quoteId!);
      }
      if (widget.quoteFollowUpId != null) {
        _quotedFollowUp = await followUpRepo.getFollowUpById(
          widget.quoteFollowUpId!,
        );
      }

      // Load draft if not editing
      final draft = await settingsRepo.getJournalDraft();
      if (draft != null && draft.isNotEmpty && mounted) {
        _contentController.text = draft;
      }

      final draftTagIds = await settingsRepo.getJournalDraftTags();
      if (draftTagIds.isNotEmpty && mounted) {
        final tagRepo = ref.read(tagRepositoryProvider);
        final allTags = await tagRepo.getAllTags();
        _selectedTags = allTags
            .where((t) => draftTagIds.contains(t.id))
            .toList();
      }

      _startAutoSaveDraft();
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  void _startAutoSaveDraft() {
    _draftTimer = Timer.periodic(AppConfig.autosaveInterval, (_) async {
      if (!mounted || isEditMode) return;
      final text = _contentController.text.trim();
      final settingsRepo = ref.read(settingsRepositoryProvider);

      if (text.isNotEmpty || _selectedTags.isNotEmpty) {
        setState(() => _saveStatus = 'saving');
        await settingsRepo.saveJournalDraft(
          content: text,
          tagIds: _selectedTags.map((t) => t.id).toList(),
        );
        if (mounted) {
          setState(() => _saveStatus = 'saved');
          Future.delayed(AppConfig.savedIndicatorDuration, () {
            if (mounted && _saveStatus == 'saved') {
              setState(() => _saveStatus = null);
            }
          });
        }
      }
    });
  }

  Future<void> _handleBack() async {
    if (isEditMode) {
      final currentContent = _contentController.text.trim();
      final currentTagIds = _selectedTags.map((t) => t.id).toSet();
      final initialTagSet = _initialTagIds.toSet();
      final hasChanges =
          currentContent != _initialContent ||
          currentTagIds.length != initialTagSet.length ||
          !currentTagIds.containsAll(initialTagSet);

      if (hasChanges) {
        final discard = await AppDialog.showConfirm(
          context: context,
          title: 'Discard Changes?',
          message:
              'You have unsaved changes. Are you sure you want to discard them?',
          confirmLabel: 'Discard',
          isDanger: true,
        );
        if (!discard || !mounted) return;
      }
    }
    if (context.mounted) {
      context.pop();
    }
  }

  void _handleShortcutSave() {
    if (!_isSaving) {
      _handleSubmit();
    }
  }

  void _onTagSelected(Tag tag) {
    if (!_selectedTags.any((t) => t.id == tag.id)) {
      setState(() => _selectedTags.add(tag));
    }
  }

  void _onTagRemoved(Tag tag) {
    setState(() => _selectedTags.removeWhere((t) => t.id == tag.id));
  }

  Future<void> _handleSubmit() async {
    final hasMood = _selectedTags.any((t) => t.type == 'mood');
    if (!hasMood) {
      AppDialog.showAlert(
        context: context,
        title: 'Mood Required',
        message:
            'Please select at least one mood tag before saving your entry.',
      );
      return;
    }

    setState(() => _isSaving = true);
    final journalRepo = ref.read(journalRepositoryProvider);
    final settingsRepo = ref.read(settingsRepositoryProvider);
    final tagIds = _selectedTags.map((t) => t.id).toList();

    try {
      final String targetJournalId;
      if (isEditMode) {
        targetJournalId = widget.editJournalId!;
        await journalRepo.updateJournal(
          id: targetJournalId,
          content: _contentController.text.trim(),
          tagIds: tagIds,
          quotedJournalId: _quotedJournal?.id,
          quotedFollowUpId: _quotedFollowUp?.id,
        );
      } else {
        final created = await journalRepo.createJournal(
          content: _contentController.text.trim(),
          tagIds: tagIds,
          quotedJournalId: _quotedJournal?.id,
          quotedFollowUpId: _quotedFollowUp?.id,
        );
        targetJournalId = created.id;
        await settingsRepo.clearJournalDraft();
      }

      ref.read(journalProvider.notifier).loadJournals();
      if (isEditMode && widget.editJournalId != null) {
        ref.invalidate(journalDetailProvider(widget.editJournalId!));
      }

      if (mounted) {
        if (isEditMode) {
          AppToast.show(
            context,
            message: 'Journal updated',
            type: ToastType.success,
          );
        } else {
          AppToast.show(
            context,
            message: 'Entry added to diary',
            type: ToastType.success,
          );
        }
        context.go('/journal/$targetJournalId');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        AppDialog.showAlert(
          context: context,
          title: 'Error',
          message: 'Failed to save journal: $e',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const LoadingIndicator(
        fullPage: true,
        message: 'Preparing editor...',
      );
    }

    final tagState = ref.watch(tagProvider);
    final writingFont = ref.watch(fontProvider);
    final isFocusMode = ref.watch(focusModeProvider);
    final text = _contentController.text;
    final charCount = text.length;
    final wordCount = TextUtils.wordCount(text);

    final String buttonLabel = isEditMode
        ? 'Update Entry'
        : (text.trim().isEmpty ? 'Check In' : 'Add to Diary');

    final Object buttonIcon = isEditMode
        ? PhosphorIconsBold.check
        : (text.trim().isEmpty
              ? PhosphorIconsDuotone.asterisk
              : PhosphorIconsDuotone.calendarPlus);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        backgroundColor: AppColors.neutral1,
        body: CallbackShortcuts(
          bindings: {
            SingleActivator(LogicalKeyboardKey.keyS, control: true):
                _handleShortcutSave,
            SingleActivator(LogicalKeyboardKey.keyS, meta: true):
                _handleShortcutSave,
            SingleActivator(LogicalKeyboardKey.enter, control: true):
                _handleShortcutSave,
            SingleActivator(LogicalKeyboardKey.enter, meta: true):
                _handleShortcutSave,
            const SingleActivator(LogicalKeyboardKey.f11): () =>
                ref.read(focusModeProvider.notifier).toggle(),
            const SingleActivator(LogicalKeyboardKey.escape): () {
              if (isFocusMode) {
                ref.read(focusModeProvider.notifier).reset();
              }
            },
          },
          child: Focus(
            autofocus: true,
            child: Row(
              children: [
                // Main Editor Area
                Expanded(
                  child: Column(
                    children: [
                      // Fixed Header Top Bar (matching Letter Editor)
                      if (!isFocusMode)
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
                                onPressed: _handleBack,
                                tooltip: 'Back',
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Text(
                                isEditMode
                                    ? 'Anything else to add?'
                                    : "What's on your mind?",
                                style: AppTypography.heading5.copyWith(
                                  color: AppColors.neutral12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                AppDateFormat.compactDateTime(DateTime.now()),
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.neutral9,
                                ),
                              ),
                            ],
                          ),
                        ),

                      // Centered Writing Canvas (max-width 728px)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 24,
                          ),
                          child: Center(
                            child: Container(
                              constraints: const BoxConstraints(maxWidth: 728),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Selected tags (outside top fixed bar, above writing area)
                                  if (_selectedTags.isNotEmpty) ...[
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: _selectedTags.map((t) {
                                        final Color pillColor;
                                        if (t.type == 'mood') {
                                          pillColor = MoodUtils.getMoodColor(
                                            t,
                                            tagState.collection.moods,
                                          );
                                        } else if (t.type == 'people') {
                                          pillColor = AppColors.connectorPeople;
                                        } else if (t.type == 'place') {
                                          pillColor = AppColors.connectorPlaces;
                                        } else {
                                          pillColor =
                                              AppColors.connectorActivity;
                                        }
                                        return TagPill(
                                          text: t.name,
                                          color: pillColor,
                                          isSelected: true,
                                          onRemove: () => _onTagRemoved(t),
                                        );
                                      }).toList(),
                                    ),
                                    const SizedBox(height: AppSpacing.xxl),
                                  ],

                                  // Quoted Previews (if quoting)
                                  if (_quotedJournal != null)
                                    QuotedJournalPreview(
                                      journal: _quotedJournal,
                                      onDetach: () =>
                                          setState(() => _quotedJournal = null),
                                    ),
                                  if (_quotedFollowUp != null)
                                    QuotedFollowUpPreview(
                                      followUp: _quotedFollowUp,
                                      onDetach: () => setState(
                                        () => _quotedFollowUp = null,
                                      ),
                                    ),

                                  // Seamless borderless writing area (matching Letter Editor)
                                  Expanded(
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () =>
                                          _contentFocusNode.requestFocus(),
                                      child: TextField(
                                        controller: _contentController,
                                        focusNode: _contentFocusNode,
                                        maxLines: null,
                                        expands: true,
                                        textAlignVertical:
                                            TextAlignVertical.top,
                                        onChanged: (_) => setState(() {}),
                                        style: writingFont.getTextStyle(
                                          textStyle: AppTypography.subtitle
                                              .copyWith(
                                                color: AppColors.neutral12,
                                                height: 1.8,
                                              ),
                                        ),
                                        decoration: InputDecoration(
                                          hintText:
                                              'Pour it out... Leave empty for a quick mood check-in...',
                                          hintStyle: writingFont.getTextStyle(
                                            textStyle: AppTypography.subtitle
                                                .copyWith(
                                                  color: AppColors.neutral8,
                                                  height: 1.8,
                                                ),
                                          ),
                                          border: InputBorder.none,
                                          enabledBorder: InputBorder.none,
                                          focusedBorder: InputBorder.none,
                                          disabledBorder: InputBorder.none,
                                          errorBorder: InputBorder.none,
                                          focusedErrorBorder: InputBorder.none,
                                          contentPadding: EdgeInsets.zero,
                                          filled: false,
                                        ),
                                      ),
                                    ),
                                  ),

                                  // Bottom toolbar: word count, save status, submit pill button
                                  if (!isFocusMode) ...[
                                    const SizedBox(height: AppSpacing.md),
                                    Row(
                                      children: [
                                        Text(
                                          '$charCount chars  •  $wordCount words',
                                          style: AppTypography.caption.copyWith(
                                            color: AppColors.neutral9,
                                          ),
                                        ),
                                        if (_saveStatus != null) ...[
                                          const SizedBox(width: AppSpacing.md),
                                          Text(
                                            _saveStatus == 'saving'
                                                ? 'Saving...'
                                                : 'Saved',
                                            style: AppTypography.caption
                                                .copyWith(
                                                  color: _saveStatus == 'saved'
                                                      ? AppColors.primary9
                                                      : AppColors.neutral9,
                                                ),
                                          ),
                                        ],
                                        const Spacer(),
                                        AppButton(
                                          label: 'Reset',
                                          icon: PhosphorIconsRegular
                                              .arrowCounterClockwise,
                                          size: AppButtonSize.large,
                                          variant: AppButtonVariant.ghost,
                                          onPressed: _isSaving
                                              ? null
                                              : () {
                                                  setState(() {
                                                    _contentController.clear();
                                                    _selectedTags.clear();
                                                    _saveStatus = null;
                                                  });
                                                },
                                        ),
                                        const SizedBox(width: AppSpacing.xs),
                                        AppButton(
                                          label: buttonLabel,
                                          icon: buttonIcon,
                                          size: AppButtonSize.large,
                                          variant: AppButtonVariant.neutral,
                                          isLoading: _isSaving,
                                          onPressed: _isSaving
                                              ? null
                                              : _handleSubmit,
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Tag Sidebar (Right)
                if (!isFocusMode)
                  TagSidebar(
                    tagCollection: tagState.collection,
                    selectedTags: _selectedTags,
                    onTagSelected: _onTagSelected,
                    onTagRemoved: _onTagRemoved,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
