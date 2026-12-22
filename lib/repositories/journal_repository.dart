import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uuid/uuid.dart';
import '../database/database_service.dart';
import '../database/encryption_service.dart';
import '../models/follow_up.dart';
import '../models/journal.dart';
import '../models/stats.dart';
import '../models/tag.dart';
import '../services/mood_scoring_service.dart';

class JournalRepository {
  final DatabaseService _dbService;
  final EncryptionService _cryptoService;
  final MoodScoringService _moodScoringService;

  JournalRepository({
    DatabaseService? dbService,
    EncryptionService? cryptoService,
    MoodScoringService? moodScoringService,
  })  : _dbService = dbService ?? DatabaseService.instance,
        _cryptoService = cryptoService ?? EncryptionService.instance,
        _moodScoringService = moodScoringService ?? MoodScoringService.instance;

  Database get _db => _dbService.db;

  Future<List<Journal>> getAllJournals({bool bookmarkedOnly = false}) async {
    final allTagsRows = await _db.query('tags');
    final allTags = allTagsRows.map((r) => Tag.fromMap(r)).toList();

    String query = '''
      SELECT
        j.id,
        j.content,
        j.createdAt,
        j.updatedAt,
        j.deletedAt,
        j.isBookmarked,
        j.quoted_journal_id,
        j.quoted_follow_up_id,
        j.mood_sentence_id,
        GROUP_CONCAT(t.type || char(31) || t.name || char(31) || t.id, char(30)) AS tags_concat,
        qj.id as quoted_id,
        qj.content as quoted_content,
        qj.createdAt as quoted_createdAt,
        qfu.id as quoted_follow_up_id,
        qfu.journal_id as quoted_follow_up_journal_id,
        qfu.content as quoted_follow_up_content,
        qfu.createdAt as quoted_follow_up_createdAt,
        (SELECT COUNT(*) FROM follow_ups WHERE journal_id = j.id AND deletedAt IS NULL) as follow_up_count,
        (SELECT COUNT(*) FROM journals WHERE quoted_journal_id = j.id AND deletedAt IS NULL) as quote_count,
        (SELECT GROUP_CONCAT(content, char(31)) FROM follow_ups WHERE journal_id = j.id AND deletedAt IS NULL) as followups_concat
      FROM
        journals j
      LEFT JOIN
        journals qj ON j.quoted_journal_id = qj.id
      LEFT JOIN
        follow_ups qfu ON j.quoted_follow_up_id = qfu.id
      LEFT JOIN
        journal_tags jt ON j.id = jt.journal_id
      LEFT JOIN
        tags t ON jt.tag_id = t.id
      WHERE
        j.deletedAt IS NULL
    ''';

    if (bookmarkedOnly) {
      query += ' AND j.isBookmarked = 1';
    }

    query += '''
      GROUP BY j.id
      ORDER BY j.createdAt DESC
    ''';

    final rows = await _db.rawQuery(query);
    final List<Journal> result = [];

    for (final row in rows) {
      try {
        final id = row['id']?.toString() ?? '';
        final rawContent = row['content']?.toString() ?? '';
        String decryptedContent = rawContent;
        if (_cryptoService.hasKey && _cryptoService.isEncrypted(rawContent)) {
          try {
            decryptedContent = _cryptoService.decrypt(rawContent);
          } catch (_) {
            decryptedContent = rawContent;
          }
        }

        // Parse tags
        final List<Tag> tags = [];
        final tagsConcat = row['tags_concat']?.toString();
        if (tagsConcat != null && tagsConcat.isNotEmpty) {
          for (final item in tagsConcat.split(String.fromCharCode(30))) {
            final parts = item.split(String.fromCharCode(31));
            if (parts.length >= 3) {
              final type = parts[0];
              final name = parts[1];
              final tagId = parts[2];
              final matchingTag = allTags.firstWhere(
                (t) => t.id == tagId,
                orElse: () => Tag(id: tagId, name: name, type: type),
              );
              tags.add(matchingTag);
            }
          }
        }

        // Quoted journal
        Journal? quotedJournal;
        if (row['quoted_id'] != null) {
          final qContent = row['quoted_content']?.toString() ?? '';
          String decQContent = qContent;
          if (_cryptoService.hasKey && _cryptoService.isEncrypted(qContent)) {
            try {
              decQContent = _cryptoService.decrypt(qContent);
            } catch (_) {
              decQContent = qContent;
            }
          }
          quotedJournal = Journal(
            id: row['quoted_id']?.toString() ?? '',
            content: decQContent,
            createdAt: DateTime.tryParse(row['quoted_createdAt']?.toString() ?? '') ?? DateTime.now(),
            updatedAt: DateTime.now(),
          );
        }

        // Quoted follow up
        FollowUp? quotedFollowUp;
        if (row['quoted_follow_up_id'] != null) {
          final qfuContent = row['quoted_follow_up_content']?.toString() ?? '';
          String decQfuContent = qfuContent;
          if (_cryptoService.hasKey && _cryptoService.isEncrypted(qfuContent)) {
            try {
              decQfuContent = _cryptoService.decrypt(qfuContent);
            } catch (_) {
              decQfuContent = qfuContent;
            }
          }
          quotedFollowUp = FollowUp(
            id: row['quoted_follow_up_id']?.toString() ?? '',
            journalId: row['quoted_follow_up_journal_id']?.toString() ?? '',
            content: decQfuContent,
            createdAt: DateTime.tryParse(row['quoted_follow_up_createdAt']?.toString() ?? '') ?? DateTime.now(),
            updatedAt: DateTime.now(),
          );
        }

        // Decrypt follow-up contents so diary search can match them
        // (mirrors the original app, which searched content + follow-ups).
        final rawConcat = row['followups_concat']?.toString();
        String followUpsConcat = '';
        if (rawConcat != null && rawConcat.isNotEmpty) {
          final parts = rawConcat.split('\u001f');
          final decrypted = parts.map((part) {
            if (part.isEmpty) return part;
            if (_cryptoService.hasKey && _cryptoService.isEncrypted(part)) {
              try {
                return _cryptoService.decrypt(part);
              } catch (_) {
                return part;
              }
            }
            return part;
          }).toList();
          followUpsConcat = decrypted.join(' ');
        }

        // Calculate mood sentence
        String? moodSentence;
        try {
          moodSentence = await _moodScoringService.getClosestMoodSentence(
            tags: tags,
            allTags: allTags,
            journalId: id,
          );
        } catch (_) {}

        result.add(Journal.fromMap(
          row,
          tags: tags,
          followUpCount: (row['follow_up_count'] as num?)?.toInt() ?? 0,
          quoteCount: (row['quote_count'] as num?)?.toInt() ?? 0,
          quotedJournal: quotedJournal,
          quotedFollowUp: quotedFollowUp,
          moodSentence: moodSentence,
        ).copyWith(content: decryptedContent, followUpsConcat: followUpsConcat));
      } catch (_) {
        // Individual row parsing error guard: allows all other rows to load
      }
    }

    return result;
  }

