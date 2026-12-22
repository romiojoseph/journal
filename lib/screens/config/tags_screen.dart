import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../models/tag.dart';
import '../../providers/database_providers.dart';
import '../../providers/tag_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../utils/color_utils.dart';
import '../../utils/type_ahead_helper.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_dialog.dart';
import '../../widgets/common/app_text_field.dart';
import '../../widgets/common/app_toast.dart';
import '../../widgets/journal/tag_pill.dart';

class TagsScreen extends ConsumerStatefulWidget {
  const TagsScreen({super.key});

  @override
  ConsumerState<TagsScreen> createState() => _TagsScreenState();
}

class _TagsScreenState extends ConsumerState<TagsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final Map<String, TextEditingController> _controllersByType = {
    'mood': TextEditingController(),
    'activity': TextEditingController(),
    'people': TextEditingController(),
    'place': TextEditingController(),
  };
  final Map<String, FocusNode> _focusNodesByType = {
    'mood': FocusNode(),
    'activity': FocusNode(),
    'people': FocusNode(),
    'place': FocusNode(),
  };
  final FocusNode _screenFocusNode = FocusNode();
  String? _selectedParentMoodId;
  late final TypeAheadHelper _typeAhead = TypeAheadHelper(
    onChanged: () {
      if (mounted) setState(() {});
    },
  );

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _typeAhead.dispose();
    _tabController.dispose();
    for (final c in _controllersByType.values) {
      c.dispose();
    }
    for (final f in _focusNodesByType.values) {
      f.dispose();
    }
    _screenFocusNode.dispose();
    super.dispose();
  }

  Color _parseMoodColor(String? colorStr) =>
      ColorUtils.parseHex(colorStr, fallback: AppColors.primary9);

  Future<void> _handleAddSimpleTag(String type) async {
    final controller = _controllersByType[type]!;
    final name = controller.text.trim();
    if (name.isEmpty) return;

    final created = await ref
        .read(tagProvider.notifier)
        .createTag(name: name, type: type);
    if (!mounted) return;
    if (created != null) {
      controller.clear();
      AppToast.show(context, message: 'Tag added', type: ToastType.success);
    } else {
      AppToast.show(
        context,
        message: ref.read(tagProvider).error ?? 'Could not add tag',
        type: ToastType.error,
      );
    }
  }

  Future<void> _handleAddChildMood(String parentMoodId) async {
    final controller = _controllersByType['mood']!;
    final name = controller.text.trim();
    if (name.isEmpty) return;

    final created = await ref
        .read(tagProvider.notifier)
        .createTag(name: name, type: 'mood', parentMoodId: parentMoodId);
    if (!mounted) return;
    if (created != null) {
      controller.clear();
      AppToast.show(
        context,
        message: 'Mood tag added',
        type: ToastType.success,
      );
    } else {
      AppToast.show(
        context,
        message: ref.read(tagProvider).error ?? 'Could not add mood tag',
        type: ToastType.error,
      );
    }
  }

  void _handleDeleteTag(Tag tag) async {
    final confirm = await AppDialog.showConfirm(
      context: context,
      title: 'Delete Tag?',
      message:
          'Are you sure you want to delete "${tag.name}"? It will be removed from all associated entries.',
      confirmLabel: 'Delete',
      isDanger: true,
    );

    if (confirm) {
      ref.read(tagProvider.notifier).deleteTag(tag.id);
    }
  }

  void _handleRenameTag(Tag tag) {
    final controller = TextEditingController(text: tag.name);
    AppDialog.showCustom(
      context: context,
      title: 'Rename Tag',
      content: AppTextField(
        controller: controller,
        autofocus: true,
        size: AppTextFieldSize.medium,
        hintText: 'Tag Name',
      ),
      actions: [
        TextButton(
          onPressed: () {
            if (Navigator.of(context, rootNavigator: true).canPop()) {
              Navigator.of(context, rootNavigator: true).pop();
            }
          },
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () async {
            final newName = controller.text.trim();
            if (newName.isNotEmpty && newName != tag.name) {
              if (Navigator.of(context, rootNavigator: true).canPop()) {
                Navigator.of(context, rootNavigator: true).pop();
              }
              final updated = await ref
                  .read(tagProvider.notifier)
                  .updateTag(tag.copyWith(name: newName));
              if (mounted) {
                if (updated) {
                  AppToast.show(
                    context,
                    message: 'Tag renamed to "$newName"',
                    type: ToastType.success,
                  );
                } else {
                  AppToast.show(
                    context,
                    message:
                        ref.read(tagProvider).error ?? 'Could not rename tag',
                    type: ToastType.error,
                  );
                }
              }
            }
          },
          child: const Text('Save'),
        ),
      ],
    );
  }

  Future<void> _handleMoveTag(
    Tag tag,
    MoodCategory currentParent,
    List<MoodCategory> allParents,
  ) async {
    final otherParents = allParents
        .where((p) => p.id != currentParent.id)
        .toList();
    if (otherParents.isEmpty) return;

    String targetParentId = otherParents.first.id;
    final tagRepo = ref.read(tagRepositoryProvider);
    final count = await tagRepo.countJournalsWithTag(tag.id);

    if (!mounted) return;

    AppDialog.showCustom(
      context: context,
      title: 'Move "${tag.name}" to Category',
      content: StatefulBuilder(
        builder: (ctx, setDialogState) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Move this emotion from ${currentParent.name} to another mood group.',
                style: AppTypography.body.copyWith(color: AppColors.neutral11),
              ),
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: AppSpacing.paddingSm,
                decoration: BoxDecoration(
                  color: AppColors.neutral3,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '📊 Affects $count journal entries linked to this emotion.',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.primary9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                initialValue: targetParentId,
                decoration: const InputDecoration(
                  labelText: 'Target Mood Category',
                ),
                items: otherParents.map((p) {
                  return DropdownMenuItem(
                    value: p.id,
                    child: Text(
                      p.name,
                      style: TextStyle(color: _parseMoodColor(p.color)),
                    ),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) {
                    setDialogState(() => targetParentId = val);
                  }
                },
              ),
            ],
          );
        },
      ),
      actions: [
        TextButton(
          onPressed: () {
            if (Navigator.of(context, rootNavigator: true).canPop()) {
              Navigator.of(context, rootNavigator: true).pop();
            }
          },
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.primary9),
          onPressed: () async {
            if (Navigator.of(context, rootNavigator: true).canPop()) {
              Navigator.of(context, rootNavigator: true).pop();
            }
            await ref
                .read(tagProvider.notifier)
                .moveEmotionTag(tag.id, targetParentId);
            if (mounted) {
              AppToast.show(
                context,
                message: 'Moved "${tag.name}"',
                type: ToastType.success,
              );
            }
          },
          child: const Text('Move Emotion'),
        ),
      ],
    );
  }

  Future<void> _handleMergeTag(Tag tag, List<MoodCategory> allParents) async {
    final allEmotions =
        allParents
            .expand((p) => p.childTags)
            .where((t) => t.id != tag.id)
            .toList()
          ..sort((a, b) => a.name.compareTo(b.name));

    if (allEmotions.isEmpty) {
      AppToast.show(
        context,
        message: 'No other emotion tags available to merge into',
        type: ToastType.info,
      );
      return;
    }

    String targetTagId = allEmotions.first.id;
    final tagRepo = ref.read(tagRepositoryProvider);
    Map<String, int> preview = await tagRepo.getMergePreview(
      tag.id,
      targetTagId,
    );

    if (!mounted) return;

    AppDialog.showCustom(
      context: context,
      title: 'Merge "${tag.name}" into...',
      content: StatefulBuilder(
        builder: (ctx, setDialogState) {
          final target = allEmotions.firstWhere((t) => t.id == targetTagId);

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Merge "${tag.name}" into another emotion tag. All associated journals will be re-linked, and "${tag.name}" will be deleted.',
                style: AppTypography.body.copyWith(color: AppColors.neutral11),
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                initialValue: targetTagId,
                decoration: const InputDecoration(
                  labelText: 'Target Emotion Tag',
                ),
                items: allEmotions.map((t) {
                  return DropdownMenuItem(value: t.id, child: Text(t.name));
                }).toList(),
                onChanged: (val) async {
                  if (val != null) {
                    final newPrev = await tagRepo.getMergePreview(tag.id, val);
                    setDialogState(() {
                      targetTagId = val;
                      preview = newPrev;
                    });
                  }
                },
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: AppSpacing.paddingMd,
                decoration: BoxDecoration(
                  color: AppColors.neutral3,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.neutral4),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Merge Preview:',
                      style: AppTypography.caption.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.neutral12,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '• "${tag.name}" current journals: ${preview['sourceLinks']}',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.neutral11,
                      ),
                    ),
                    Text(
                      '• "${target.name}" current journals: ${preview['targetLinks']}',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.neutral11,
                      ),
                    ),
                    Text(
                      '• Overlapping journals: ${preview['overlap']}',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.neutral11,
                      ),
                    ),
                    Text(
                      '• Total journals after merge: ${preview['totalAfter']}',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.primary9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      actions: [
        TextButton(
          onPressed: () {
            if (Navigator.of(context, rootNavigator: true).canPop()) {
              Navigator.of(context, rootNavigator: true).pop();
            }
          },
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
          onPressed: () async {
            if (Navigator.of(context, rootNavigator: true).canPop()) {
              Navigator.of(context, rootNavigator: true).pop();
            }
            await ref
                .read(tagProvider.notifier)
                .mergeEmotionTags(tag.id, targetTagId);
            if (mounted) {
              AppToast.show(
                context,
                message: 'Merged tags successfully',
                type: ToastType.success,
              );
            }
          },
          child: const Text('Merge & Delete Source'),
        ),
      ],
    );
  }

  void _showTagContextMenu(
    Tag tag,
    MoodCategory currentParent,
    List<MoodCategory> allParents,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.neutral2,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: AppSpacing.paddingMd,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Text(
                  'Tag: ${tag.name}',
                  style: AppTypography.heading6.copyWith(
                    color: AppColors.neutral12,
                  ),
                ),
              ),
              const Divider(color: AppColors.neutral4),
              ListTile(
                leading: const PhosphorIcon(
                  PhosphorIconsDuotone.pencilSimple,
                  size: 20,
                  color: AppColors.neutral11,
                ),
                title: const Text('Rename Tag'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _handleRenameTag(tag);
                },
              ),
              ListTile(
                leading: const PhosphorIcon(
                  PhosphorIconsDuotone.arrowsLeftRight,
                  size: 20,
                  color: AppColors.primary9,
                ),
                title: const Text('Move to Another Mood Category'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _handleMoveTag(tag, currentParent, allParents);
                },
              ),
              ListTile(
                leading: const PhosphorIcon(
                  PhosphorIconsDuotone.gitMerge,
                  size: 20,
                  color: AppColors.primary9,
                ),
                title: const Text('Merge into Another Tag...'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _handleMergeTag(tag, allParents);
                },
              ),
              ListTile(
                leading: const PhosphorIcon(
                  PhosphorIconsDuotone.trash,
                  size: 20,
                  color: AppColors.danger,
                ),
                title: const Text(
                  'Delete Tag',
                  style: TextStyle(color: AppColors.danger),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _handleDeleteTag(tag);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tagState = ref.watch(tagProvider);
    final collection = tagState.collection;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => _screenFocusNode.requestFocus(),
      child: Focus(
        focusNode: _screenFocusNode,
        autofocus: true,
        onKeyEvent: (_, event) => _typeAhead.handleKeyEvent(
          event,
          ignoreWhen: _focusNodesByType.values.any((f) => f.hasFocus),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tag Manager',
              style: AppTypography.heading6.copyWith(
                color: AppColors.neutral11,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Customize moods, activities, people, and places tags (Click tags to rename, move, or merge)',
              style: AppTypography.caption.copyWith(color: AppColors.neutral10),
            ),
            const SizedBox(height: AppSpacing.xl),

            // Tabs
            TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              padding: EdgeInsets.zero,
              indicatorColor: AppColors.primary9,
              labelColor: AppColors.primary9,
              unselectedLabelColor: AppColors.neutral10,
              tabs: [
                Tab(
                  text:
                      'Moods (${collection.moods.fold<int>(0, (sum, m) => sum + m.childTags.length)})',
                ),
                Tab(text: 'Activities (${collection.activities.length})'),
                Tab(text: 'People (${collection.people.length})'),
                Tab(text: 'Places (${collection.places.length})'),
              ],
            ),

            const SizedBox(height: AppSpacing.xl),

            // Tab Views
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // Moods Tab
                  _buildMoodsTab(collection),

                  // Activities Tab
                  _buildSimpleTagTab(
                    tags: collection.activities,
                    type: 'activity',
                    color: AppColors.activity,
                    placeholder: 'Add new activity tag...',
                  ),

                  // People Tab
                  _buildSimpleTagTab(
                    tags: collection.people,
                    type: 'people',
                    color: AppColors.people,
                    placeholder: 'Add new person tag...',
                  ),

                  // Places Tab
                  _buildSimpleTagTab(
                    tags: collection.places,
                    type: 'place',
                    color: AppColors.places,
                    placeholder: 'Add new place tag...',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMoodsTab(TagCollection collection) {
    final parentMoods = collection.moods;
    if (parentMoods.isEmpty) {
      return Center(
        child: Text(
          'No mood categories found',
          style: AppTypography.body.copyWith(color: AppColors.neutral10),
        ),
      );
    }

    // Default select first parent if not set
    final selectedParent = parentMoods.firstWhere(
      (m) => m.id == _selectedParentMoodId,
      orElse: () => parentMoods.first,
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left Column: Parent Moods list
        Container(
          width: 240,
          padding: AppSpacing.paddingMd,
          decoration: ShapeDecoration(
            color: AppColors.neutral3,
            shape: ContinuousRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: const BorderSide(color: AppColors.neutral3, width: 1),
            ),
          ),
          child: ListView.separated(
            itemCount: parentMoods.length,
            separatorBuilder: (_, _) =>
                const Divider(color: AppColors.neutral3, height: 8),
            itemBuilder: (context, index) {
              final mood = parentMoods[index];
              final isSelected = selectedParent.id == mood.id;
              final color = _parseMoodColor(mood.color);

              return Material(
                color: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  selected: isSelected,
                  selectedTileColor: AppColors.neutral5,
                  shape: ContinuousRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                  leading: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  title: Text(
                    mood.name,
                    style: AppTypography.body.copyWith(
                      color: isSelected
                          ? AppColors.neutral12
                          : AppColors.neutral10,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),
                  trailing: Text(
                    '${mood.childTags.length}',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.neutral9,
                    ),
                  ),
                  onTap: () {
                    setState(() {
                      _selectedParentMoodId = mood.id;
                    });
                  },
                ),
              );
            },
          ),
        ),

        const SizedBox(width: AppSpacing.lg),

        // Right Column: Child emotion tags
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: ShapeDecoration(
              color: AppColors.neutral1,
              shape: ContinuousRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: const BorderSide(color: AppColors.neutral5, width: 1),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      selectedParent.name,
                      style: AppTypography.heading6.copyWith(
                        color: _parseMoodColor(selectedParent.color),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                if (selectedParent.description != null) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    selectedParent.description!,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.neutral10,
                    ),
                  ),
                ],
                const Divider(color: AppColors.neutral3, height: 32),

                // Add child tag input
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        controller: _controllersByType['mood'],
                        focusNode: _focusNodesByType['mood'],
                        size: AppTextFieldSize.medium,
                        hintText:
                            'Add emotion tag to ${selectedParent.name}...',
                        onSubmitted: (_) =>
                            _handleAddChildMood(selectedParent.id),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    AppButton(
                      label: 'Add',
                      size: AppButtonSize.medium,
                      variant: AppButtonVariant.primary,
                      onPressed: () => _handleAddChildMood(selectedParent.id),
                    ),
                  ],
                ),

                const SizedBox(height: AppSpacing.xl),

                // Tags list
                Expanded(
                  child: SingleChildScrollView(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: selectedParent.childTags.map((tag) {
                        return InkWell(
                          onTap: () => _showTagContextMenu(
                            tag,
                            selectedParent,
                            parentMoods,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          child: TagPill(
                            text: tag.name,
                            color: _parseMoodColor(selectedParent.color),
                            isHighlighted: _typeAhead.matches(tag.name),
                            isSelected: true,
                            onRemove: () => _handleDeleteTag(tag),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSimpleTagTab({
    required List<Tag> tags,
    required String type,
    required Color color,
    required String placeholder,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.neutral1,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.neutral3, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Add tag input
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  controller: _controllersByType[type],
                  focusNode: _focusNodesByType[type],
                  size: AppTextFieldSize.medium,
                  hintText: placeholder,
                  onSubmitted: (_) => _handleAddSimpleTag(type),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppButton(
                label: 'Add',
                size: AppButtonSize.medium,
                variant: AppButtonVariant.primary,
                onPressed: () => _handleAddSimpleTag(type),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.xl),

          Expanded(
            child: SingleChildScrollView(
              child: Wrap(
                spacing: 8,
                runSpacing: AppSpacing.xs,
                children: tags.map((tag) {
                  return InkWell(
                    onTap: () => _handleRenameTag(tag),
                    borderRadius: BorderRadius.circular(20),
                    child: TagPill(
                      text: tag.name,
                      color: color,
                      isSelected: true,
                      isHighlighted: _typeAhead.matches(tag.name),
                      onRemove: () => _handleDeleteTag(tag),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
