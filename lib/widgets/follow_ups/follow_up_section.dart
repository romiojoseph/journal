import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../models/follow_up.dart';
import '../../providers/database_providers.dart';
import '../../providers/font_provider.dart';
import '../../providers/follow_up_provider.dart';
import '../../providers/journal_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../utils/app_date_format.dart';
import '../common/app_dialog.dart';
import '../common/app_toast.dart';
import '../common/fire_delete_overlay.dart';

class FollowUpSection extends ConsumerStatefulWidget {
  final String journalId;

  const FollowUpSection({super.key, required this.journalId});

  @override
  ConsumerState<FollowUpSection> createState() => _FollowUpSectionState();
}

class _FollowUpSectionState extends ConsumerState<FollowUpSection> {
  final TextEditingController _editController = TextEditingController();
  String? _editingId;
  String? _deletingId;

  @override
  void dispose() {
    _editController.dispose();
    super.dispose();
  }

  void _startEdit(FollowUp fu) {
    setState(() {
      _editingId = fu.id;
      _editController.text = fu.content;
    });
  }

  void _cancelEdit() {
    setState(() {
      _editingId = null;
      _editController.clear();
    });
  }

  Future<void> _saveEdit(String id) async {
    final text = _editController.text.trim();
    if (text.isEmpty) return;

    final repo = ref.read(followUpRepositoryProvider);
    await repo.updateFollowUp(id, text);

    _cancelEdit();
    ref.invalidate(followUpsForJournalProvider(widget.journalId));
  }

  void _handleDelete(String id) async {
    final confirm = await AppDialog.showConfirm(
      context: context,
      title: 'Burn Follow-up?',
      message: 'Are you sure you want to permanently burn this follow-up note?',
      confirmLabel: 'Burn it',
      isDanger: true,
    );

    if (confirm) {
      setState(() => _deletingId = id);
    }
  }

  void _onDeleteComplete(String id) async {
    final repo = ref.read(followUpRepositoryProvider);
    await repo.deleteFollowUp(id);
    setState(() => _deletingId = null);
    ref
        .read(journalProvider.notifier)
        .updateFollowUpCount(widget.journalId, -1);
    ref.invalidate(followUpsForJournalProvider(widget.journalId));
  }

  void _copyContent(String text) {
    Clipboard.setData(ClipboardData(text: text));
    AppToast.show(
      context,
      message: 'Copied to clipboard',
      type: ToastType.success,
    );
  }

  void _quoteFollowUp(String id) {
    context.push('/new?quoteFollowUpId=$id');
  }

  @override
  Widget build(BuildContext context) {
    final followUpsAsync = ref.watch(
      followUpsForJournalProvider(widget.journalId),
    );
    final writingFont = ref.watch(fontProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        followUpsAsync.when(
          skipLoadingOnReload: true,
          data: (followUps) {
            if (followUps.isEmpty) return const SizedBox.shrink();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.only(bottom: 12),
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: AppColors.neutral4, width: 5),
                    ),
                  ),
                  child: Row(
                    children: [
                      const PhosphorIcon(
                        PhosphorIconsDuotone.pencil,
                        size: 20,
                        color: AppColors.neutral11,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          'Continued thoughts...',
                          style: AppTypography.subtitle.copyWith(
                            color: AppColors.neutral11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                ...followUps.map((fu) {
                  return _FollowUpItem(
                    key: ValueKey(fu.id),
                    fu: fu,
                    writingFont: writingFont,
                    isEditing: _editingId == fu.id,
                    isDeleting: _deletingId == fu.id,
                    editController: _editController,
                    onCancelEdit: _cancelEdit,
                    onSaveEdit: _saveEdit,
                    onStartEdit: () => _startEdit(fu),
                    onDelete: () => _handleDelete(fu.id),
                    onCopy: _copyContent,
                    onQuote: _quoteFollowUp,
                    onDeleteComplete: () => _onDeleteComplete(fu.id),
                  );
                }),
              ],
            );
          },
          loading: () => const SizedBox.shrink(),
          error: (err, _) => Text(
            'Error loading follow-ups: $err',
            style: const TextStyle(color: AppColors.moodStress),
          ),
        ),
      ],
    );
  }
}

class _FollowUpItem extends StatefulWidget {
  final FollowUp fu;
  final AppFontFamily writingFont;
  final bool isEditing;
  final bool isDeleting;
  final TextEditingController editController;
  final VoidCallback onCancelEdit;
  final ValueChanged<String> onSaveEdit;
  final VoidCallback onStartEdit;
  final VoidCallback onDelete;
  final ValueChanged<String> onCopy;
  final ValueChanged<String> onQuote;
  final VoidCallback onDeleteComplete;

  const _FollowUpItem({
    super.key,
    required this.fu,
    required this.writingFont,
    required this.isEditing,
    required this.isDeleting,
    required this.editController,
    required this.onCancelEdit,
    required this.onSaveEdit,
    required this.onStartEdit,
    required this.onDelete,
    required this.onCopy,
    required this.onQuote,
    required this.onDeleteComplete,
  });

  @override
  State<_FollowUpItem> createState() => _FollowUpItemState();
}

