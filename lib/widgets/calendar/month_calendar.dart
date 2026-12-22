import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../models/journal.dart';
import '../../models/letter.dart';
import '../../models/tag.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_radius.dart';
import '../../theme/app_typography.dart';
import '../../utils/app_date_format.dart';
import '../common/app_button.dart';

typedef CalendarDateRange = ({DateTime start, DateTime end});
typedef MoodHeatmapSquare = ({
  String label,
  Color color,
  int count,
  double intensity,
});

class MonthCalendar extends StatefulWidget {
  final DateTime month;
  final List<Journal> journals;
  final List<Letter> letters;
  final List<MoodCategory> moodCategories;
  final ValueChanged<DateTime> onMonthChanged;
  final ValueChanged<CalendarDateRange> onDateRangeSelected;

  const MonthCalendar({
    super.key,
    required this.month,
    required this.journals,
    required this.letters,
    this.moodCategories = const [],
    required this.onMonthChanged,
    required this.onDateRangeSelected,
  });

  @override
  State<MonthCalendar> createState() => _MonthCalendarState();
}

class _MonthCalendarState extends State<MonthCalendar> {
  DateTime? _rangeStart;
  DateTime? _hoveredDate;

  void _handleDateTap(DateTime date) {
    final selectedDate = DateTime(date.year, date.month, date.day);
    if (_rangeStart == null && HardwareKeyboard.instance.isShiftPressed) {
      setState(() {
        _rangeStart = selectedDate;
        _hoveredDate = selectedDate;
      });
      return;
    }

    final anchor = _rangeStart;
    setState(() {
      _rangeStart = null;
      _hoveredDate = null;
    });
    final start = anchor == null || selectedDate.isBefore(anchor)
        ? selectedDate
        : anchor;
    final end = anchor == null || selectedDate.isAfter(anchor)
        ? selectedDate
        : anchor;
    widget.onDateRangeSelected((start: start, end: end));
  }

