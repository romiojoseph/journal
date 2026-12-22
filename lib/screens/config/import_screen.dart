import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart' hide LoadingIndicator;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../providers/journal_provider.dart';
import '../../providers/tag_provider.dart';
import '../../services/how_we_feel_import_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_toast.dart';
import '../../widgets/common/loading_indicator.dart';

class ImportScreen extends ConsumerStatefulWidget {
  const ImportScreen({super.key});

  @override
  ConsumerState<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends ConsumerState<ImportScreen> {
  final TextEditingController _dataController = TextEditingController();
  final HowWeFeelImportService _importService = HowWeFeelImportService();

  HvfImportSummary? _summary;
  final Map<String, String> _customMoodMappings = {};
  final Map<String, String> _newMoodCategoryMappings = {}; // rawMood -> tagId
  bool _isAnalyzing = false;
  bool _isImporting = false;
  String? _selectedFileName;
  int? _selectedFileSize;

  @override
  void dispose() {
    _dataController.dispose();
    super.dispose();
  }

  Future<void> _handlePickFile() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv', 'tsv', 'txt'],
      );

      if (result.isEmpty) return;

      final file = result.first;
      String? content;
      int fileSize = 0;

      final filePath = file.path;
      if (filePath != null) {
        final ioFile = File(filePath);
        content = await ioFile.readAsString(encoding: utf8);
        fileSize = await ioFile.length();
      } else {
        final bytes = await file.readAsBytes();
        content = utf8.decode(bytes);
        fileSize = (await file.length()) ?? bytes.length;
      }

      if (content.trim().isEmpty) {
        if (mounted) {
          AppToast.show(
            context,
            message: 'Selected file is empty',
            type: ToastType.error,
          );
        }
        return;
      }

      setState(() {
        _selectedFileName = file.name;
        _selectedFileSize = fileSize;
        _dataController.text = content!;
      });

