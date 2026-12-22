import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uuid/uuid.dart';
import '../database/database_service.dart';
import '../database/encryption_service.dart';

class HvfImportSummary {
  final int totalRows;
  final int validRows;
  final int skippedDuplicates;
  final int skippedInvalidDate;
  final List<String> unmatchedMoods;
  final List<Map<String, String>> matchedMoods;
  final List<Map<String, dynamic>> parsedRows;

  const HvfImportSummary({
    required this.totalRows,
    required this.validRows,
    required this.skippedDuplicates,
    required this.skippedInvalidDate,
    required this.unmatchedMoods,
    required this.matchedMoods,
    required this.parsedRows,
  });
}

class HowWeFeelImportService {
  final DatabaseService _dbService;
  final EncryptionService _crypto;

  HowWeFeelImportService({
    DatabaseService? dbService,
    EncryptionService? crypto,
  })  : _dbService = dbService ?? DatabaseService.instance,
        _crypto = crypto ?? EncryptionService.instance;

  Database get _db => _dbService.db;

  static String? parseHowWeFeelDate(String dateStr) {
    const months = {
      'Jan': '01', 'Feb': '02', 'Mar': '03', 'Apr': '04', 'May': '05', 'Jun': '06',
      'Jul': '07', 'Aug': '08', 'Sep': '09', 'Oct': '10', 'Nov': '11', 'Dec': '12'
    };
    final parts = dateStr.trim().split(RegExp(r'\s+'));
    if (parts.length < 6) return null;

    final year = parts[0];
    final month = months[parts[2]];
    if (month == null) return null;
    final day = parts[3].padLeft(2, '0');
    final timeParts = parts[4].split(':');
    if (timeParts.length < 2) return null;
    final ampm = parts[5].toUpperCase();

    int h = int.tryParse(timeParts[0]) ?? 0;
    final minutes = timeParts[1].padLeft(2, '0');

    if (ampm == 'PM' && h != 12) h += 12;
    if (ampm == 'AM' && h == 12) h = 0;
    final hourStr = h.toString().padLeft(2, '0');

    return '$year-$month-$day $hourStr:$minutes:00';
  }

  static List<String> parseLine(String line, String delimiter) {
    final result = <String>[];
    String cur = '';
    bool inQuotes = false;
    for (int i = 0; i < line.length; i++) {
      final char = line[i];
      if (char == '"') {
        if (inQuotes && i + 1 < line.length && line[i + 1] == '"') {
          cur += '"';
          i++;
        } else {
          inQuotes = !inQuotes;
        }
      } else if (char == delimiter && !inQuotes) {
        result.add(cur.trim());
        cur = '';
      } else {
        cur += char;
      }
    }
    result.add(cur.trim());
    return result;
  }

  static String _cleanToken(String token) {
    var t = token.trim();
    if (t.startsWith('"') || t.startsWith("'")) {
      t = t.substring(1);
    }
    if (t.endsWith('"') || t.endsWith("'")) {
      t = t.substring(0, t.length - 1);
    }
    return t.trim();
  }

