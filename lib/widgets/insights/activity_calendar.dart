import 'package:material_ui/material_ui.dart';
import '../../models/stats.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../utils/app_date_format.dart';
import '../../utils/color_utils.dart';

/// GitHub-style yearly heatmap with year tabs and a Frequency ↔ Daily Mood
/// view toggle, mirroring the original app's calendar card.
class ActivityCalendar extends StatefulWidget {
  final Map<String, DayStat> data;

  const ActivityCalendar({super.key, required this.data});

  @override
  State<ActivityCalendar> createState() => _ActivityCalendarState();
}

class _ActivityCalendarState extends State<ActivityCalendar> {
  static const _cellSize = 12.0;

  bool _moodView = false;
  late int _selectedYear;
  List<int> years = [];

  @override
  void initState() {
    super.initState();
    _initYears();
  }

  void _initYears() {
    years = widget.data.keys
        .map((k) => int.tryParse(k.split('-')[0]))
        .whereType<int>()
        .toList()
      ..sort();
    final current = DateTime.now().year;
    if (!years.contains(current)) years.add(current);
    _selectedYear = years.contains(current) ? current : years.last;
  }

  Color _parseColor(String? hex) =>
      ColorUtils.parseHex(hex, fallback: AppColors.neutral4);

  List<List<DateTime?>> _buildWeeks(int year) {
    final startDate = DateTime(year, 1, 1);
    final endDate = DateTime(year, 12, 31);

    final List<List<DateTime?>> weeks = [];
    List<DateTime?> currentWeek = List.filled(7, null);

    int startWeekday = startDate.weekday % 7; // 0 for Sunday
    DateTime current = startDate;

    int daySlot = startWeekday;
    while (current.isBefore(endDate.add(const Duration(days: 1)))) {
      currentWeek[daySlot] = current;
      daySlot++;
      if (daySlot == 7) {
        weeks.add(currentWeek);
        currentWeek = List.filled(7, null);
        daySlot = 0;
      }
      current = current.add(const Duration(days: 1));
    }
    if (currentWeek.any((d) => d != null)) {
      weeks.add(currentWeek);
    }
    return weeks;
  }

  @override
  Widget build(BuildContext context) {
    final weeks = _buildWeeks(_selectedYear);

    return Container(
      padding: AppSpacing.paddingLg,
      decoration: BoxDecoration(
        color: AppColors.neutral2,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.neutral4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Entries & Check-ins ($_selectedYear)',
                  style: AppTypography.heading6.copyWith(
                    color: AppColors.neutral12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              // View toggle: Frequency ↔ Daily Mood
              Text(
                'Frequency',
                style: AppTypography.caption.copyWith(
                  color: !_moodView ? AppColors.primary9 : AppColors.neutral9,
                  fontWeight: !_moodView ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              Switch(
                value: _moodView,
                activeThumbColor: AppColors.primary9,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onChanged: (v) => setState(() => _moodView = v),
              ),
              Text(
                'Daily Mood',
                style: AppTypography.caption.copyWith(
                  color: _moodView ? AppColors.primary9 : AppColors.neutral9,
                  fontWeight: _moodView ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
          Text(
            'Daily journal check-ins throughout the year',
            style: AppTypography.caption.copyWith(color: AppColors.neutral9),
          ),
          const SizedBox(height: AppSpacing.sm),

          // Year tabs
          if (years.length > 1)
            Wrap(
              spacing: AppSpacing.xs,
              children: [
                for (final y in years.reversed)
                  InkWell(
                    onTap: () => setState(() => _selectedYear = y),
                    borderRadius: BorderRadius.circular(4),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                      decoration: BoxDecoration(
                        color: y == _selectedYear
                            ? AppColors.primary9.withValues(alpha: 0.15)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: y == _selectedYear ? AppColors.primary9 : AppColors.neutral5,
                        ),
                      ),
                      child: Text(
                        '$y',
                        style: AppTypography.label.copyWith(
                          color:
                              y == _selectedYear ? AppColors.primary9 : AppColors.neutral10,
                          fontWeight: y == _selectedYear ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ),
                  ),
              ],
            ),

          const SizedBox(height: AppSpacing.sm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.xs, top: 2),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _DayLabel('S'),
                      _DayLabel('M'),
                      _DayLabel('T'),
                      _DayLabel('W'),
                      _DayLabel('T'),
                      _DayLabel('F'),
                      _DayLabel('S'),
                    ],
                  ),
                ),
                Row(
                  children: weeks.map((week) {
                    return Column(
                      children: week.map((day) {
                        if (day == null) {
                          return const SizedBox(width: _cellSize, height: _cellSize);
                        }

                        final dateKey = AppDateFormat.isoDate(day);
                        final stat = widget.data[dateKey];
                        final hasEntry = stat != null && stat.count > 0;

                        Color cellColor = AppColors.neutral4;
                        if (hasEntry) {
                          if (_moodView && stat.dominantMoodColorHex != null) {
                            cellColor = _parseColor(stat.dominantMoodColorHex);
                          } else {
                            cellColor = AppColors.primary9.withValues(
                              alpha: (0.35 + (stat.count * 0.2)).clamp(0.35, 1.0),
                            );
                          }
                        }

                        final dateDisplay = AppDateFormat.mediumDate(day);
                        final tooltipText = hasEntry
                            ? '$dateDisplay: ${stat.count} entries'
                                '${stat.dominantMood.isNotEmpty ? ' (${stat.dominantMood})' : ''}'
                            : '$dateDisplay: No entries';

                        return Tooltip(
                          message: tooltipText,
                          child: Container(
                            width: _cellSize - 1.5,
                            height: _cellSize - 1.5,
                            margin: const EdgeInsets.all(1.5),
                            decoration: BoxDecoration(
                              color: cellColor,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DayLabel extends StatelessWidget {
  final String label;
  const _DayLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 15,
      alignment: Alignment.center,
      child: Text(
        label,
        style: AppTypography.tagline.copyWith(
          color: AppColors.neutral8,
        ),
      ),
    );
  }
}
