import 'package:intl/intl.dart';

/// Centralized date and time formatting utilities.
class AppDateFormat {
  AppDateFormat._();

  static final DateFormat _detailedDateTimeFormat = DateFormat(
    'EEEE, MMMM d, y h:mm a',
  );
  static final DateFormat _compactDateTimeFormat = DateFormat(
    'MMM d, y h:mm a',
  );
  static final DateFormat _longDateTimeFormat = DateFormat('MMMM d, y h:mm a');
  static final DateFormat _shortDateFormat = DateFormat('MMM d');
  static final DateFormat _mediumDateFormat = DateFormat('MMM d, y');
  static final DateFormat _fullDateFormat = DateFormat('MMMM d, y');
  static final DateFormat _monthYearFormat = DateFormat.yMMMM();
  static final DateFormat _isoDateFormat = DateFormat('yyyy-MM-dd');
  static final DateFormat _weekdayDayMonthFormat = DateFormat('EEE, d MMM');
  static final DateFormat _weekdayDayMonthTimeFormat = DateFormat(
    'EEE, d MMM h:mm a',
  );
  static final DateFormat _timeWithSecondsFormat = DateFormat('HH:mm:ss');
  static final DateFormat _time12HourFormat = DateFormat('h:mm:ss a');
  static final DateFormat _timestampWithSecondsFormat = DateFormat(
    'MMM d, y, h:mm:ss a',
  );

  /// Example: "Monday, October 14, 2024 • 4:30 PM"
  static String detailedDateTime(DateTime dt) =>
      _detailedDateTimeFormat.format(dt);

  /// Example: "Oct 14, 2024 • 4:30 PM"
  static String compactDateTime(DateTime dt) =>
      _compactDateTimeFormat.format(dt);

  /// Example: "October 14, 2024 • 4:30 PM"
  static String longDateTime(DateTime dt) => _longDateTimeFormat.format(dt);

  /// Example: "Oct 14"
  static String shortDate(DateTime dt) => _shortDateFormat.format(dt);

  /// Example: "Oct 14, 2024"
  static String mediumDate(DateTime dt) => _mediumDateFormat.format(dt);

  /// Example: "October 14, 2024"
  static String fullDate(DateTime dt) => _fullDateFormat.format(dt);

  /// Example: "October 2024"
  static String monthYear(DateTime dt) => _monthYearFormat.format(dt);

  /// Example: "Thu, 24 Nov"
  static String weekdayDayMonth(DateTime dt) =>
      _weekdayDayMonthFormat.format(dt);

  /// Example: "Thu, 24 Nov 4:30 PM"
  static String weekdayDayMonthTime(DateTime dt) =>
      _weekdayDayMonthTimeFormat.format(dt);

  /// Example: "2024-10-14"
  static String isoDate(DateTime dt) => _isoDateFormat.format(dt);

  /// Example: "16:30:00"
  static String timeWithSeconds(DateTime dt) =>
      _timeWithSecondsFormat.format(dt);

  /// Example: "4:30:00 PM"
  static String time12Hour(DateTime dt) => _time12HourFormat.format(dt);

  /// Example: "Oct 14, 2024, 4:30:00 PM"
  static String timestampWithSeconds(DateTime dt) =>
      _timestampWithSecondsFormat.format(dt);

  /// Example: "Oct 14 - Oct 20"
  static String dateRange(DateTime start, DateTime end) =>
      '${_shortDateFormat.format(start)} - ${_shortDateFormat.format(end)}';

  /// Example: "Oct 14, 2024 - Oct 20, 2024"
  static String dateRangeWithYear(DateTime start, DateTime end) =>
      '${_mediumDateFormat.format(start)} - ${_mediumDateFormat.format(end)}';

  /// Example: "just now", "5m ago", "2h ago", "3d ago", "1mo ago", "1y ago"
  static String timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inDays > 365) return '${(diff.inDays / 365).floor()}y ago';
    if (diff.inDays > 30) return '${(diff.inDays / 30).floor()}mo ago';
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'just now';
  }
}