class _FollowUpItemState extends State<_FollowUpItem> {
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    widget.editController.addListener(_onEditTextChanged);
  }

  void _onEditTextChanged() {
    if (mounted && widget.isEditing) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    widget.editController.removeListener(_onEditTextChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fu = widget.fu;
    final hasEditText = widget.editController.text.trim().isNotEmpty;

    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: widget.isEditing
              ? Align(
                  alignment: Alignment.centerRight,
                  child: CallbackShortcuts(
                    bindings: {
                      const SingleActivator(
                        LogicalKeyboardKey.enter,
                        control: true,
                      ): () =>
                          widget.onSaveEdit(fu.id),
                      const SingleActivator(
                        LogicalKeyboardKey.enter,
                        meta: true,
                      ): () =>
                          widget.onSaveEdit(fu.id),
                    },
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 580),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.neutral2,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.neutral6,
                          width: 3.0,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            controller: widget.editController,
                            autofocus: true,
                            showCursor: true,
                            cursorColor: AppColors.neutral12,
                            cursorWidth: 2.0,
                            maxLines: null,
                            minLines: 5,
                            style: widget.writingFont.getTextStyle(
                              textStyle: AppTypography.subtitle.copyWith(
                                color: AppColors.neutral12,
                                height: 1.6,
                              ),
                            ),
                            decoration: InputDecoration(
                              hintText: 'Edit your follow-up thought...',
                              hintStyle: widget.writingFont.getTextStyle(
                                textStyle: AppTypography.subtitle.copyWith(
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
                              contentPadding: EdgeInsets.zero,
                              isDense: true,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              MouseRegion(
                                cursor: SystemMouseCursors.click,
                                child: GestureDetector(
                                  onTap: widget.onCancelEdit,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    child: Text(
                                      'Cancel',
                                      style: AppTypography.label.copyWith(
                                        color: AppColors.neutral9,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Material(
                                color: hasEditText
                                    ? AppColors.primary9
                                    : AppColors.neutral4,
                                shape: const CircleBorder(),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: hasEditText
                                      ? () => widget.onSaveEdit(fu.id)
                                      : null,
                                  child: Container(
                                    width: 36,
                                    height: 36,
                                    alignment: Alignment.center,
                                    child: PhosphorIcon(
                                      PhosphorIconsBold.check,
                                      size: 18,
                                      color: hasEditText
                                          ? AppColors.neutral1
                                          : AppColors.neutral8,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : MouseRegion(
                  onEnter: (_) => setState(() => _isHovered = true),
                  onExit: (_) => setState(() => _isHovered = false),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // iMessage Sender Bubble
                      Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 580),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 24,
                          ),
                          decoration: ShapeDecoration(
                            color: AppColors.neutral5,
                            shape: const ContinuousRectangleBorder(
                              borderRadius: BorderRadius.only(
                                topLeft: Radius.circular(40),
                                topRight: Radius.circular(40),
                                bottomLeft: Radius.circular(40),
                                bottomRight: Radius.circular(12),
                              ),
                            ),
                          ),
                          child: Text(
                            fu.content,
                            style: widget.writingFont.getTextStyle(
                              textStyle: AppTypography.subtitle.copyWith(
                                color: AppColors.neutral11,
                                height: 1.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs - AppSpacing.xxs),
                      // Metadata & Actions row (Fixed 28px height to eliminate any layout shift on hover)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12, right: 4),
                        child: SizedBox(
                          height: 28,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              if (_isHovered) ...[
                                _FollowUpActionButton(
                                  icon: PhosphorIconsDuotone.copy,
                                  label: 'Copy',
                                  onTap: () => widget.onCopy(fu.content),
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                _FollowUpActionButton(
                                  icon: PhosphorIconsDuotone.repeat,
                                  label: 'Quote',
                                  onTap: () => widget.onQuote(fu.id),
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                _FollowUpActionButton(
                                  icon: PhosphorIconsDuotone.pencilSimple,
                                  label: 'Edit',
                                  onTap: widget.onStartEdit,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                _FollowUpActionButton(
                                  icon: PhosphorIconsDuotone.trash,
                                  label: 'Delete',
                                  color: AppColors.moodStress,
                                  onTap: widget.onDelete,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                              ],
                              Text(
                                AppDateFormat.compactDateTime(fu.createdAt),
                                style: AppTypography.tagline.copyWith(
                                  color: AppColors.neutral9.withValues(
                                    alpha: 0.9,
                                  ),
                                ),
                              ),
                              if (fu.updatedAt.isAfter(
                                fu.createdAt.add(const Duration(minutes: 1)),
                              )) ...[
                                const SizedBox(width: AppSpacing.xs),
                                Text(
                                  '(Edited)',
                                  style: AppTypography.label.copyWith(
                                    color: AppColors.neutral8,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
        if (widget.isDeleting)
          FireDeleteOverlay(onComplete: widget.onDeleteComplete),
      ],
    );
  }
}

class _FollowUpActionButton extends StatefulWidget {
  final Object icon;
  final String label;
  final Color? color;
  final VoidCallback onTap;

  const _FollowUpActionButton({
    required this.icon,
    required this.label,
    this.color,
    required this.onTap,
  });

  @override
  State<_FollowUpActionButton> createState() => _FollowUpActionButtonState();
}

class _FollowUpActionButtonState extends State<_FollowUpActionButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = widget.color ?? AppColors.neutral10;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          height: 28,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _isHovered
                ? (widget.color != null
                      ? widget.color!.withValues(alpha: 0.12)
                      : AppColors.neutral3)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PhosphorIcon(
                widget.icon,
                size: 14,
                color: _isHovered
                    ? (widget.color ?? AppColors.neutral12)
                    : effectiveColor,
              ),
              const SizedBox(width: AppSpacing.xxs),
              Text(
                widget.label,
                style: AppTypography.label.copyWith(
                  color: _isHovered
                      ? (widget.color ?? AppColors.neutral12)
                      : effectiveColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