  Future<Journal?> getJournalById(String id) async {
    final allTagsRows = await _db.query('tags');
    final allTags = allTagsRows.map((r) => Tag.fromMap(r)).toList();

    final rows = await _db.rawQuery('''
      SELECT
        j.id,
        j.content,
        j.createdAt,
        j.updatedAt,
        j.deletedAt,
        j.isBookmarked,
        j.quoted_journal_id,
        j.quoted_follow_up_id,
        j.mood_sentence_id,
        GROUP_CONCAT(t.type || char(31) || t.name || char(31) || t.id, char(30)) AS tags_concat,
        qj.id as quoted_id,
        qj.content as quoted_content,
        qj.createdAt as quoted_createdAt,
        qfu.id as quoted_follow_up_id,
        qfu.journal_id as quoted_follow_up_journal_id,
        qfu.content as quoted_follow_up_content,
        qfu.createdAt as quoted_follow_up_createdAt,
        (SELECT COUNT(*) FROM follow_ups WHERE journal_id = j.id AND deletedAt IS NULL) as follow_up_count,
        (SELECT COUNT(*) FROM journals WHERE quoted_journal_id = j.id AND deletedAt IS NULL) as quote_count
      FROM
        journals j
      LEFT JOIN
        journals qj ON j.quoted_journal_id = qj.id
      LEFT JOIN
        follow_ups qfu ON j.quoted_follow_up_id = qfu.id
      LEFT JOIN
        journal_tags jt ON j.id = jt.journal_id
      LEFT JOIN
        tags t ON jt.tag_id = t.id
      WHERE
        j.id = ? AND j.deletedAt IS NULL
      GROUP BY
        j.id
    ''', [id]);

    if (rows.isEmpty) return null;
    final row = rows.first;

    final rawContent = row['content']?.toString() ?? '';
    String decryptedContent = rawContent;
    if (_cryptoService.hasKey && _cryptoService.isEncrypted(rawContent)) {
      try {
        decryptedContent = _cryptoService.decrypt(rawContent);
      } catch (_) {
        decryptedContent = rawContent;
      }
    }

    // Parse tags
    final List<Tag> tags = [];
    final tagsConcat = row['tags_concat']?.toString();
    if (tagsConcat != null && tagsConcat.isNotEmpty) {
      for (final item in tagsConcat.split(String.fromCharCode(30))) {
        final parts = item.split(String.fromCharCode(31));
        if (parts.length >= 3) {
          final type = parts[0];
          final name = parts[1];
          final tagId = parts[2];
          final matchingTag = allTags.firstWhere(
            (t) => t.id == tagId,
            orElse: () => Tag(id: tagId, name: name, type: type),
          );
          tags.add(matchingTag);
        }
      }
    }

    // Follow ups
    final followUpRows = await _db.query(
      'follow_ups',
      where: 'journal_id = ? AND deletedAt IS NULL',
      whereArgs: [id],
      orderBy: 'createdAt ASC',
    );
    final followUps = followUpRows.map((r) {
      final fu = FollowUp.fromMap(r);
      String decFu = fu.content;
      if (_cryptoService.hasKey && _cryptoService.isEncrypted(fu.content)) {
        try {
          decFu = _cryptoService.decrypt(fu.content);
        } catch (_) {
          decFu = fu.content;
        }
      }
      return fu.copyWith(content: decFu);
    }).toList();

    // Quoted journal
    Journal? quotedJournal;
    if (row['quoted_id'] != null) {
      final qContent = row['quoted_content']?.toString() ?? '';
      String decQContent = qContent;
      if (_cryptoService.hasKey && _cryptoService.isEncrypted(qContent)) {
        try {
          decQContent = _cryptoService.decrypt(qContent);
        } catch (_) {
          decQContent = qContent;
        }
      }
      quotedJournal = Journal(
        id: row['quoted_id']?.toString() ?? '',
        content: decQContent,
        createdAt: DateTime.tryParse(row['quoted_createdAt']?.toString() ?? '') ?? DateTime.now(),
        updatedAt: DateTime.now(),
      );
    }

    // Quoted follow up
    FollowUp? quotedFollowUp;
    if (row['quoted_follow_up_id'] != null) {
      final qfuContent = row['quoted_follow_up_content']?.toString() ?? '';
      String decQfuContent = qfuContent;
      if (_cryptoService.hasKey && _cryptoService.isEncrypted(qfuContent)) {
        try {
          decQfuContent = _cryptoService.decrypt(qfuContent);
        } catch (_) {
          decQfuContent = qfuContent;
        }
      }
      quotedFollowUp = FollowUp(
        id: row['quoted_follow_up_id']?.toString() ?? '',
        journalId: row['quoted_follow_up_journal_id']?.toString() ?? '',
        content: decQfuContent,
        createdAt: DateTime.tryParse(row['quoted_follow_up_createdAt']?.toString() ?? '') ?? DateTime.now(),
        updatedAt: DateTime.now(),
      );
    }

    final moodSentence = await _moodScoringService.getClosestMoodSentence(
      tags: tags,
      allTags: allTags,
      journalId: id,
    );

    return Journal.fromMap(
      row,
      tags: tags,
      followUps: followUps,
      followUpCount: followUps.length,
      quoteCount: row['quote_count'] as int? ?? 0,
      quotedJournal: quotedJournal,
      quotedFollowUp: quotedFollowUp,
      moodSentence: moodSentence,
    ).copyWith(content: decryptedContent);
  }

