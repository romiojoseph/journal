import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../providers/journal_provider.dart';
import '../../providers/tag_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../common/app_button.dart';
import '../../utils/app_date_format.dart';
import '../journal/tag_pill.dart';

class FilterModal extends ConsumerStatefulWidget {
  final JournalFilter currentFilter;
  final ValueChanged<JournalFilter> onApply;

  const FilterModal({
    super.key,
    required this.currentFilter,
    required this.onApply,
  });

  @override
  ConsumerState<FilterModal> createState() => _FilterModalState();
}

class _FilterModalState extends ConsumerState<FilterModal> {
  late List<String> _selectedMoods;
  late List<String> _selectedConnectors;
  DateTime? _startDate;
  DateTime? _endDate;
  late bool _bookmarkedOnly;
  late bool _hasFollowUps;
  late bool _hasQuotes;

  @override
  void initState() {
    super.initState();
    _selectedMoods = List.from(widget.currentFilter.selectedMoods);
    _selectedConnectors = List.from(widget.currentFilter.selectedConnectors);
    _startDate = widget.currentFilter.startDate;
    _endDate = widget.currentFilter.endDate;
    _bookmarkedOnly = widget.currentFilter.bookmarkedOnly;
    _hasFollowUps = widget.currentFilter.hasFollowUps;
    _hasQuotes = widget.currentFilter.hasQuotes;
  }

  void _toggleMood(String name) {
    setState(() {
      if (_selectedMoods.contains(name)) {
        _selectedMoods.remove(name);
      } else {
        _selectedMoods.add(name);
      }
    });
  }

  void _toggleConnector(String name) {
    setState(() {
      if (_selectedConnectors.contains(name)) {
        _selectedConnectors.remove(name);
      } else {
        _selectedConnectors.add(name);
      }
    });
  }