  Future<HvfImportSummary> analyzeTsv(String rawTsv) async {
    final cleanData = rawTsv.replaceFirst(RegExp(r'^\ufeff'), '');
    final lines = cleanData.split(RegExp(r'\r?\n')).where((l) => l.trim().isNotEmpty).toList();

    if (lines.length < 2) {
      throw Exception('Data is empty or has no header row.');
    }

    final firstLine = lines.first;
    String delimiter = '\t';
    if (!firstLine.contains('\t') && firstLine.contains(',')) {
      delimiter = ',';
    }

    final headers = parseLine(firstLine, delimiter).map((h) => h.toLowerCase()).toList();
    final dateIdx = headers.indexOf('date');
    final notesIdx = headers.indexOf('notes');
    final peopleIdx = headers.indexOf('tags (people)');
    final placesIdx = headers.indexOf('tags (places)');
    final eventsIdx = headers.indexOf('tags (events)');
    final moodIdx = headers.indexOf('mood');

    if (dateIdx == -1) {
      throw Exception('Required column "Date" not found. Found columns: ${headers.join(", ")}');
    }

    int skippedDupes = 0;
    int skippedInvalid = 0;
    final Set<String> rawMoodsSet = {};
    final List<Map<String, dynamic>> validParsedRows = [];

    // Query existing journal dates
    final existingDatesRows = await _db.rawQuery('SELECT createdAt FROM journals');
    final existingDates = existingDatesRows.map((r) => r['createdAt'] as String).toSet();

    for (int i = 1; i < lines.length; i++) {
      final cols = parseLine(lines[i], delimiter);
      if (cols.length <= dateIdx) {
        skippedInvalid++;
        continue;
      }

      final rawDate = cols[dateIdx];
      final dbDate = parseHowWeFeelDate(rawDate);
      if (dbDate == null) {
        skippedInvalid++;
        continue;
      }

      if (existingDates.contains(dbDate)) {
        skippedDupes++;
        continue;
      }

      final content = notesIdx != -1 && cols.length > notesIdx ? cols[notesIdx] : '';
      final people = peopleIdx != -1 && cols.length > peopleIdx ? cols[peopleIdx] : '';
      final places = placesIdx != -1 && cols.length > placesIdx ? cols[placesIdx] : '';
      final events = eventsIdx != -1 && cols.length > eventsIdx ? cols[eventsIdx] : '';
      final rawMood = moodIdx != -1 && cols.length > moodIdx ? cols[moodIdx] : '';

      final List<String> moodTokens = rawMood.isNotEmpty
          ? rawMood.split(';').map((m) => _cleanToken(m)).where((m) => m.isNotEmpty).toList()
          : [];

      for (final m in moodTokens) {
        rawMoodsSet.add(m);
      }

      validParsedRows.add({
        'dbDate': dbDate,
        'content': content,
        'people': people,
        'places': places,
        'events': events,
        'moods': moodTokens,
      });
    }

    // Auto-match moods with existing tags
    final allMoodTags = await _db.rawQuery('''
      SELECT t.id, t.name, p.name as parentName 
      FROM tags t 
      JOIN tags p ON t.parent_mood_id = p.id 
      WHERE t.type = 'mood' AND t.parent_mood_id IS NOT NULL
    ''');

    final List<Map<String, String>> matchedMoods = [];
    final List<String> unmatchedMoods = [];

    for (final rawMood in rawMoodsSet) {
      final match = allMoodTags.firstWhere(
        (t) => (t['name'] as String).toLowerCase() == rawMood.toLowerCase(),
        orElse: () => {},
      );

      if (match.isNotEmpty) {
        matchedMoods.add({
          'raw': rawMood,
          'tagId': match['id'] as String,
          'tagName': match['name'] as String,
          'parent': match['parentName'] as String,
        });
      } else {
        unmatchedMoods.add(rawMood);
      }
    }

    matchedMoods.sort((a, b) => a['raw']!.compareTo(b['raw']!));
    unmatchedMoods.sort();

    return HvfImportSummary(
      totalRows: lines.length - 1,
      validRows: validParsedRows.length,
      skippedDuplicates: skippedDupes,
      skippedInvalidDate: skippedInvalid,
      unmatchedMoods: unmatchedMoods,
      matchedMoods: matchedMoods,
      parsedRows: validParsedRows,
    );
  }

  /// Derives a sentence-id-prefix → mood-weight-key mapping from
  /// sentence.json itself (each sentence id carries a 2-letter category
  /// prefix whose sentences dominate that mood's weight), so no mood names
  /// are hardcoded here.
  Map<String, String> derivePrefixMap(List<dynamic> sentences) {
    const weightKeys = ['chill', 'happy', 'stress', 'tired'];
    final sums = <String, Map<String, double>>{};
    for (final s in sentences) {
      final id = s['id'] as String? ?? '';
      if (id.length < 2) continue;
      final prefix = id.substring(0, 2);
      final weights = (s['weights'] as Map<String, dynamic>? ?? {});
      final bucket = sums.putIfAbsent(prefix, () => {for (final k in weightKeys) k: 0.0});
      for (final k in weightKeys) {
        bucket[k] = bucket[k]! + ((weights[k] as num?) ?? 0).toDouble();
      }
    }

    final result = <String, String>{};
    sums.forEach((prefix, bucket) {
      String bestKey = weightKeys.first;
      double bestValue = -1;
      bucket.forEach((key, value) {
        if (value > bestValue) {
          bestValue = value;
          bestKey = key;
        }
      });
      if (bestValue > 0) result[prefix] = bestKey;
    });
    return result;
  }