  Future<Journal> createJournal({
    required String content,
    required List<String> tagIds,
    String? quotedJournalId,
    String? quotedFollowUpId,
  }) async {
    final id = const Uuid().v4();
    final now = DateTime.now();

    final storedContent = _cryptoService.hasKey ? _cryptoService.encrypt(content) : content;

    // Load all tags to compute the mood sentence deterministically
    final allTagsRows = await _db.query('tags');
    final allTags = allTagsRows.map((r) => Tag.fromMap(r)).toList();
    final selectedTags = allTags.where((t) => tagIds.contains(t.id)).toList();

    final moodSentenceId = await _moodScoringService.getClosestMoodSentence(
      tags: selectedTags,
      allTags: allTags,
      journalId: id,
    );

    final journal = Journal(
      id: id,
      content: storedContent,
      createdAt: now,
      updatedAt: now,
      quotedJournalId: quotedJournalId,
      quotedFollowUpId: quotedFollowUpId,
      moodSentenceId: moodSentenceId,
    );

    await _db.transaction((txn) async {
      await txn.insert('journals', journal.toMap());
      for (final tagId in tagIds) {
        await txn.insert('journal_tags', {
          'journal_id': id,
          'tag_id': tagId,
        });
      }
    });

    return (await getJournalById(id))!;
  }

