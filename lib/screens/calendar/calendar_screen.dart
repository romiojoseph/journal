import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../providers/journal_provider.dart';
import '../../providers/letter_provider.dart';
import '../../providers/tag_provider.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_typography.dart';
import '../../widgets/calendar/month_calendar.dart';
import '../../widgets/common/action_menu.dart';
import '../../widgets/common/app_button.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _displayedMonth = DateTime(
    DateTime.now().year,
    DateTime.now().month,
  );

  void _openDateRange(CalendarDateRange range) {
    ref
        .read(journalProvider.notifier)
        .setFilter(
          JournalFilter(
            tab: DiaryTab.diary,
            startDate: range.start,
            endDate: range.end,
          ),
        );
    context.go('/diary');
  }

  @override
  Widget build(BuildContext context) {
    final journalState = ref.watch(journalProvider);
    final letterState = ref.watch(letterProvider);
    final moodCategories = ref.watch(
      tagProvider.select((s) => s.collection.moods),
    );
    final errors = [
      if (journalState.error != null)
        "Couldn't load diary entries: ${journalState.error}",
      if (letterState.error != null)
        "Couldn't load letters: ${letterState.error}",
    ];

    final currentYear = DateTime.now().year;
    var minYear = currentYear - 5;
    for (final journal in journalState.allJournals) {
      if (journal.createdAt.year < minYear) {
        minYear = journal.createdAt.year;
      }
    }
    for (final letter in letterState.letters) {
      if (letter.createdAt.year < minYear) {
        minYear = letter.createdAt.year;
      }
    }
    if (_displayedMonth.year < minYear) {
      minYear = _displayedMonth.year;
    }
    final maxYear = _displayedMonth.year > currentYear
        ? _displayedMonth.year
        : currentYear;
    final years = [for (var year = maxYear; year >= minYear; year--) year];

    return Scaffold(
      backgroundColor: AppColors.neutral1,
      body: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Calendar',
                        style: AppTypography.heading3.copyWith(
                          color: AppColors.neutral12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Shift-click a start date, hover to preview, then click another date to filter the full range.',
                        style: AppTypography.body.copyWith(
                          color: AppColors.neutral10,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                AppButton(
                  label: 'View More insights',
                  size: AppButtonSize.medium,
                  variant: AppButtonVariant.ghost,
                  onPressed: () => context.push('/insights'),
                ),
                const SizedBox(width: AppSpacing.xs),
                ActionMenuButton(
                  tooltip: 'Select year',
                  items: [
                    for (final year in years)
                      ActionMenuItem(
                        label: '$year',
                        icon: year == _displayedMonth.year
                            ? PhosphorIconsRegular.check
                            : null,
                        iconColor: AppColors.primary9,
                        onTap: () {
                          setState(() {
                            _displayedMonth = DateTime(
                              year,
                              _displayedMonth.month,
                            );
                          });
                        },
                      ),
                  ],
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.neutral3,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: AppColors.neutral5),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${_displayedMonth.year}',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.neutral13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        const PhosphorIcon(
                          PhosphorIconsRegular.caretDown,
                          size: 16,
                          color: AppColors.neutral11,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: MonthCalendar(
                month: _displayedMonth,
                journals: journalState.allJournals,
                letters: letterState.letters,
                moodCategories: moodCategories,
                onMonthChanged: (month) {
                  setState(() => _displayedMonth = month);
                },
                onDateRangeSelected: _openDateRange,
              ),
            ),
            if (errors.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                errors.join('\n'),
                style: AppTypography.caption.copyWith(color: AppColors.danger),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
