/// Aggregated statistics powering the Insights screen.
///
/// Mirrors the payload shape of the original app's `/api/stats` endpoint,
/// with mood taxonomy derived dynamically from the live tags table rather
/// than hardcoded category names.
class JournalStats {
  final int totalJournals;
  final DateTime? firstDate;
  final DateTime? lastDate;

  /// Parent-mood-name -> entry-tag count.
  final Map<String, int> moodCounts;

  /// Parent-mood-name -> hex color (from the live taxonomy).
  final Map<String, String> moodColors;

  /// Parent moods with their emotion children and per-child usage counts.
  final List<MoodNode> moodTree;

  /// Connector tag usage counts by category type ('activity'/'people'/'place').
  final Map<String, Map<String, int>> connectorCounts;

  /// Every tag with its usage count (treemap).
  final List<TagCount> allTagCounts;

  /// Date ('YYYY-MM-DD') -> parent-mood-name -> count (trend chart).
  final Map<String, Map<String, int>> dailyMoodCounts;

  /// Date -> day aggregate (heatmap).
  final Map<String, DayStat> calendarData;

  /// Top connectors across all categories (radar).
  final List<TagCount> topConnectors;

  /// Category ('activities'/'people'/'places') -> stacked mood correlation rows.
  final Map<String, List<ConnectorMoodRow>> connectorMoodStacked;

  /// Mood distribution across time-of-day / day-of-week bins.
  final List<TimeBin> timeOfDayData;
  final List<TimeBin> dayOfWeekData;

  /// Top recurring mood-pair connections with their dominant connectors.
  final List<MoodPairConnection> moodConnections;

  const JournalStats({
    this.totalJournals = 0,
    this.firstDate,
    this.lastDate,
    this.moodCounts = const {},
    this.moodColors = const {},
    this.moodTree = const [],
    this.connectorCounts = const {},
    this.allTagCounts = const [],
    this.dailyMoodCounts = const {},
    this.calendarData = const {},
    this.topConnectors = const [],
    this.connectorMoodStacked = const {},
    this.timeOfDayData = const [],
    this.dayOfWeekData = const [],
    this.moodConnections = const [],
  });

  bool get isEmpty => totalJournals == 0;

  /// All years present in the calendar data, ascending.
  List<int> get calendarYears {
    final years = <int>{};
    for (final key in calendarData.keys) {
      final y = int.tryParse(key.split('-')[0]);
      if (y != null) years.add(y);
    }
    final list = years.toList()..sort();
    return list;
  }
}

class DayStat {
  final String date;
  final int count;
  final String dominantMood;

  /// Hex color of the dominant parent mood, resolved at aggregation time.
  final String? dominantMoodColorHex;

  const DayStat({
    required this.date,
    required this.count,
    required this.dominantMood,
    this.dominantMoodColorHex,
  });
}

class MoodNode {
  final String name;
  final String? colorHex;
  final List<MoodChild> children;

  const MoodNode({required this.name, this.colorHex, this.children = const []});

  int get total => children.fold(0, (sum, c) => sum + c.value);
}

class MoodChild {
  final String name;
  final int value;

  const MoodChild({required this.name, required this.value});
}

class TagCount {
  final String name;
  final String type;
  final int count;

  const TagCount({required this.name, required this.type, required this.count});
}

class ConnectorMoodRow {
  final String tag;

  /// Parent-mood-name -> correlated entry count.
  final Map<String, int> moods;
  final int total;

  const ConnectorMoodRow({required this.tag, required this.moods, required this.total});
}

class TimeBin {
  final String label;
  final Map<String, int> moods;

  const TimeBin({required this.label, required this.moods});
}

class MoodPairConnection {
  final String source;
  final String target;
  final int count;
  final List<String> topConnectors;

  const MoodPairConnection({
    required this.source,
    required this.target,
    required this.count,
    required this.topConnectors,
  });
}