  Future<void> updateJournal({
    required String id,
    required String content,
    required List<String> tagIds,
    String? quotedJournalId,
    String? quotedFollowUpId,
  }) async {
    final now = DateTime.now();
    final storedContent = _cryptoService.hasKey ? _cryptoService.encrypt(content) : content;

    // Compute mood sentence ID from updated tags
    final allTagsRows = await _db.query('tags');
    final allTags = allTagsRows.map((r) => Tag.fromMap(r)).toList();
    final selectedTags = allTags.where((t) => tagIds.contains(t.id)).toList();

    final moodSentenceId = await _moodScoringService.getClosestMoodSentence(
      tags: selectedTags,
      allTags: allTags,
      journalId: id,
    );

    final updateMap = {
      'content': storedContent,
      'updatedAt': now.toIso8601String(),
      'quoted_journal_id': quotedJournalId,
      'quoted_follow_up_id': quotedFollowUpId,
      'mood_sentence_id': moodSentenceId,
    };

    await _db.transaction((txn) async {
      await txn.update(
        'journals',
        updateMap,
        where: 'id = ?',
        whereArgs: [id],
      );

      // Replace tags
      await txn.delete('journal_tags', where: 'journal_id = ?', whereArgs: [id]);
      for (final tagId in tagIds) {
        await txn.insert('journal_tags', {
          'journal_id': id,
          'tag_id': tagId,
        });
      }
    });
  }