      await _handleAnalyze();
    } catch (e) {
      if (mounted) {
        AppToast.show(
          context,
          message: 'Failed to read file: $e',
          type: ToastType.error,
        );
      }
    }
  }

  void _clearSelectedFile() {
    setState(() {
      _selectedFileName = null;
      _selectedFileSize = null;
      _dataController.clear();
      _summary = null;
    });
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _handleAnalyze() async {
    final text = _dataController.text.trim();
    if (text.isEmpty) {
      AppToast.show(
        context,
        message: 'Please select or paste CSV/TSV data first',
        type: ToastType.error,
      );
      return;
    }

    setState(() => _isAnalyzing = true);
    try {
      final summary = await _importService.analyzeTsv(text);
      _customMoodMappings.clear();

      // Pre-fill auto-matched
      for (final m in summary.matchedMoods) {
        _customMoodMappings[m['raw']!] = m['tagId']!;
      }

      setState(() {
        _summary = summary;
        _isAnalyzing = false;
      });

      if (mounted) {
        AppToast.show(
          context,
          message:
              'Found ${summary.validRows} valid entries (${summary.skippedDuplicates} duplicates skipped)',
          type: ToastType.success,
        );
      }
    } catch (e) {
      setState(() => _isAnalyzing = false);
      if (mounted) {
        AppToast.show(
          context,
          message: 'Analysis failed: $e',
          type: ToastType.error,
        );
      }
    }
  }

  Future<void> _handleExecuteImport() async {
    if (_summary == null || _summary!.parsedRows.isEmpty) return;

    setState(() => _isImporting = true);
    try {
      final count = await _importService.executeImport(
        parsedRows: _summary!.parsedRows,
        moodMappings: _customMoodMappings,
        newMoodCategoryMappings: _newMoodCategoryMappings,
      );

      await ref.read(tagProvider.notifier).loadTags();
      await ref.read(journalProvider.notifier).loadJournals();

      setState(() {
        _isImporting = false;
        _summary = null;
        _selectedFileName = null;
        _selectedFileSize = null;
        _customMoodMappings.clear();
        _newMoodCategoryMappings.clear();
        _dataController.clear();
      });

      if (mounted) {
        AppToast.show(
          context,
          message: 'Successfully imported $count journal entries!',
          type: ToastType.success,
        );
      }
    } catch (e) {
      setState(() => _isImporting = false);
      if (mounted) {
        AppToast.show(
          context,
          message: 'Import failed: $e',
          type: ToastType.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tagState = ref.watch(tagProvider);
    final allEmotions =
        tagState.collection.moods.expand((m) => m.childTags).toList()
          ..sort((a, b) => a.name.compareTo(b.name));

    return SingleChildScrollView(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Import Data',
              style: AppTypography.heading6.copyWith(
                color: AppColors.neutral11,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Import your check-ins and journal entries from the "How We Feel" app',
              style: AppTypography.caption.copyWith(color: AppColors.neutral10),
            ),
            const SizedBox(height: AppSpacing.lg),

            // File Selection Card
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Select How We Feel export',
                      style: AppTypography.body.copyWith(
                        color: AppColors.neutral11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Export your check-ins from the How We Feel app settings, then select the file here:',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.neutral10,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // File Picker Dropzone / Card
                InkWell(
                  onTap: _isAnalyzing ? null : _handlePickFile,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 28,
                    ),
                    decoration: ShapeDecoration(
                      color: AppColors.neutral4,
                      shape: ContinuousRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                        side: BorderSide(
                          color: _selectedFileName != null
                              ? AppColors.neutral4
                              : AppColors.neutral5,
                          width: 1.5,
                        ),
                      ),
                    ),
                    child: _selectedFileName != null
                        ? Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: AppColors.primary9.withValues(
                                    alpha: 0.15,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Center(
                                  child: PhosphorIcon(
                                    PhosphorIconsFill.fileCsv,
                                    size: 26,
                                    color: AppColors.primary9,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _selectedFileName!,
                                      style: AppTypography.body.copyWith(
                                        color: AppColors.neutral12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: AppSpacing.xxs),
                                    Text(
                                      _selectedFileSize != null
                                          ? _formatFileSize(_selectedFileSize!)
                                          : '',
                                      style: AppTypography.caption.copyWith(
                                        color: AppColors.neutral10,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              AppButton(
                                label: 'Change',
                                icon: PhosphorIconsDuotone.arrowsClockwise,
                                size: AppButtonSize.small,
                                variant: AppButtonVariant.outline,
                                onPressed: _isAnalyzing
                                    ? null
                                    : _handlePickFile,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              AppButton(
                                icon: PhosphorIconsDuotone.x,
                                isIconOnly: true,
                                isCircle: true,
                                size: AppButtonSize.small,
                                variant: AppButtonVariant.ghost,
                                tooltip: 'Remove file',
                                onPressed: _isAnalyzing
                                    ? null
                                    : _clearSelectedFile,
                              ),
                            ],
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  color: AppColors.primary9.withValues(
                                    alpha: 0.12,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: const Center(
                                  child: PhosphorIcon(
                                    PhosphorIconsDuotone.fileArrowUp,
                                    size: 26,
                                    color: AppColors.primary9,
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                'Choose CSV File',
                                style: AppTypography.body.copyWith(
                                  color: AppColors.neutral12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xxs),
                              Text(
                                'Click to select file from your computer',
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.neutral10,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),

                if (_isAnalyzing) ...[
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary9,
                        ),
                      ),
                      SizedBox(width: AppSpacing.xs + AppSpacing.xxxs),
                      Text(
                        'Analyzing file and matching moods...',
                        style: AppTypography.label.copyWith(
                          color: AppColors.neutral11,
                          fontWeight: FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),

            if (_isImporting) ...[
              const SizedBox(height: AppSpacing.xl),
              const LoadingIndicator(
                message:
                    'Importing entries, mapping tags, and scoring mood sentences...',
              ),
            ],

            if (_summary != null && !_isImporting) ...[
              const SizedBox(height: AppSpacing.xxxl),

              // Summary Breakdown
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Analysis Results',
                    style: AppTypography.heading6.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.neutral11,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      _StatChip(
                        label: 'Total Rows',
                        value: '${_summary!.totalRows}',
                        color: AppColors.neutral12,
                      ),
                      const SizedBox(width: AppSpacing.xl),
                      _StatChip(
                        label: 'Valid Entries',
                        value: '${_summary!.validRows}',
                        color: AppColors.primary9,
                      ),
                      const SizedBox(width: AppSpacing.xl),
                      _StatChip(
                        label: 'Skipped Duplicates',
                        value: '${_summary!.skippedDuplicates}',
                        color: AppColors.neutral10,
                      ),
                      if (_summary!.skippedInvalidDate > 0) ...[
                        const SizedBox(width: AppSpacing.xl),
                        _StatChip(
                          label: 'Invalid Date',
                          value: '${_summary!.skippedInvalidDate}',
                          color: AppColors.danger,
                        ),
                      ],
                    ],
                  ),

                  const Divider(
                    color: AppColors.neutral4,
                    height: AppSpacing.xl,
                  ),

                  // Matched Moods
                  Text(
                    'Auto-matched Moods (${_summary!.matchedMoods.length}):',
                    style: AppTypography.body.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.neutral12,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: _summary!.matchedMoods.map((m) {
                      return Chip(
                        backgroundColor: AppColors.neutral5,
                        side: const BorderSide(color: AppColors.neutral5),
                        label: Text(
                          '${m['raw']} → ${m['tagName']} (${m['parent']})',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.neutral11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      );
                    }).toList(),
                  ),

                  // Unmatched Moods Mapping
                  if (_summary!.unmatchedMoods.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Unmatched Moods (${_summary!.unmatchedMoods.length}) — assign to a mood category or existing tag:',
                            style: AppTypography.body.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary9,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        AppButton(
                          label: 'Copy AI Prompt',
                          icon: PhosphorIconsDuotone.sparkle,
                          size: AppButtonSize.small,
                          variant: AppButtonVariant.outline,
                          onPressed: () {
                            final moodsList = _summary!.unmatchedMoods.join(
                              ', ',
                            );
                            final prompt =
                                'Categorize each of these emotions into exactly one of: Chill, Happy, Stress, Tired.\n'
                                'Return ONLY valid JSON mapping emotion -> category, e.g. {"Emotion": "Chill"}.\n\n'
                                'Emotions: $moodsList';
                            Clipboard.setData(ClipboardData(text: prompt));
                            AppToast.show(
                              context,
                              message:
                                  'AI categorization prompt copied to clipboard',
                              type: ToastType.success,
                            );
                          },
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        AppButton(
                          label: 'Paste AI JSON',
                          icon: PhosphorIconsDuotone.clipboardText,
                          size: AppButtonSize.small,
                          variant: AppButtonVariant.outline,
                          onPressed: () async {
                            final data = await Clipboard.getData(
                              Clipboard.kTextPlain,
                            );
                            final raw = data?.text?.trim() ?? '';
                            if (raw.isEmpty) return;
                            try {
                              final cleaned = raw
                                  .replaceAll(RegExp(r'^```(?:json)?\s*'), '')
                                  .replaceAll(RegExp(r'\s*```$'), '')
                                  .trim();
                              final decoded =
                                  jsonDecode(cleaned) as Map<String, dynamic>;
                              int applied = 0;
                              setState(() {
                                for (final entry in decoded.entries) {
                                  final catName = entry.value
                                      .toString()
                                      .toLowerCase()
                                      .trim();
                                  final matchCat = tagState.collection.moods
                                      .where(
                                        (c) => c.name.toLowerCase() == catName,
                                      );
                                  if (matchCat.isNotEmpty &&
                                      _summary!.unmatchedMoods.contains(
                                        entry.key,
                                      )) {
                                    _customMoodMappings.remove(entry.key);
                                    _newMoodCategoryMappings[entry.key] =
                                        matchCat.first.id;
                                    applied++;
                                  }
                                }
                              });
                              if (context.mounted) {
                                AppToast.show(
                                  context,
                                  message:
                                      'Assigned $applied moods from AI JSON',
                                  type: ToastType.success,
                                );
                              }
                            } catch (_) {
                              if (context.mounted) {
                                AppToast.show(
                                  context,
                                  message:
                                      'Could not parse JSON from clipboard',
                                  type: ToastType.error,
                                );
                              }
                            }
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ..._summary!.unmatchedMoods.map((rawMood) {
                      final currentTag = _customMoodMappings[rawMood];
                      final currentCat = _newMoodCategoryMappings[rawMood];
                      final String? dropdownValue = currentCat != null
                          ? 'cat:$currentCat'
                          : (currentTag != null ? 'tag:$currentTag' : null);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 140,
                              child: Text(
                                rawMood,
                                style: AppTypography.label.copyWith(
                                  color: AppColors.neutral12,
                                ),
                              ),
                            ),
                            const PhosphorIcon(
                              PhosphorIconsDuotone.arrowRight,
                              size: 16,
                              color: AppColors.neutral8,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: dropdownValue,
                                isDense: true,
                                decoration: const InputDecoration(
                                  hintText:
                                      'Select mood category, tag, or ignore',
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                ),
                                items: [
                                  const DropdownMenuItem(
                                    value: null,
                                    child: Text('Ignore / Skip'),
                                  ),
                                  ...tagState.collection.moods.map((cat) {
                                    return DropdownMenuItem(
                                      value: 'cat:${cat.id}',
                                      child: Text('Create under ${cat.name}'),
                                    );
                                  }),
                                  ...allEmotions.map((e) {
                                    return DropdownMenuItem(
                                      value: 'tag:${e.id}',
                                      child: Text('Map to ${e.name}'),
                                    );
                                  }),
                                ],
                                onChanged: (selected) {
                                  setState(() {
                                    _customMoodMappings.remove(rawMood);
                                    _newMoodCategoryMappings.remove(rawMood);
                                    if (selected != null) {
                                      if (selected.startsWith('cat:')) {
                                        _newMoodCategoryMappings[rawMood] =
                                            selected.substring(4);
                                      } else if (selected.startsWith('tag:')) {
                                        _customMoodMappings[rawMood] = selected
                                            .substring(4);
                                      }
                                    }
                                  });
                                },
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],

                  const SizedBox(height: AppSpacing.xl),

                  // Execute Button
                  AppButton(
                    label: 'Import ${_summary!.validRows} Entries into Diary',
                    size: AppButtonSize.large,
                    variant: AppButtonVariant.primary,
                    onPressed: _handleExecuteImport,
                  ),

                  const SizedBox(height: AppSpacing.xxxl),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label: ',
          style: AppTypography.body.copyWith(color: AppColors.neutral10),
        ),
        Text(
          value,
          style: AppTypography.body.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
