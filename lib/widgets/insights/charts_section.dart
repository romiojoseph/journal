import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../models/stats.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import '../../utils/app_date_format.dart';
import '../../utils/color_utils.dart';

/// All analytical charts for the Insights screen, replacing the original
/// app's Nivo-based panels.
class ChartsSection extends StatefulWidget {
  final JournalStats stats;

  const ChartsSection({super.key, required this.stats});

  @override
  State<ChartsSection> createState() => _ChartsSectionState();
}

class _ChartsSectionState extends State<ChartsSection> {
  Color _parse(String? hex, [Color fallback = AppColors.neutral7]) =>
      ColorUtils.parseHex(hex, fallback: fallback);

  static const _categoryColors = {
    'activities': AppColors.connectorActivity,
    'people': AppColors.connectorPeople,
    'places': AppColors.connectorPlaces,
  };

  String _categoryLabel(String key) => switch (key) {
        'activities' => 'Activities',
        'people' => 'People',
        'places' => 'Places',
        _ => key,
      };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ChartCard(
          icon: PhosphorIconsFill.circleHalf,
          title: 'Mood Distribution',
          subtitle: 'Parent moods with their emotion breakdown',
          child: SizedBox(height: 280, child: _buildMoodSunburst()),
        ),
        const SizedBox(height: AppSpacing.lg),
        _ChartCard(
          icon: PhosphorIconsFill.usersThree,
          title: 'Connector Distribution',
          subtitle: 'Share of activities, people & places',
          child: SizedBox(height: 260, child: _buildConnectorPie()),
        ),
        const SizedBox(height: AppSpacing.lg),
        _ChartCard(
          icon: PhosphorIconsFill.chartLineUp,
          title: 'Mood Trend Over Time',
          subtitle: 'Daily parent-mood counts across your whole history',
          child: SizedBox(height: 280, child: _buildTrendLine()),
        ),
        const SizedBox(height: AppSpacing.lg),
        _ChartCard(
          icon: PhosphorIconsFill.crosshair,
          title: 'Top Connectors',
          subtitle: 'Your ten most-used activities / people / places',
          child: SizedBox(height: 300, child: _buildRadar()),
        ),
        const SizedBox(height: AppSpacing.lg),
        _ChartCard(
          icon: PhosphorIconsFill.chartBar,
          title: 'Moods by Time of Day',
          subtitle: 'When each mood tends to show up',
          child: SizedBox(height: 280, child: _buildTimeBins(widget.stats.timeOfDayData)),
        ),
        const SizedBox(height: AppSpacing.lg),
        _ChartCard(
          icon: PhosphorIconsFill.calendarCheck,
          title: 'Moods by Day of Week',
          subtitle: 'Which days carry which moods',
          child: SizedBox(height: 280, child: _buildTimeBins(widget.stats.dayOfWeekData)),
        ),
        const SizedBox(height: AppSpacing.lg),
        _ChartCard(
          icon: PhosphorIconsFill.stack,
          title: 'Connector ↔ Mood Correlation',
          subtitle: 'Mood mix around each connector',
          child: _buildConnectorMoodTabs(),
        ),
        const SizedBox(height: AppSpacing.lg),
        _ChartCard(
          icon: PhosphorIconsFill.gridFour,
          title: 'All Tags Treemap',
          subtitle: 'Every tag sized by usage',
          child: SizedBox(height: 300, child: _buildTreemap()),
        ),
        const SizedBox(height: AppSpacing.lg),
        _ChartCard(
          icon: PhosphorIconsFill.arrowsInSimple,
          title: 'Recurring Mood Connections',
          subtitle: 'Emotion pairs that appear together most often',
          child: _buildMoodConnections(),
        ),
      ],
    );
  }

  // ── Mood sunburst (two-ring pie approximation) ────────────────────────────

  Widget _buildMoodSunburst() {
    final tree = widget.stats.moodTree.where((m) => m.total > 0).toList();
    if (tree.isEmpty) return _empty();

    final outerSections = <PieChartSectionData>[];
    for (final mood in tree) {
      final color = _parse(mood.colorHex);
      for (final child in mood.children) {
        outerSections.add(PieChartSectionData(
          value: child.value.toDouble(),
          color: color.withValues(alpha: 0.45),
          radius: 46,
          title: child.value >= 2 && child.name.length <= 8 ? '${child.name}\n${child.value}' : '',
          titleStyle: AppTypography.tagline.copyWith(
            color: AppColors.neutral12,
          ),
        ));
      }
    }

    final innerSections = <PieChartSectionData>[
      for (final mood in tree)
        PieChartSectionData(
          value: mood.total.toDouble(),
          color: _parse(mood.colorHex),
          radius: 34,
          title: '${mood.name}\n${mood.total}',
          titleStyle: AppTypography.tagline.copyWith(
            color: AppColors.neutral1,
            fontWeight: FontWeight.bold,
          ),
        ),
    ];

    return Row(
      children: [
        Expanded(
          flex: 3,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(PieChartData(
                sections: innerSections,
                centerSpaceRadius: 0,
                sectionsSpace: 1,
                startDegreeOffset: -90,
              )),
              SizedBox(
                width: 190,
                height: 190,
                child: PieChart(PieChartData(
                  sections: outerSections,
                  centerSpaceRadius: 52,
                  sectionsSpace: 1,
                  startDegreeOffset: -90,
                )),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(flex: 2, child: _legend(tree.map((m) => MapEntry(m.name, _parse(m.colorHex))).toList())),
      ],
    );
  }

  // ── Connector category pie ────────────────────────────────────────────────

  Widget _buildConnectorPie() {
    final entries = <MapEntry<String, int>>[];
    widget.stats.connectorCounts.forEach((type, map) {
      final total = map.values.fold(0, (a, b) => a + b);
      if (total > 0) entries.add(MapEntry(type, total));
    });
    if (entries.isEmpty) return _empty();

    final totalSum = entries.fold<int>(0, (a, e) => a + e.value);
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: PieChart(PieChartData(
            sections: [
              for (final e in entries)
                PieChartSectionData(
                  value: e.value.toDouble(),
                  color: _categoryColors[e.key] ?? AppColors.neutral7,
                  radius: 60,
                  title:
                      '${(e.value / totalSum * 100).toStringAsFixed(0)}%\n${_categoryLabel(e.key)}',
                  titleStyle: AppTypography.tagline.copyWith(
                    color: AppColors.neutral12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
            centerSpaceRadius: 40,
            sectionsSpace: 2,
            startDegreeOffset: -90,
          )),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          flex: 2,
          child: _legend([
            for (final e in entries)
              MapEntry(_categoryLabel(e.key), _categoryColors[e.key] ?? AppColors.neutral7),
          ]),
        ),
      ],
    );
  }

  // ── Mood trend line ───────────────────────────────────────────────────────

  Widget _buildTrendLine() {
    final dates = widget.stats.dailyMoodCounts.keys.toList()..sort();
    if (dates.isEmpty) return _empty();

    final moods = widget.stats.moodTree;

    // Fill full date range like route.js
    final first = DateTime.parse(dates.first);
    final last = DateTime.parse(dates.last);
    final range = <String>[];
    for (var d = first; !d.isAfter(last); d = d.add(const Duration(days: 1))) {
      range.add(AppDateFormat.isoDate(d));
    }

    final lineBars = <LineChartBarData>[];
    final legendEntries = <MapEntry<String, Color>>[];
    for (final mood in moods) {
      final color = _parse(mood.colorHex);
      legendEntries.add(MapEntry(mood.name, color));
      final spots = <FlSpot>[];
      for (int i = 0; i < range.length; i++) {
        spots.add(FlSpot(i.toDouble(), (widget.stats.dailyMoodCounts[range[i]]?[mood.name] ?? 0).toDouble()));
      }
      lineBars.add(LineChartBarData(
        spots: spots,
        isCurved: true,
        barWidth: 2,
        color: color,
        dotData: const FlDotData(show: false),
        belowBarData: BarAreaData(show: false),
      ));
    }

    final labelStep = (range.length / 6).ceil().clamp(1, double.maxFinite.toInt());

    return Column(
      children: [
        Expanded(
          child: LineChart(LineChartData(
            minY: 0,
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              getDrawingHorizontalLine: (v) => const FlLine(color: AppColors.neutral4, strokeWidth: 0.5),
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 28,
                  interval: 1,
                  getTitlesWidget: (v, meta) => Text(
                    v.toInt().toString(),
                    style: AppTypography.tagline.copyWith(
                      color: AppColors.neutral9,
                    ),
                  ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 24,
                  interval: labelStep.toDouble(),
                  getTitlesWidget: (v, meta) {
                    final idx = v.toInt();
                    if (idx < 0 || idx >= range.length) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        AppDateFormat.shortDate(DateTime.parse(range[idx])),
                        style: AppTypography.tagline.copyWith(
                          color: AppColors.neutral9,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                getTooltipColor: (_) => AppColors.neutral3,
                getTooltipItems: (spots) => [
                  for (final s in spots)
                    LineTooltipItem(
                      '${legendEntries[s.barIndex].key}: ${s.y.toInt()}',
                      AppTypography.caption.copyWith(color: legendEntries[s.barIndex].value),
                    ),
                ],
              ),
            ),
            lineBarsData: lineBars,
          )),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(spacing: AppSpacing.md, children: [
          for (final e in legendEntries)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 10, height: 10, decoration: BoxDecoration(color: e.value, shape: BoxShape.circle)),
              const SizedBox(width: AppSpacing.xxs),
              Text(e.key, style: AppTypography.tagline.copyWith(color: AppColors.neutral10)),
            ]),
        ]),
      ],
    );
  }

  // ── Top connectors radar ──────────────────────────────────────────────────

  Widget _buildRadar() {
    final top = widget.stats.topConnectors;
    if (top.isEmpty) return _empty();

    return RadarChart(RadarChartData(
      radarShape: RadarShape.polygon,
      dataSets: [
        RadarDataSet(
          dataEntries: [for (final t in top) RadarEntry(value: t.count.toDouble())],
          fillColor: AppColors.connectorActivity.withValues(alpha: 0.25),
          borderColor: AppColors.connectorActivity,
          borderWidth: 2,
        ),
      ],
      radarBackgroundColor: Colors.transparent,
      borderData: FlBorderData(show: false),
      radarBorderData: const BorderSide(color: AppColors.neutral5),
      tickCount: 4,
      ticksTextStyle: AppTypography.tagline.copyWith(
        color: AppColors.neutral8,
      ),
      tickBorderData: const BorderSide(color: AppColors.neutral5, width: 0.5),
      gridBorderData: const BorderSide(color: AppColors.neutral5, width: 0.5),
      getTitle: (index, angle) {
        final name = top[index].name;
        return RadarChartTitle(
          text: name.length > 12 ? '${name.substring(0, 11)}…' : name,
          angle: 0,
          positionPercentageOffset: 0.12,
        );
      },
      titleTextStyle: AppTypography.tagline.copyWith(
        color: AppColors.neutral10,
      ),
    ));
  }

  // ── Time-of-day / day-of-week stacked bars ────────────────────────────────

  Widget _buildTimeBins(List<TimeBin> bins) {
    final moods = widget.stats.moodTree;
    if (bins.isEmpty || moods.isEmpty) return _empty();

    return Column(
      children: [
        Expanded(
          child: BarChart(BarChartData(
            alignment: BarChartAlignment.spaceAround,
            maxY: _maxOf(bins) * 1.2,
            barTouchData: BarTouchData(enabled: true),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 42,
                  getTitlesWidget: (v, meta) {
                    final idx = v.toInt();
                    if (idx < 0 || idx >= bins.length) return const SizedBox.shrink();
                    final label = bins[idx].label;
                    return Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        label.contains(' ') ? label.split(' ').map((w) => w.substring(0, 1)).join() : label.substring(0, 3),
                        textAlign: TextAlign.center,
                        style: AppTypography.tagline.copyWith(
                          color: AppColors.neutral9,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            gridData: FlGridData(
              drawVerticalLine: false,
              getDrawingHorizontalLine: (v) => const FlLine(color: AppColors.neutral4, strokeWidth: 0.5),
            ),
            borderData: FlBorderData(show: false),
            barGroups: [
              for (int i = 0; i < bins.length; i++)
                BarChartGroupData(x: i, barRods: [
                  BarChartRodData(
                    toY: bins[i].moods.values.fold<int>(0, (a, b) => a + b).toDouble(),
                    width: 22,
                    borderRadius: BorderRadius.circular(3),
                    rodStackItems: () {
                      final rodStacks = <BarChartRodStackItem>[];
                      double from = 0;
                      for (final mood in moods) {
                        final v = (bins[i].moods[mood.name] ?? 0).toDouble();
                        if (v > 0) {
                          rodStacks.add(BarChartRodStackItem(from, from + v, _parse(mood.colorHex)));
                          from += v;
                        }
                      }
                      return rodStacks;
                    }(),
                  ),
                ]),
            ],
          )),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(spacing: AppSpacing.md, children: [
          for (final mood in moods)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 10, height: 10, decoration: BoxDecoration(color: _parse(mood.colorHex), shape: BoxShape.circle)),
              const SizedBox(width: AppSpacing.xxs),
              Text(mood.name, style: AppTypography.tagline.copyWith(color: AppColors.neutral10)),
            ]),
        ]),
      ],
    );
  }

  double _maxOf(List<TimeBin> bins) {
    var max = 0.0;
    for (final b in bins) {
      max = max < b.moods.values.fold<int>(0, (a, b2) => a + b2) ? b.moods.values.fold<int>(0, (a, b2) => a + b2).toDouble() : max;
    }
    return max == 0 ? 1 : max;
  }

  // ── Connector ↔ mood correlation tabs ────────────────────────────────────

  Widget _buildConnectorMoodTabs() {
    final categories = ['activities', 'people', 'places']
        .where((c) => (widget.stats.connectorMoodStacked[c] ?? []).isNotEmpty)
        .toList();
    if (categories.isEmpty) return _empty();

    return DefaultTabController(
      length: categories.length,
      child: Column(
        children: [
          TabBar(
            indicatorColor: AppColors.primary9,
            labelColor: AppColors.primary9,
            unselectedLabelColor: AppColors.neutral10,
            labelStyle: AppTypography.label,
            tabs: [for (final c in categories) Tab(text: _categoryLabel(c))],
          ),
          SizedBox(
            height: 260,
            child: TabBarView(
              children: [
                for (final c in categories)
                  Padding(padding: const EdgeInsets.only(top: AppSpacing.sm), child: _connectorCategoryChart(c)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _connectorCategoryChart(String category) {
    final rows = (widget.stats.connectorMoodStacked[category] ?? []).take(8).toList();
    final moods = widget.stats.moodTree;
    if (rows.isEmpty || moods.isEmpty) return _empty();

    final maxTotal = rows.first.total.toDouble().clamp(1, double.infinity);

    return BarChart(BarChartData(
      alignment: BarChartAlignment.spaceAround,
      maxY: maxTotal * 1.15,
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 44,
            getTitlesWidget: (v, meta) {
              final idx = v.toInt();
              if (idx < 0 || idx >= rows.length) return const SizedBox.shrink();
              final name = rows[idx].tag;
              return Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Tooltip(
                  message: name,
                  child: Text(
                    name.length > 8 ? '${name.substring(0, 7)}…' : name,
                    style: AppTypography.tagline.copyWith(
                      color: AppColors.neutral9,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
      gridData: FlGridData(drawVerticalLine: false, getDrawingHorizontalLine: (v) => const FlLine(color: AppColors.neutral4, strokeWidth: 0.5)),
      borderData: FlBorderData(show: false),
      barGroups: [
        for (int i = 0; i < rows.length; i++)
          BarChartGroupData(x: i, barRods: [
            BarChartRodData(
              toY: rows[i].total.toDouble(),
              width: 20,
              borderRadius: BorderRadius.circular(3),
              rodStackItems: () {
                final stacks = <BarChartRodStackItem>[];
                double from = 0;
                for (final mood in moods) {
                  final v = (rows[i].moods[mood.name] ?? 0).toDouble();
                  if (v > 0) {
                    stacks.add(BarChartRodStackItem(from, from + v, _parse(mood.colorHex)));
                    from += v;
                  }
                }
                return stacks;
              }(),
            ),
          ]),
      ],
    ));
  }

  // ── Tags treemap (slice-and-dice) ─────────────────────────────────────────

  Widget _buildTreemap() {
    final tags = widget.stats.allTagCounts.take(30).toList();
    if (tags.isEmpty) return _empty();

    return LayoutBuilder(builder: (context, constraints) {
      final totalValue = tags.fold<double>(0, (a, t) => a + t.count);
      return CustomPaint(
        size: Size(constraints.maxWidth, constraints.maxHeight),
        painter: _TreemapPainter(tags: tags, totalValue: totalValue),
      );
    });
  }

  // ── Mood pair connections ─────────────────────────────────────────────────

  Widget _buildMoodConnections() {
    final pairs = widget.stats.moodConnections;
    if (pairs.isEmpty) return _empty();
    final maxCount = pairs.first.count.toDouble().clamp(1, double.infinity);

    return Column(
      children: [
        for (final p in pairs)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
            child: Row(
              children: [
                SizedBox(
                  width: 220,
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(text: p.source, style: AppTypography.caption.copyWith(color: AppColors.neutral12)),
                      TextSpan(text: ' ↔ ', style: AppTypography.caption.copyWith(color: AppColors.primary9)),
                      TextSpan(text: p.target, style: AppTypography.caption.copyWith(color: AppColors.neutral12)),
                    ]),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: p.count / maxCount,
                      minHeight: 10,
                      backgroundColor: AppColors.neutral3,
                      color: AppColors.primary9.withValues(alpha: 0.8),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                SizedBox(
                  width: 26,
                  child: Text('${p.count}', style: AppTypography.caption.copyWith(color: AppColors.neutral10)),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // ── Shared helpers ────────────────────────────────────────────────────────

  Widget _legend(List<MapEntry<String, Color>> entries) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      children: [
        for (final e in entries)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 10, height: 10, decoration: BoxDecoration(color: e.value, shape: BoxShape.circle)),
              const SizedBox(width: AppSpacing.xxs),
              Flexible(child: Text(e.key, overflow: TextOverflow.ellipsis, style: AppTypography.tagline.copyWith(color: AppColors.neutral10))),
            ],
          ),
      ],
    );
  }

  Widget _empty() => Center(
        child: Text(
          'Not enough data yet.',
          style: AppTypography.caption.copyWith(color: AppColors.neutral9),
        ),
      );
}

class _ChartCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget child;

  const _ChartCard({required this.icon, required this.title, required this.subtitle, required this.child});

  @override
  Widget build(BuildContext context) {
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
              PhosphorIcon(icon, size: 18, color: AppColors.primary9),
              const SizedBox(width: AppSpacing.sm),
              Text(title, style: AppTypography.heading6.copyWith(color: AppColors.neutral12, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(subtitle, style: AppTypography.caption.copyWith(color: AppColors.neutral9)),
          const SizedBox(height: AppSpacing.lg),
          child,
        ],
      ),
    );
  }
}

/// Simple slice-and-dice treemap painter.
class _TreemapPainter extends CustomPainter {
  final List<TagCount> tags;
  final double totalValue;

  _TreemapPainter({required this.tags, required this.totalValue});

  static const palette = [
    AppColors.connectorActivity,
    AppColors.connectorPeople,
    AppColors.connectorPlaces,
    AppColors.moodHappy,
    AppColors.moodChill,
    AppColors.moodTired,
    AppColors.moodStress,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    _slice(canvas, tags, 0, tags.length, rect);
  }

  void _slice(Canvas canvas, List<TagCount> items, int start, int end, Rect rect) {
    final count = end - start;
    if (count == 0 || rect.width <= 0 || rect.height <= 0) return;
    if (count == 1) {
      _drawCell(canvas, items[start], rect);
      return;
    }

    double sum = 0;
    for (int i = start; i < end; i++) {
      sum += items[i].count;
    }

    double acc = 0;
    int split = start;
    final half = sum / 2;
    for (int i = start; i < end; i++) {
      acc += items[i].count;
      split = i + 1;
      if (acc >= half) break;
    }
    if (split >= end) split = end - 1;

    final ratio = (acc / sum).clamp(0.05, 0.95);
    Rect a;
    Rect b;
    if (rect.width >= rect.height) {
      a = Rect.fromLTWH(rect.left, rect.top, rect.width * ratio, rect.height);
      b = Rect.fromLTWH(rect.left + rect.width * ratio, rect.top, rect.width * (1 - ratio), rect.height);
    } else {
      a = Rect.fromLTWH(rect.left, rect.top, rect.width, rect.height * ratio);
      b = Rect.fromLTWH(rect.left, rect.top + rect.height * ratio, rect.width, rect.height * (1 - ratio));
    }

    _slice(canvas, items, start, split, a);
    _slice(canvas, items, split, end, b);
  }

  void _drawCell(Canvas canvas, TagCount tag, Rect rect) {
    final index = tag.name.hashCode.abs() % palette.length;
    final paint = Paint()
      ..color = palette[index].withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;
    canvas.drawRect(rect.deflate(1), paint);

    if (rect.width > 34 && rect.height > 22) {
      final textPainter = TextPainter(
        text: TextSpan(
          children: [
            TextSpan(
              text: '${tag.name}\n',
              style: AppTypography.tagline.copyWith(
                color: AppColors.neutral12,
              ),
            ),
            TextSpan(
              text: '${tag.count}',
              style: AppTypography.tagline.copyWith(
                color: AppColors.neutral10,
              ),
            ),
          ],
        ),
        textAlign: TextAlign.center,
        textDirection: ui.TextDirection.ltr,
        maxLines: 2,
      )..layout(maxWidth: rect.width - 6);
      textPainter.paint(
        canvas,
        Offset(rect.left + (rect.width - textPainter.width) / 2, rect.top + (rect.height - textPainter.height) / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TreemapPainter oldDelegate) =>
      oldDelegate.tags != tags || oldDelegate.totalValue != totalValue;
}
