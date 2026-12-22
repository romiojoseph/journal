import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../config/app_config.dart';
import '../../providers/database_providers.dart';
import '../../providers/font_provider.dart';
import '../../providers/follow_up_provider.dart';
import '../../providers/journal_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';

class FollowUpReplyBar extends ConsumerStatefulWidget {
  final String journalId;
  final VoidCallback? onNoteAdded;

  const FollowUpReplyBar({
    super.key,
    required this.journalId,
    this.onNoteAdded,
  });

  @override
  ConsumerState<FollowUpReplyBar> createState() => _FollowUpReplyBarState();
}

class _FollowUpReplyBarState extends ConsumerState<FollowUpReplyBar> {
  final TextEditingController _noteController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isExpanded = false;
  bool _isHovered = false;
  bool _isSubmitting = false;
  Timer? _draftTimer;

  @override
  void initState() {
    super.initState();
    _loadDraft();
    _startDraftTimer();
    _focusNode.addListener(_handleFocusChange);
    _noteController.addListener(_handleTextChange);
  }

  void _handleFocusChange() {
    if (_focusNode.hasFocus) {
      if (!_isExpanded) {
        setState(() => _isExpanded = true);
      }
      if (_noteController.selection.start < 0) {
        _noteController.selection = TextSelection.collapsed(
          offset: _noteController.text.length,
        );
      }
    } else {
      if (_noteController.text.trim().isEmpty && _isExpanded) {
        setState(() => _isExpanded = false);
      }
    }
  }

  void _handleTextChange() {
    setState(() {});
  }

  @override
  void dispose() {
    _draftTimer?.cancel();
    _focusNode.removeListener(_handleFocusChange);
    _noteController.removeListener(_handleTextChange);
    _focusNode.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadDraft() async {
    final settingsRepo = ref.read(settingsRepositoryProvider);
    final draft = await settingsRepo.getFollowUpDraft(widget.journalId);
    if (draft != null && draft.trim().isNotEmpty && mounted) {
      _noteController.text = draft;
      setState(() => _isExpanded = true);
    }
  }

  void _startDraftTimer() {
    _draftTimer = Timer.periodic(AppConfig.autosaveInterval, (_) async {
      final text = _noteController.text.trim();
      final settingsRepo = ref.read(settingsRepositoryProvider);
      if (text.isNotEmpty) {
        await settingsRepo.saveFollowUpDraft(widget.journalId, text);
      } else {
        await settingsRepo.deleteFollowUpDraft(widget.journalId);
      }
    });
  }

  Future<void> _handleSubmit() async {
    final text = _noteController.text.trim();
    if (text.isEmpty || _isSubmitting) return;

    setState(() => _isSubmitting = true);
    try {
      final repo = ref.read(followUpRepositoryProvider);
      await repo.createFollowUp(widget.journalId, text);

      _noteController.clear();
      final settingsRepo = ref.read(settingsRepositoryProvider);
      await settingsRepo.deleteFollowUpDraft(widget.journalId);

      ref
          .read(journalProvider.notifier)
          .updateFollowUpCount(widget.journalId, 1);
      ref.invalidate(followUpsForJournalProvider(widget.journalId));
      await ref.read(followUpsForJournalProvider(widget.journalId).future);

      if (mounted) {
        _focusNode.unfocus();
        setState(() {
          _isExpanded = false;
          _isSubmitting = false;
        });
        widget.onNoteAdded?.call();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Widget _buildSendButton({required bool hasText}) {
    final isEnabled = hasText && !_isSubmitting;
    return Material(
      color: isEnabled ? AppColors.primary9 : AppColors.neutral4,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isEnabled ? _handleSubmit : null,
        child: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          child: _isSubmitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppColors.neutral1,
                    ),
                  ),
                )
              : PhosphorIcon(
                  PhosphorIconsBold.arrowRight,
                  size: 18,
                  color: isEnabled ? AppColors.neutral1 : AppColors.neutral8,
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final writingFont = ref.watch(fontProvider);
    final hasText = _noteController.text.trim().isNotEmpty;
    final isFocused = _focusNode.hasFocus;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.enter, control: true):
            _handleSubmit,
        const SingleActivator(LogicalKeyboardKey.enter, meta: true):
            _handleSubmit,
      },
      child: MouseRegion(
        cursor: SystemMouseCursors.text,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: GestureDetector(
          onTap: () {
            if (!_isExpanded) {
              setState(() => _isExpanded = true);
            }
            _focusNode.requestFocus();
            if (_noteController.selection.start < 0) {
              _noteController.selection = TextSelection.collapsed(
                offset: _noteController.text.length,
              );
            }
          },
          child: AnimatedContainer(
            duration: AppConfig.animationNormal,
            curve: Curves.easeOutCubic,
            padding: _isExpanded
                ? const EdgeInsets.all(16)
                : const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: ShapeDecoration(
              color: isFocused
                  ? AppColors.neutral2
                  : (_isHovered ? AppColors.neutral3 : AppColors.neutral2),
              shape: ContinuousRectangleBorder(
                borderRadius: BorderRadius.circular(_isExpanded ? 48 : 24),
                side: BorderSide(
                  color: isFocused
                      ? AppColors.neutral6
                      : (_isHovered ? AppColors.neutral6 : AppColors.neutral5),
                  width: isFocused ? 3.0 : 1.5,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: _isExpanded
                      ? CrossAxisAlignment.start
                      : CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: TextField(
                        key: const ValueKey('follow_up_input_field'),
                        controller: _noteController,
                        focusNode: _focusNode,
                        showCursor: true,
                        cursorColor: AppColors.neutral12,
                        cursorWidth: 2.0,
                        maxLines: _isExpanded ? 16 : 1,
                        minLines: _isExpanded ? 5 : 1,
                        keyboardType: TextInputType.multiline,
                        textInputAction: TextInputAction.newline,
                        style: writingFont.getTextStyle(
                          textStyle: _isExpanded
                              ? AppTypography.subtitle.copyWith(
                                  color: AppColors.neutral12,
                                  height: 1.6,
                                )
                              : AppTypography.body.copyWith(
                                  color: AppColors.neutral12,
                                ),
                        ),
                        decoration: InputDecoration(
                          hintText: 'Anything else on your mind?...',
                          hintStyle: writingFont.getTextStyle(
                            textStyle: _isExpanded
                                ? AppTypography.subtitle.copyWith(
                                    color: AppColors.neutral8,
                                  )
                                : AppTypography.body.copyWith(
                                    color: AppColors.neutral8,
                                  ),
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          errorBorder: InputBorder.none,
                          focusedErrorBorder: InputBorder.none,
                          filled: false,
                          fillColor: Colors.transparent,
                          hoverColor: Colors.transparent,
                          contentPadding: _isExpanded
                              ? EdgeInsets.zero
                              : const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 6,
                                ),
                          isDense: true,
                        ),
                        onSubmitted: _isExpanded
                            ? null
                            : (_) => _handleSubmit(),
                      ),
                    ),
                    if (!_isExpanded) ...[
                      const SizedBox(width: AppSpacing.sm),
                      _buildSendButton(hasText: hasText),
                    ],
                  ],
                ),
                if (_isExpanded) ...[
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [_buildSendButton(hasText: hasText)],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