  Future<void> _selectDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: _startDate != null && _endDate != null
          ? DateTimeRange(start: _startDate!, end: _endDate!)
          : null,
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.primary9,
              onPrimary: AppColors.neutral1,
              surface: AppColors.neutral2,
              onSurface: AppColors.neutral12,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
    }
  }

  void _clearDates() {
    setState(() {
      _startDate = null;
      _endDate = null;
    });
  }

  void _clearAll() {
    setState(() {
      _selectedMoods.clear();
      _selectedConnectors.clear();
      _startDate = null;
      _endDate = null;
      _bookmarkedOnly = false;
      _hasFollowUps = false;
      _hasQuotes = false;
    });
  }

  void _apply() {
    final updated = widget.currentFilter.copyWith(
      selectedMoods: _selectedMoods,
      selectedConnectors: _selectedConnectors,
      startDate: _startDate,
      endDate: _endDate,
      bookmarkedOnly: _bookmarkedOnly,
      hasFollowUps: _hasFollowUps,
      hasQuotes: _hasQuotes,
      clearDates: _startDate == null && _endDate == null,
    );
    widget.onApply(updated);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final tagCollection = ref.watch(tagProvider).collection;

    return Dialog(
      backgroundColor: AppColors.neutral2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.neutral4),
      ),
      child: Container(
        width: 540,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        padding: AppSpacing.paddingXl,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Advanced Filters',
                  style: AppTypography.heading5.copyWith(color: AppColors.neutral12),
                ),
                AppButton(
                  icon: PhosphorIconsDuotone.x,
                  isIconOnly: true,
                  isCircle: true,
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.ghost,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),

            const Divider(color: AppColors.neutral4, height: AppSpacing.lg),

            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Bookmarked toggle
                    InkWell(
                      onTap: () => setState(() => _bookmarkedOnly = !_bookmarkedOnly),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: _bookmarkedOnly ? AppColors.moodHappy.withValues(alpha: 0.15) : AppColors.neutral3,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _bookmarkedOnly ? AppColors.moodHappy : AppColors.neutral5,
                          ),
                        ),
                        child: Row(
                          children: [
                            PhosphorIcon(
                              _bookmarkedOnly ? PhosphorIconsFill.bookmarkSimple : PhosphorIconsDuotone.bookmarkSimple,
                              size: 18,
                              color: _bookmarkedOnly ? AppColors.moodHappy : AppColors.neutral9,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              'Bookmarked entries only',
                              style: AppTypography.caption.copyWith(
                                color: _bookmarkedOnly ? AppColors.moodHappy : AppColors.neutral12,
                                fontWeight: _bookmarkedOnly ? FontWeight.w600 : FontWeight.normal,
                              ),
                            ),
                            const Spacer(),
                            Switch(
                              value: _bookmarkedOnly,
                              activeThumbColor: AppColors.moodHappy,
                              onChanged: (val) => setState(() => _bookmarkedOnly = val),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: AppSpacing.sm),

                    // Has Follow-ups toggle
                    InkWell(
                      onTap: () => setState(() => _hasFollowUps = !_hasFollowUps),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: _hasFollowUps ? AppColors.primary9.withValues(alpha: 0.15) : AppColors.neutral3,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _hasFollowUps ? AppColors.primary9 : AppColors.neutral5,
                          ),
                        ),
                        child: Row(
                          children: [
                            PhosphorIcon(
                              _hasFollowUps ? PhosphorIconsFill.chatCenteredDots : PhosphorIconsDuotone.chatCenteredDots,
                              size: 18,
                              color: _hasFollowUps ? AppColors.primary9 : AppColors.neutral9,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              'Has follow-ups',
                              style: AppTypography.caption.copyWith(
                                color: _hasFollowUps ? AppColors.primary9 : AppColors.neutral12,
                                fontWeight: _hasFollowUps ? FontWeight.w600 : FontWeight.normal,
                              ),
                            ),
                            const Spacer(),
                            Switch(
                              value: _hasFollowUps,
                              activeThumbColor: AppColors.primary9,
                              onChanged: (val) => setState(() => _hasFollowUps = val),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: AppSpacing.sm),

                    // Has Quotes toggle
                    InkWell(
                      onTap: () => setState(() => _hasQuotes = !_hasQuotes),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: _hasQuotes ? AppColors.connectorActivity.withValues(alpha: 0.15) : AppColors.neutral3,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _hasQuotes ? AppColors.connectorActivity : AppColors.neutral5,
                          ),
                        ),
                        child: Row(
                          children: [
                            PhosphorIcon(
                              _hasQuotes ? PhosphorIconsBold.repeat : PhosphorIconsDuotone.repeat,
                              size: 18,
                              color: _hasQuotes ? AppColors.connectorActivity : AppColors.neutral9,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              'Has quotes',
                              style: AppTypography.caption.copyWith(
                                color: _hasQuotes ? AppColors.connectorActivity : AppColors.neutral12,
                                fontWeight: _hasQuotes ? FontWeight.w600 : FontWeight.normal,
                              ),
                            ),
                            const Spacer(),
                            Switch(
                              value: _hasQuotes,
                              activeThumbColor: AppColors.connectorActivity,
                              onChanged: (val) => setState(() => _hasQuotes = val),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: AppSpacing.lg),

                    // Date range picker section
                    Text('Date Range', style: AppTypography.label.copyWith(color: AppColors.neutral11)),
                    const SizedBox(height: AppSpacing.xs),
                    InkWell(
                      onTap: _selectDateRange,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: AppColors.neutral3,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.neutral5),
                        ),
                        child: Row(
                          children: [
                            const PhosphorIcon(PhosphorIconsDuotone.calendar, size: 18, color: AppColors.primary9),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                _startDate != null && _endDate != null
                                    ? AppDateFormat.dateRangeWithYear(_startDate!, _endDate!)
                                    : 'Select a date range...',
                                style: AppTypography.caption.copyWith(
                                  color: _startDate != null ? AppColors.neutral12 : AppColors.neutral8,
                                ),
                              ),
                            ),
                            if (_startDate != null)
                              GestureDetector(
                                onTap: _clearDates,
                                child: const PhosphorIcon(PhosphorIconsDuotone.xCircle, size: 16, color: AppColors.neutral9),
                              ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: AppSpacing.lg),

                    // Moods section
                    Text('Moods', style: AppTypography.label.copyWith(color: AppColors.neutral11)),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: tagCollection.moods.map((category) {
                        final isSelected = _selectedMoods.contains(category.name);
                        return TagPill(
                          text: category.name,
                          color: isSelected ? AppColors.primary9 : AppColors.neutral9,
                          isSelected: isSelected,
                          onTap: () => _toggleMood(category.name),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: AppSpacing.lg),

                    // Connectors (Activities, People, Places)
                    Text('Activities', style: AppTypography.label.copyWith(color: AppColors.neutral11)),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: tagCollection.activities.map((t) {
                        final isSelected = _selectedConnectors.contains(t.name);
                        return TagPill(
                          text: t.name,
                          color: isSelected ? AppColors.connectorActivity : AppColors.neutral9,
                          isSelected: isSelected,
                          onTap: () => _toggleConnector(t.name),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: AppSpacing.md),

                    Text('People', style: AppTypography.label.copyWith(color: AppColors.neutral11)),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: tagCollection.people.map((t) {
                        final isSelected = _selectedConnectors.contains(t.name);
                        return TagPill(
                          text: t.name,
                          color: isSelected ? AppColors.connectorPeople : AppColors.neutral9,
                          isSelected: isSelected,
                          onTap: () => _toggleConnector(t.name),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: AppSpacing.md),

                    Text('Places', style: AppTypography.label.copyWith(color: AppColors.neutral11)),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: tagCollection.places.map((t) {
                        final isSelected = _selectedConnectors.contains(t.name);
                        return TagPill(
                          text: t.name,
                          color: isSelected ? AppColors.connectorPlaces : AppColors.neutral9,
                          isSelected: isSelected,
                          onTap: () => _toggleConnector(t.name),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: AppSpacing.lg),

            // Footer Actions
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AppButton(
                  label: 'Clear All',
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.ghost,
                  onPressed: _clearAll,
                ),
                AppButton(
                  label: 'Apply Filters',
                  size: AppButtonSize.medium,
                  variant: AppButtonVariant.primary,
                  onPressed: _apply,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