  Future<void> deleteJournal(String id) async {
    final now = DateTime.now();
    final nowStr = now.toIso8601String();
    await _db.update(
      'journals',
      {'deletedAt': nowStr},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> toggleBookmark(String id) async {
    final nowStr = DateTime.now().toIso8601String();
    await _db.rawUpdate('''
      UPDATE journals
      SET isBookmarked = CASE WHEN isBookmarked = 1 THEN 0 ELSE 1 END,
          updatedAt = ?
      WHERE id = ?
    ''', [nowStr, id]);
  }

  String? _resolveMoodParentName(String name, String? parentMoodId, TagCollection tagCollection) {
    // Direct parent hit (the tag IS a parent mood or references it).
    if (parentMoodId != null) {
      for (final mood in tagCollection.moods) {
        if (mood.id == parentMoodId) return mood.name;
      }
    }
    // The row itself may be the parent mood.
    for (final mood in tagCollection.moods) {
      if (mood.name.toLowerCase() == name.toLowerCase()) return mood.name;
      // Child emotion matched by name under this category.
      if (mood.childTags.any((c) => c.name.toLowerCase() == name.toLowerCase())) {
        return mood.name;
      }
    }
    return null;
  }

  static String _getTimeOfDay(DateTime dt) {
    final hour = dt.hour;
    if (hour >= 5 && hour < 9) return 'Early morning';
    if (hour >= 9 && hour < 13) return 'Morning';
    if (hour >= 13 && hour < 17) return 'Afternoon';
    if (hour >= 17 && hour < 21) return 'Evening';
    if (hour >= 21 || hour < 1) return 'Late night';
    return 'Deep night';
  }

  static const _dayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

  Future<JournalStats> getStats(TagCollection tagCollection) async {
    final summaryRows = await _db.rawQuery('''
      SELECT
        COUNT(*) as totalJournals,
        MIN(createdAt) as firstDate,
        MAX(createdAt) as lastDate
      FROM
        journals
      WHERE
        deletedAt IS NULL
    ''');

    if (summaryRows.isEmpty) return const JournalStats();
    final summary = summaryRows.first;
    final total = summary['totalJournals'] as int? ?? 0;
    if (total == 0) return const JournalStats();

    final firstDate = summary['firstDate'] != null
        ? DateTime.tryParse(summary['firstDate'].toString())
        : null;
    final lastDate = summary['lastDate'] != null
        ? DateTime.tryParse(summary['lastDate'].toString())
        : null;

    final moodColors = <String, String>{
      for (final m in tagCollection.moods)
        if (m.color != null) m.name: m.color!,
    };

    final rows = await _db.rawQuery('''
      SELECT
        j.id,
        j.createdAt,
        t.name,
        t.type,
        t.parent_mood_id
      FROM
        journals j
      LEFT JOIN
        journal_tags jt ON j.id = jt.journal_id
      LEFT JOIN
        tags t ON jt.tag_id = t.id
      WHERE
        j.deletedAt IS NULL
      ORDER BY
        j.createdAt ASC
    ''');

    // ── Per-tag usage counts ────────────────────────────────────────────────
    final tagCounts = <String, _TagAgg>{}; // key: 'name_type'
    final connectorCounts = <String, Map<String, int>>{
      'activity': {},
      'people': {},
      'place': {},
    };

    // ── Entry-level grouping (mirrors route.js journalEntriesMap) ──────────
    final entries = <String, _EntryAggregate>{};

    for (final row in rows) {
      final createdAt = row['createdAt']?.toString() ?? '';
      if (createdAt.isEmpty) continue;
      final jId = row['id']?.toString() ?? '';
      final type = row['type']?.toString();
      final name = row['name']?.toString();
      if (type == null || name == null) {
        entries.putIfAbsent(jId, () => _EntryAggregate(createdAt));
        continue;
      }

      final countKey = '${name}_$type';
      tagCounts.putIfAbsent(countKey, () => _TagAgg(name, type));
      tagCounts[countKey]!.count++;

      if (type != 'mood') {
        connectorCounts[type]![name] = (connectorCounts[type]![name] ?? 0) + 1;
      }

      final entry = entries.putIfAbsent(jId, () => _EntryAggregate(createdAt));
      if (type == 'mood') {
        final parentName = _resolveMoodParentName(name, row['parent_mood_id']?.toString(), tagCollection);
        if (parentName != null) entry.moods.add(parentName);
        entry.rawMoods.add(name);
      } else {
        switch (type) {
          case 'activity':
            entry.activities.add(name);
            break;
          case 'people':
            entry.people.add(name);
            break;
          case 'place':
            entry.places.add(name);
            break;
        }
      }
    }

    if (entries.isEmpty) {
      return JournalStats(totalJournals: total, firstDate: firstDate, lastDate: lastDate);
    }

    // ── Stat boxes / mood tree ──────────────────────────────────────────────
    final moodCounts = <String, int>{for (final m in tagCollection.moods) m.name: 0};
    final moodTree = <MoodNode>[
      for (final m in tagCollection.moods)
        MoodNode(
          name: m.name,
          colorHex: m.color,
          children: [],
        ),
    ];

    tagCounts.forEach((key, info) {
      final name = info.name;
      if (info.type != 'mood') return;
      for (int i = 0; i < tagCollection.moods.length; i++) {
        final mood = tagCollection.moods[i];
        final matches =
            mood.name.toLowerCase() == name.toLowerCase() ||
                mood.childTags.any((c) => c.name.toLowerCase() == name.toLowerCase());
        if (!matches) continue;
        moodCounts[mood.name] = (moodCounts[mood.name] ?? 0) + info.count;
        final childName = mood.name.toLowerCase() == name.toLowerCase()
            ? '$name (Core)'
            : name;
        final children = [...moodTree[i].children];
        children.add(MoodChild(name: childName, value: info.count));
        moodTree[i] = MoodNode(name: mood.name, colorHex: mood.color, children: children);
        break;
      }
    });

    final allTagCounts = tagCounts.values
        .map((info) => TagCount(name: info.name, type: info.type, count: info.count))
        .toList()
      ..sort((a, b) => b.count.compareTo(a.count));

    // ── Trend data (daily counts per parent mood over full range) ──────────
    final dailyMoodCounts = <String, Map<String, int>>{};
    for (final entry in entries.values) {
      final date = entry.date;
      final bucket = dailyMoodCounts.putIfAbsent(date, () => {for (final m in tagCollection.moods) m.name: 0});
      for (final moodName in entry.moods) {
        if (bucket.containsKey(moodName)) {
          bucket[moodName] = bucket[moodName]! + 1;
        }
      }
    }

    // ── Calendar data (per year, dominant mood + color) ─────────────────────
    final calendarAgg = <String, _DayAggregate>{};
    for (final entry in entries.values) {
      final agg = calendarAgg.putIfAbsent(entry.date, () => _DayAggregate());
      agg.entryIds.add(entry.createdAt);
      for (final moodName in entry.moods) {
        agg.moodCounts[moodName] = (agg.moodCounts[moodName] ?? 0) + 1;
      }
    }
    final calendarData = <String, DayStat>{};
    calendarAgg.forEach((date, agg) {
      String dominant = '';
      int maxVal = -1;
      agg.moodCounts.forEach((moodName, count) {
        if (count > maxVal) {
          maxVal = count;
          dominant = moodName;
        }
      });
      calendarData[date] = DayStat(
        date: date,
        count: agg.entryIds.length,
        dominantMood: dominant,
        dominantMoodColorHex: maxVal > 0 ? moodColors[dominant] : null,
      );
    });

    // ── Radar: top 10 connectors across categories ──────────────────────────
    final allConnectors = <TagCount>[
      ...connectorCounts['activity']!.entries.map((e) => TagCount(name: e.key, type: 'activity', count: e.value)),
      ...connectorCounts['people']!.entries.map((e) => TagCount(name: e.key, type: 'people', count: e.value)),
      ...connectorCounts['place']!.entries.map((e) => TagCount(name: e.key, type: 'place', count: e.value)),
    ]..sort((a, b) => b.count.compareTo(a.count));
    final topConnectors = allConnectors.take(10).toList();

    // ── Connector ↔ mood correlation (stacked bars per category) ────────────
    final categorySets = {
      'activities': 'activities',
      'activity': 'activities',
      'people': 'people',
      'place': 'places',
    };
    final corrAgg = <String, Map<String, Map<String, int>>>{};
    final corrTotals = <String, Map<String, int>>{};
    for (final entry in entries.values) {
      void addAll(String catKey, Set<String> connectors) {
        for (final c in connectors) {
          corrAgg.putIfAbsent(catKey, () => {});
          final row = corrAgg[catKey]!.putIfAbsent(c, () => {});
          final totals = corrTotals.putIfAbsent(catKey, () => {});
          totals[c] = (totals[c] ?? 0) + 1;
          for (final moodName in entry.moods) {
            row[moodName] = (row[moodName] ?? 0) + 1;
          }
        }
      }

      addAll('activities', entry.activities);
      addAll('people', entry.people);
      addAll('places', entry.places);
    }
    final connectorMoodStacked = <String, List<ConnectorMoodRow>>{};
    corrAgg.forEach((catKey, map) {
      connectorMoodStacked[categorySets[catKey] ?? catKey] = map.entries
          .map((e) => ConnectorMoodRow(tag: e.key, moods: e.value, total: corrTotals[catKey]?[e.key] ?? 0))
          .toList()
        ..sort((a, b) => b.total.compareTo(a.total));
    });

    // ── Time distribution bins ──────────────────────────────────────────────
    final timeOfDayBins = <String, Map<String, int>>{
      for (final label in ['Early morning', 'Morning', 'Afternoon', 'Evening', 'Late night', 'Deep night']) label: {},
    };
    final dayOfWeekBins = <String, Map<String, int>>{
      for (final label in _dayNames) label: {},
    };
    for (final entry in entries.values) {
      final dt = DateTime.tryParse(entry.createdAt);
      if (dt == null) continue;
      final todBucket = timeOfDayBins[_getTimeOfDay(dt)]!;
      final dowBucket = dayOfWeekBins[_dayNames[dt.weekday - 1]]!;
      for (final moodName in entry.moods) {
        todBucket[moodName] = (todBucket[moodName] ?? 0) + 1;
        dowBucket[moodName] = (dowBucket[moodName] ?? 0) + 1;
      }
    }

    // ── Mood pair connections ───────────────────────────────────────────────
    final pairAgg = <String, Map<String, _PairData>>{}; // source -> target -> data
    for (final entry in entries.values) {
      final names = entry.rawMoods.toList();
      if (names.length < 2) continue;
      for (final topTag in names) {
        final targets = pairAgg.putIfAbsent(topTag, () => {});
        for (final other in names) {
          if (other == topTag) continue;
          final data = targets.putIfAbsent(other, () => _PairData());
          data.count++;
          data.connectors.addAll([...entry.activities, ...entry.people, ...entry.places]);
        }
      }
    }
    final flatPairs = <MoodPairConnection>[];
    pairAgg.forEach((source, targets) {
      targets.forEach((target, data) {
        final topConnectorsList = (data.connectors.toList()..sort()).take(5).toList();
        flatPairs.add(MoodPairConnection(source: source, target: target, count: data.count, topConnectors: topConnectorsList));
      });
    });
    flatPairs.sort((a, b) => b.count.compareTo(a.count));

    return JournalStats(
      totalJournals: total,
      firstDate: firstDate,
      lastDate: lastDate,
      moodCounts: moodCounts,
      moodColors: moodColors,
      moodTree: moodTree,
      connectorCounts: connectorCounts,
      allTagCounts: allTagCounts,
      dailyMoodCounts: dailyMoodCounts,
      calendarData: calendarData,
      topConnectors: topConnectors,
      connectorMoodStacked: connectorMoodStacked,
      timeOfDayData: [for (final e in timeOfDayBins.entries) TimeBin(label: e.key, moods: e.value)],
      dayOfWeekData: [for (final e in dayOfWeekBins.entries) TimeBin(label: e.key, moods: e.value)],
      moodConnections: flatPairs.take(12).toList(),
    );
  }
}

class _EntryAggregate {
  final String createdAt;
  String get date => createdAt.split(' ')[0].split('T')[0];
  final Set<String> moods = {};
  final Set<String> rawMoods = {};
  final Set<String> activities = {};
  final Set<String> people = {};
  final Set<String> places = {};

  _EntryAggregate(this.createdAt);
}

class _DayAggregate {
  final Set<String> entryIds = {};
  final Map<String, int> moodCounts = {};
}

class _PairData {
  int count = 0;
  final Set<String> connectors = {};
}

class _TagAgg {
  final String name;
  final String type;
  int count = 0;

  _TagAgg(this.name, this.type);
}