  @override
  Widget build(BuildContext context) {
    final month = widget.month;
    final diaryCounts = _countByDay(
      widget.journals
          .where((journal) => journal.content.trim().isNotEmpty)
          .map((journal) => journal.createdAt),
    );
    final checkInCounts = _countByDay(
      widget.journals
          .where((journal) => journal.content.trim().isEmpty)
          .map((journal) => journal.createdAt),
    );
    final letterCounts = _countByDay(
      widget.letters.map((letter) => letter.createdAt),
    );
    final moodHeatmap = _buildMoodHeatmap(month);
    final firstOfMonth = DateTime(month.year, month.month);
    final dayOffset = firstOfMonth.weekday - DateTime.monday;
    final firstVisibleDay = firstOfMonth.subtract(Duration(days: dayOffset));
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final weekCount = (dayOffset + daysInMonth + 6) ~/ 7;
    final today = DateTime.now();

    return Column(
      children: [
        Row(
          children: [
            AppButton(
              icon: Icons.chevron_left,
              isIconOnly: true,
              isCircle: true,
              size: AppButtonSize.medium,
              variant: AppButtonVariant.ghost,
              tooltip: 'Previous month',
              onPressed: () =>
                  widget.onMonthChanged(DateTime(month.year, month.month - 1)),
            ),
            Expanded(
              child: Center(
                child: Text(
                  AppDateFormat.monthYear(month),
                  style: AppTypography.heading6.copyWith(
                    color: AppColors.neutral12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            AppButton(
              icon: Icons.chevron_right,
              isIconOnly: true,
              isCircle: true,
              size: AppButtonSize.medium,
              variant: AppButtonVariant.ghost,
              tooltip: 'Next month',
              onPressed: () =>
                  widget.onMonthChanged(DateTime(month.year, month.month + 1)),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            for (final weekday in [
              'Mon',
              'Tue',
              'Wed',
              'Thu',
              'Fri',
              'Sat',
              'Sun',
            ])
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      weekday,
                      style: AppTypography.body.copyWith(
                        color: AppColors.neutral10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        Expanded(
          child: MouseRegion(
            onExit: (_) {
              if (_hoveredDate != null) {
                setState(() => _hoveredDate = null);
              }
            },
            child: LayoutBuilder(
              builder: (context, constraints) {
                const spacing = 8.0;
                final itemWidth = (constraints.maxWidth - spacing * 6) / 7;
                final itemHeight =
                    (constraints.maxHeight - spacing * (weekCount - 1)) /
                    weekCount;
                final previewAnchor = _rangeStart;
                final previewHover = _hoveredDate;
                final previewStart =
                    previewAnchor != null && previewHover != null
                    ? (previewHover.isBefore(previewAnchor)
                          ? previewHover
                          : previewAnchor)
                    : null;
                final previewEnd = previewAnchor != null && previewHover != null
                    ? (previewHover.isAfter(previewAnchor)
                          ? previewHover
                          : previewAnchor)
                    : null;

                return GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    childAspectRatio: itemWidth / itemHeight,
                    crossAxisSpacing: spacing,
                    mainAxisSpacing: spacing,
                  ),
                  itemCount: weekCount * 7,
                  itemBuilder: (context, index) {
                    final date = firstVisibleDay.add(Duration(days: index));
                    final dayOnly = DateTime(date.year, date.month, date.day);
                    final key = _dayKey(date);
                    final isInRange =
                        previewStart != null &&
                        previewEnd != null &&
                        !dayOnly.isBefore(previewStart) &&
                        !dayOnly.isAfter(previewEnd);
                    return MouseRegion(
                      onEnter: (_) {
                        if (_rangeStart != null) {
                          setState(() => _hoveredDate = dayOnly);
                        }
                      },
                      child: CalendarDayCell(
                        date: date,
                        isInDisplayedMonth: date.month == month.month,
                        isToday: _sameDay(date, today),
                        isRangeStart: _sameDay(date, _rangeStart),
                        isRangeEnd: _sameDay(date, previewEnd),
                        isInRange: isInRange,
                        diaryCount: diaryCounts[key] ?? 0,
                        checkInCount: checkInCounts[key] ?? 0,
                        letterCount: letterCounts[key] ?? 0,
                        moodSquares: moodHeatmap[key] ?? _emptyMoodSquares(),
                        onTap: () => _handleDateTap(date),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Map<String, int> _countByDay(Iterable<DateTime> dates) {
    final counts = <String, int>{};
    for (final date in dates) {
      final key = _dayKey(date);
      counts[key] = (counts[key] ?? 0) + 1;
    }
    return counts;
  }

  Map<String, List<MoodHeatmapSquare>> _buildMoodHeatmap(DateTime month) {
    final categories = _resolvedCategories();
    final dayCounts = <String, List<int>>{};

    for (final journal in widget.journals) {
      if (journal.createdAt.year != month.year ||
          journal.createdAt.month != month.month) {
        continue;
      }
      final key = _dayKey(journal.createdAt);
      final counts = dayCounts.putIfAbsent(
        key,
        () => List<int>.filled(categories.length, 0),
      );
      for (final tag in journal.tags) {
        if (tag.type != 'mood') continue;
        final idx = _matchCategoryIndex(tag, categories);
        if (idx != -1) {
          counts[idx]++;
        }
      }
    }

    return dayCounts.map((key, counts) {
      var dayMax = 0;
      for (final c in counts) {
        if (c > dayMax) dayMax = c;
      }
      final squares = <MoodHeatmapSquare>[
        for (var i = 0; i < categories.length; i++)
          (
            label: categories[i].label,
            color: categories[i].color,
            count: counts[i],
            intensity: counts[i] == 0 || dayMax == 0
                ? 0.0
                : (counts[i] / dayMax).clamp(0.2, 1.0),
          ),
      ];
      return MapEntry(key, squares);
    });
  }

  List<MoodHeatmapSquare> _emptyMoodSquares() {
    return [
      for (final cat in _resolvedCategories())
        (label: cat.label, color: cat.color, count: 0, intensity: 0.0),
    ];
  }

  List<
    ({String label, Color color, Set<String> childIds, Set<String> childNames})
  >
  _resolvedCategories() {
    if (widget.moodCategories.isNotEmpty) {
      return widget.moodCategories.take(4).map((cat) {
        return (
          label: cat.name,
          color: _defaultMoodColor(cat.name),
          childIds: cat.childTags.map((t) => t.id).toSet(),
          childNames: cat.childTags.map((t) => t.name.toLowerCase()).toSet(),
        );
      }).toList();
    }
    return const [
      (
        label: 'Chill',
        color: AppColors.moodChill,
        childIds: {},
        childNames: {},
      ),
      (
        label: 'Happy',
        color: AppColors.moodHappy,
        childIds: {},
        childNames: {},
      ),
      (
        label: 'Stress',
        color: AppColors.moodStress,
        childIds: {},
        childNames: {},
      ),
      (
        label: 'Tired',
        color: AppColors.moodTired,
        childIds: {},
        childNames: {},
      ),
    ];
  }

  int _matchCategoryIndex(
    Tag tag,
    List<
      ({
        String label,
        Color color,
        Set<String> childIds,
        Set<String> childNames,
      })
    >
    categories,
  ) {
    final tagName = tag.name.toLowerCase();
    for (var i = 0; i < categories.length; i++) {
      final cat = categories[i];
      if (cat.label.toLowerCase() == tagName ||
          cat.childIds.contains(tag.id) ||
          cat.childNames.contains(tagName)) {
        return i;
      }
    }
    return -1;
  }

  Color _defaultMoodColor(String name) {
    switch (name.toLowerCase()) {
      case 'chill':
        return AppColors.moodChill;
      case 'happy':
        return AppColors.moodHappy;
      case 'stress':
        return AppColors.moodStress;
      case 'tired':
        return AppColors.moodTired;
      default:
        return AppColors.primary9;
    }
  }

  String _dayKey(DateTime date) => '${date.year}-${date.month}-${date.day}';

  bool _sameDay(DateTime first, DateTime? second) =>
      second != null &&
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;
}

class CalendarDayCell extends StatelessWidget {
  final DateTime date;
  final bool isInDisplayedMonth;
  final bool isToday;
  final bool isRangeStart;
  final bool isRangeEnd;
  final bool isInRange;
  final int diaryCount;
  final int checkInCount;
  final int letterCount;
  final List<MoodHeatmapSquare> moodSquares;
  final VoidCallback onTap;

  const CalendarDayCell({
    super.key,
    required this.date,
    required this.isInDisplayedMonth,
    required this.isToday,
    required this.isRangeStart,
    this.isRangeEnd = false,
    this.isInRange = false,
    required this.diaryCount,
    this.checkInCount = 0,
    required this.letterCount,
    this.moodSquares = const [],
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = isToday
        ? AppColors.neutral13
        : (isInDisplayedMonth ? AppColors.neutral11 : AppColors.neutral8);
    final isEndpoint = isRangeStart || isRangeEnd;

    return Material(
      color: isInRange ? AppColors.neutral5 : AppColors.neutral3,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: ShapeDecoration(
            shape: ContinuousRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.card),
              side: BorderSide(
                color: isEndpoint || isInRange || isToday
                    ? AppColors.neutral6
                    : AppColors.neutral5,
                width: isEndpoint ? 2 : (isToday ? 2 : 1),
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${date.day}',
                style: AppTypography.caption.copyWith(
                  color: textColor,
                  fontWeight: isToday ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
              if (diaryCount > 0 || checkInCount > 0 || letterCount > 0) ...[
                const SizedBox(height: AppSpacing.xs - AppSpacing.xxs),
                Wrap(
                  spacing: 3,
                  runSpacing: 3,
                  children: [
                    if (diaryCount > 0)
                      _CountPill(
                        label: 'Journal',
                        count: diaryCount,
                        color: AppColors.primary9,
                      ),
                    if (checkInCount > 0)
                      _CountPill(
                        label: 'Check-in',
                        count: checkInCount,
                        color: AppColors.neutral10,
                      ),
                    if (letterCount > 0)
                      _CountPill(
                        label: 'Letter',
                        count: letterCount,
                        color: AppColors.secondary7,
                      ),
                  ],
                ),
              ],
              if (moodSquares.isNotEmpty) ...[
                const Spacer(),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    for (var i = 0; i < moodSquares.length; i++) ...[
                      if (i > 0) const SizedBox(width: AppSpacing.xxs),
                      Tooltip(
                        message:
                            '${moodSquares[i].label}: ${moodSquares[i].count}',
                        child: Container(
                          width: moodSquares[i].intensity > 0
                              ? 8.0 + 6.0 * moodSquares[i].intensity
                              : 8.0,
                          height: moodSquares[i].intensity > 0
                              ? 8.0 + 6.0 * moodSquares[i].intensity
                              : 8.0,
                          decoration: BoxDecoration(
                            color: moodSquares[i].intensity > 0
                                ? moodSquares[i].color.withValues(
                                    alpha: moodSquares[i].intensity,
                                  )
                                : AppColors.neutral4,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CountPill extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _CountPill({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: double.infinity),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        '$label ($count)',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.tagline.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