  Future<int> executeImport({
    required List<Map<String, dynamic>> parsedRows,
    required Map<String, String> moodMappings, // rawMood -> targetTagId
    Map<String, String> newMoodCategoryMappings = const {}, // rawMood -> parentMoodId
  }) async {
    const uuid = Uuid();
    int imported = 0;

    // Load sentences for mood sentence generation
    List<dynamic> sentences = [];
    try {
      final sentencesJson = await rootBundle.loadString('assets/data/sentence.json');
      final data = jsonDecode(sentencesJson) as Map<String, dynamic>;
      sentences = (data['sentences'] as List<dynamic>?) ?? [];
    } catch (_) {}

    await _db.transaction((txn) async {
      final resolvedMappings = Map<String, String>.from(moodMappings);
      for (final entry in newMoodCategoryMappings.entries) {
        final rawMood = entry.key.trim();
        final parentId = entry.value;
        if (rawMood.isEmpty || parentId.isEmpty) continue;
        final existing = await txn.rawQuery(
          "SELECT id FROM tags WHERE type = 'mood' AND LOWER(name) = LOWER(?) LIMIT 1",
          [rawMood],
        );
        if (existing.isNotEmpty) {
          resolvedMappings[entry.key] = existing.first['id'] as String;
        } else {
          final newId = uuid.v4();
          final formattedName =
              rawMood[0].toUpperCase() + rawMood.substring(1);
          await txn.insert('tags', {
            'id': newId,
            'name': formattedName,
            'type': 'mood',
            'parent_mood_id': parentId,
          });
          resolvedMappings[entry.key] = newId;
        }
      }

      for (final row in parsedRows) {
        final journalId = uuid.v4();
        final content = row['content'] as String;
        final dbDate = row['dbDate'] as String;
        final moodTokens = (row['moods'] as List<String>?) ?? [];

        // Collect matched tag IDs
        final matchedTagIds = <String>[];
        for (final m in moodTokens) {
          final targetId = resolvedMappings[m];
          if (targetId != null && targetId.isNotEmpty) {
            matchedTagIds.add(targetId);
          }
        }

        // Determine mood sentence
        String? moodSentenceId;
        if (matchedTagIds.isNotEmpty && sentences.isNotEmpty) {
          final parentRes = await txn.rawQuery(
            'SELECT p.name FROM tags t JOIN tags p ON t.parent_mood_id = p.id WHERE t.id = ?',
            [matchedTagIds.first],
          );
          if (parentRes.isNotEmpty) {
            final parentName = (parentRes.first['name'] as String).toLowerCase();
            // Only moods whose parent matches one of the sentence weight keys
            // map to a sentence; the prefix itself is derived from the JSON.
            final prefixByMood = <String, String>{};
            derivePrefixMap(sentences).forEach((prefix, moodKey) {
              prefixByMood[moodKey] = prefix;
            });
            final targetPrefix = prefixByMood[parentName];
            if (targetPrefix != null) {
              final candidates = sentences.where((s) => (s['id'] as String? ?? '').startsWith(targetPrefix)).toList();
              if (candidates.isNotEmpty) {
                candidates.shuffle();
                moodSentenceId = candidates.first['id'] as String?;
              }
            }
          }
        }

        // Encrypt content if key exists
        String finalContent = content;
        if (_crypto.hasKey) {
          finalContent = _crypto.encrypt(content);
        }

        await txn.insert('journals', {
          'id': journalId,
          'content': finalContent,
          'createdAt': dbDate,
          'updatedAt': dbDate,
          'isBookmarked': 0,
          'mood_sentence_id': moodSentenceId,
        });

        imported++;

        // Helper for connectors (people, place, activity)
        Future<void> handleTags(String raw, String type) async {
          if (raw.trim().isEmpty) return;
          final names = raw
              .split(';')
              .map((t) => _cleanToken(t))
              .where((t) => t.isNotEmpty);

          for (final name in names) {
            final existing = await txn.query(
              'tags',
              where: 'name = ? AND type = ?',
              whereArgs: [name, type],
            );
            String tagId;
            if (existing.isNotEmpty) {
              tagId = existing.first['id'] as String;
            } else {
              tagId = uuid.v4();
              await txn.insert('tags', {
                'id': tagId,
                'name': name,
                'type': type,
              });
            }

            await txn.rawInsert(
              'INSERT OR IGNORE INTO journal_tags (journal_id, tag_id) VALUES (?, ?)',
              [journalId, tagId],
            );
          }
        }

        await handleTags(row['people'] as String? ?? '', 'people');
        await handleTags(row['places'] as String? ?? '', 'place');
        await handleTags(row['events'] as String? ?? '', 'activity');

        for (final targetId in matchedTagIds) {
          await txn.rawInsert(
            'INSERT OR IGNORE INTO journal_tags (journal_id, tag_id) VALUES (?, ?)',
            [journalId, targetId],
          );
        }
      }
    });

    return imported;
  }
}
