import 'dart:async';
import 'package:material_ui/material_ui.dart' hide LoadingIndicator;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../config/app_config.dart';
import '../../providers/database_providers.dart';
import '../../providers/font_provider.dart';
import '../../providers/letter_provider.dart';
import '../../services/export_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../widgets/common/app_button.dart';
import '../../utils/app_date_format.dart';
import '../../utils/text_utils.dart';
import '../../widgets/common/app_dialog.dart';
import '../../widgets/common/app_toast.dart';
import '../../widgets/common/fire_delete_overlay.dart';
import '../../widgets/common/loading_indicator.dart';
import '../../widgets/letters/letter_markdown_text.dart';
import '../main_shell.dart';

class LetterEditorScreen extends ConsumerStatefulWidget {
  final String? letterId;

  const LetterEditorScreen({super.key, this.letterId});

  @override
  ConsumerState<LetterEditorScreen> createState() => _LetterEditorScreenState();
}

class _LetterEditorScreenState extends ConsumerState<LetterEditorScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _bodyController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _bodyFocusNode = FocusNode();
  bool _isLoading = true;
  bool _isSaving = false;
  bool _readOnly = false;
  bool _isDeleting = false;
  String? _saveStatus;
  Timer? _autoSaveTimer;
  String? _currentLetterId;
  late final FocusModeNotifier _focusModeNotifier;

  bool get isNewLetter => widget.letterId == null || widget.letterId == 'new';

  @override
  void initState() {
    super.initState();
    _focusModeNotifier = ref.read(focusModeProvider.notifier);
    _currentLetterId = isNewLetter ? null : widget.letterId;
    _loadLetter();
    _startAutoSave();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusModeNotifier.reset();
    });
    _autoSaveTimer?.cancel();
    _titleController.dispose();
    _bodyController.dispose();
    _scrollController.dispose();
    _bodyFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadLetter() async {
    if (!isNewLetter && _currentLetterId != null) {
      final repo = ref.read(letterRepositoryProvider);
      final existing = await repo.getLetterById(_currentLetterId!);
      if (existing != null && mounted) {
        _titleController.text = existing.title;
        _bodyController.text = existing.body;
      }
    }
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  void _startAutoSave() {
    _autoSaveTimer = Timer.periodic(AppConfig.autosaveInterval, (_) async {
      if (!mounted || _readOnly || _isSaving) return;
      final title = _titleController.text.trim();
      final body = _bodyController.text.trim();

      if (title.isNotEmpty || body.isNotEmpty) {
        await _save(silent: true);
      }
    });
  }

  Future<void> _save({bool silent = false}) async {
    final title = _titleController.text.trim();
    final body = _bodyController.text.trim();

    if (title.isEmpty && body.isEmpty) return;

    if (!silent) {
      setState(() => _isSaving = true);
    } else {
      setState(() => _saveStatus = 'saving');
    }

    final repo = ref.read(letterRepositoryProvider);

    try {
      if (_currentLetterId == null) {
        final created = await repo.createLetter(
          title: title.isNotEmpty ? title : 'Untitled Letter',
          body: body,
        );
        _currentLetterId = created.id;
      } else {
        await repo.updateLetter(
          _currentLetterId!,
          title: title.isNotEmpty ? title : 'Untitled Letter',
          body: body,
        );
      }

      ref.read(letterProvider.notifier).loadLetters();

      if (mounted) {
        setState(() {
          _isSaving = false;
          _saveStatus = 'saved';
        });

        if (!silent) {
          AppToast.show(
            context,
            message: 'Letter saved',
            type: ToastType.success,
          );
        }

        Future.delayed(AppConfig.savedIndicatorDuration, () {
          if (mounted && _saveStatus == 'saved') {
            setState(() => _saveStatus = null);
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _saveStatus = null;
        });
      }
    }
  }

  void _insertTimestamp() {
    final now = DateTime.now();
    final formatted = AppDateFormat.longDateTime(now);
    final stamp = '\n\n[$formatted]\n';

    final text = _bodyController.text;
    final selection = _bodyController.selection;
    if (selection.start >= 0 && selection.end >= 0) {
      final newText =
          selection.textBefore(text) + stamp + selection.textAfter(text);
      _bodyController.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(
          offset: selection.start + stamp.length,
        ),
      );
    } else {
      final newText = text.isEmpty ? '[$formatted]\n' : '$text$stamp';
      _bodyController.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: newText.length),
      );
    }
    setState(() {});
  }

  void _handleCopy() {
    final content = '${_titleController.text}\n\n${_bodyController.text}';
    Clipboard.setData(ClipboardData(text: content));
    AppToast.show(
      context,
      message: 'Letter copied to clipboard',
      type: ToastType.success,
    );
  }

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

  void _onDeleteComplete() async {
    if (_currentLetterId != null) {
      final repo = ref.read(letterRepositoryProvider);
      await repo.deleteLetter(_currentLetterId!);
      ref.read(letterProvider.notifier).loadLetters();
    }
    if (mounted) {
      context.go('/letters');
    }
  }

  List<String> _extractTimestamps() {
    final reg = RegExp(
      r'(?:\[([^\]]+, \d{4}(?: • | at |\s+)[^\]]+)\])|(?:### ([^\n]+, \d{4} at [^\n]+))',
    );
    final matches = reg.allMatches(_bodyController.text);
    return matches.map((m) => (m.group(1) ?? m.group(2))!.trim()).toList();
  }

  void _handleTimestampSelected(String ts) {
    final text = _bodyController.text;
    int index = text.indexOf('[$ts]');
    if (index == -1) {
      index = text.indexOf('### $ts');
    }
    if (index == -1) {
      index = text.indexOf(ts);
    }
    if (index == -1) return;

    if (!_readOnly) {
      _bodyFocusNode.requestFocus();
      _bodyController.selection = TextSelection.collapsed(offset: index);
    }

    if (!_scrollController.hasClients) return;

    final textBefore = text.substring(0, index);
    final writingFont = ref.read(fontProvider);
    final span = TextSpan(
      text: textBefore,
      style: writingFont.getTextStyle(
        textStyle: AppTypography.heading6.copyWith(height: 1.8),
      ),
    );
    final tp = TextPainter(text: span, textDirection: TextDirection.ltr);
    final viewportWidth = _scrollController.position.viewportDimension;
    final contentWidth = (viewportWidth < 720 ? viewportWidth - 48 : 720.0 - 48)
        .clamp(100.0, 720.0 - 48);
    tp.layout(maxWidth: contentWidth);

    final targetY = (40.0 + tp.height - 40.0).clamp(
      0.0,
      _scrollController.position.maxScrollExtent,
    );

    _scrollController.animateTo(
      targetY,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _handleExport() async {
    try {
      await _save(silent: true);
      final title = _titleController.text.trim().isNotEmpty
          ? _titleController.text.trim()
          : 'Untitled Letter';
      final content =
          '${_titleController.text.trim()}\n\n${_bodyController.text}';
      final slug = title
          .replaceAll(RegExp(r'[^a-z0-9]', caseSensitive: false), '-')
          .toLowerCase();
      final path = await ExportService.instance.saveTextFile(
        defaultFileName: '$slug.md',
        content: content,
      );
      if (mounted && path != null) {
        AppToast.show(
          context,
          message: 'Letter exported as Markdown',
          type: ToastType.success,
        );
      }
    } catch (e) {
      if (mounted) {
        AppToast.show(
          context,
          message: 'Export failed: $e',
          type: ToastType.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const LoadingIndicator(
        fullPage: true,
        message: 'Opening letter...',
      );
    }

    final writingFont = ref.watch(fontProvider);
    final isFocusMode = ref.watch(focusModeProvider);
    final text = _bodyController.text;
    final charCount = text.length;
    final wordCount = TextUtils.wordCount(text);
    final timestamps = _extractTimestamps();

    return Stack(
      children: [
        CallbackShortcuts(
          bindings: {
            SingleActivator(LogicalKeyboardKey.keyS, control: true): () {
              if (!_readOnly) _save(silent: false);
            },
            SingleActivator(LogicalKeyboardKey.keyS, meta: true): () {
              if (!_readOnly) _save(silent: false);
            },
            const SingleActivator(LogicalKeyboardKey.escape): () {
              if (isFocusMode) {
                ref.read(focusModeProvider.notifier).reset();
              } else if (_readOnly && mounted) {
                setState(() => _readOnly = false);
              }
            },
            const SingleActivator(LogicalKeyboardKey.f11): () =>
                ref.read(focusModeProvider.notifier).toggle(),
          },
          child: Focus(
            autofocus: true,
            child: Scaffold(
              backgroundColor: AppColors.neutral1,
              body: Column(
                children: [
                  // Header Top Bar
                  if (!isFocusMode)
                    Container(
                      height: 64,
                    padding: const EdgeInsets.symmetric(horizontal: 32),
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
                          onPressed: () async {
                            await _save(silent: true);
                            if (context.mounted) context.go('/letters');
                          },
                          tooltip: 'Back to Letters',
                        ),
                        const SizedBox(width: AppSpacing.sm),

                        // Title input
                        Expanded(
                          child: TextField(
                            controller: _titleController,
                            readOnly: _readOnly,
                            style: writingFont.getTextStyle(
                              textStyle: AppTypography.heading4.copyWith(
                                color: AppColors.neutral12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            decoration: InputDecoration(
                              hintText: 'Letter title...',
                              hintStyle: writingFont.getTextStyle(
                                textStyle: AppTypography.heading4.copyWith(
                                  color: AppColors.neutral8,
                                  fontWeight: FontWeight.w600,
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

                        const SizedBox(width: AppSpacing.md),

                        // Counts & Status
                        Text(
                          '$charCount chars  •  $wordCount words',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.neutral10,
                          ),
                        ),
                        if (_saveStatus != null) ...[
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            _saveStatus == 'saving'
                                ? '•  Saving...'
                                : '•  Saved',
                            style: AppTypography.caption.copyWith(
                              color: _saveStatus == 'saved'
                                  ? AppColors.primary9
                                  : AppColors.neutral9,
                            ),
                          ),
                        ],

                        const SizedBox(width: AppSpacing.md),

                        // Timestamp list popup
                        PopupMenuButton<String>(
                          icon: PhosphorIcon(
                            PhosphorIconsDuotone.calendar,
                            size: 18,
                            color: timestamps.isNotEmpty
                                ? AppColors.primary9
                                : AppColors.neutral10,
                          ),
                          tooltip: 'Timestamps in this letter',
                          color: AppColors.neutral2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: const BorderSide(color: AppColors.neutral3),
                          ),
                          onSelected: _handleTimestampSelected,
                          itemBuilder: (context) {
                            if (timestamps.isEmpty) {
                              return [
                                const PopupMenuItem(
                                  enabled: false,
                                  child: Text(
                                    'No timestamps inserted yet',
                                    style: TextStyle(color: AppColors.neutral8),
                                  ),
                                ),
                              ];
                            }
                            return timestamps
                                .map(
                                  (ts) => PopupMenuItem(
                                    value: ts,
                                    child: Text(
                                      ts,
                                      style: AppTypography.label.copyWith(
                                        color: AppColors.neutral11,
                                        fontWeight: FontWeight.normal,
                                      ),
                                    ),
                                  ),
                                )
                                .toList();
                          },
                        ),

                        // Read-only toggle
                        IconButton(
                          icon: PhosphorIcon(
                            _readOnly
                                ? PhosphorIconsFill.eyeSlash
                                : PhosphorIconsDuotone.eye,
                            size: 18,
                            color: _readOnly
                                ? AppColors.primary9
                                : AppColors.neutral10,
                          ),
                          tooltip: _readOnly
                              ? 'Exit read-only'
                              : 'Read-only mode',
                          onPressed: () =>
                              setState(() => _readOnly = !_readOnly),
                        ),

                        // Copy
                        IconButton(
                          icon: const PhosphorIcon(
                            PhosphorIconsDuotone.copy,
                            size: 18,
                            color: AppColors.neutral10,
                          ),
                          tooltip: 'Copy Plain Text',
                          onPressed: _handleCopy,
                        ),

                        // Export Markdown
                        IconButton(
                          icon: const PhosphorIcon(
                            PhosphorIconsDuotone.downloadSimple,
                            size: 18,
                            color: AppColors.neutral10,
                          ),
                          tooltip: 'Export as Markdown',
                          onPressed: _handleExport,
                        ),

                        // Delete
                        IconButton(
                          icon: const PhosphorIcon(
                            PhosphorIconsDuotone.trash,
                            size: 18,
                            color: AppColors.moodStress,
                          ),
                          tooltip: 'Delete Letter',
                          onPressed: _handleDelete,
                        ),
                      ],
                    ),
                  ),

                  // Main Body Editor
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return Scrollbar(
                          controller: _scrollController,
                          interactive: true,
                          child: SingleChildScrollView(
                            controller: _scrollController,
                            physics: const AlwaysScrollableScrollPhysics(),
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                if (!_readOnly) {
                                  _bodyFocusNode.requestFocus();
                                  _bodyController.selection =
                                      TextSelection.collapsed(
                                        offset: _bodyController.text.length,
                                      );
                                }
                              },
                              child: Container(
                                constraints: BoxConstraints(
                                  minHeight: constraints.maxHeight,
                                ),
                                alignment: Alignment.topCenter,
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 720,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                      vertical: 40,
                                    ),
                                    child: _readOnly
                                        ? LetterMarkdownText(
                                            text: _bodyController.text,
                                          )
                                        : TextField(
                                            controller: _bodyController,
                                            focusNode: _bodyFocusNode,
                                            readOnly: _readOnly,
                                            maxLines: null,
                                            scrollPhysics:
                                                const NeverScrollableScrollPhysics(),
                                            onChanged: (_) => setState(() {}),
                                            style: writingFont.getTextStyle(
                                              textStyle: AppTypography.heading6
                                                  .copyWith(
                                                    color: AppColors.neutral11,
                                                    height: 1.8,
                                                  ),
                                            ),
                                            decoration: InputDecoration(
                                              hintText:
                                                  'Start writing your letter...',
                                              hintStyle: writingFont
                                                  .getTextStyle(
                                                    textStyle: AppTypography
                                                        .heading6
                                                        .copyWith(
                                                          color: AppColors
                                                              .neutral8,
                                                          height: 1.8,
                                                        ),
                                                  ),
                                              border: InputBorder.none,
                                              enabledBorder: InputBorder.none,
                                              focusedBorder: InputBorder.none,
                                              disabledBorder: InputBorder.none,
                                              errorBorder: InputBorder.none,
                                              focusedErrorBorder:
                                                  InputBorder.none,
                                              contentPadding: EdgeInsets.zero,
                                              filled: false,
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // Floating Action Bar at Bottom
                  if (!_readOnly && !isFocusMode)
                    Container(
                      margin: const EdgeInsets.only(bottom: 24),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.neutral2,
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(color: AppColors.neutral4, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.6),
                            blurRadius: 24,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Timestamp insert
                          AppButton(
                            label: 'Timestamp',
                            icon: PhosphorIconsDuotone.clock,
                            size: AppButtonSize.small,
                            variant: AppButtonVariant.ghost,
                            onPressed: _insertTimestamp,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Container(
                            height: 16,
                            width: 2,
                            color: AppColors.neutral8,
                          ),
                          const SizedBox(width: AppSpacing.xs),

                          // Save button
                          AppButton(
                            label: 'Save',
                            icon: PhosphorIconsFill.floppyDisk,
                            size: AppButtonSize.small,
                            variant: AppButtonVariant.outline,
                            onPressed: () => _save(silent: false),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (_isDeleting) FireDeleteOverlay(onComplete: _onDeleteComplete),
      ],
    );
  }
}
