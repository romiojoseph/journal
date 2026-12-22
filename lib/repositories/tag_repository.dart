import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uuid/uuid.dart';
import '../database/database_service.dart';
import '../models/tag.dart';

class TagRepository {
  final DatabaseService _dbService;

  TagRepository([DatabaseService? dbService])
      : _dbService = dbService ?? DatabaseService.instance;

  Database get _db => _dbService.db;

  Future<List<Tag>> getAllTags() async {
    final rows = await _db.query('tags', orderBy: 'name ASC');
    return rows.map((r) => Tag.fromMap(r)).toList();
  }

  Future<TagCollection> getTagCollection() async {
    final allTags = await getAllTags();

    // Moods: parent moods and their child tags
    final parentMoods = allTags.where((t) => t.type == 'mood' && t.parentMoodId == null).toList();
    final childMoods = allTags.where((t) => t.type == 'mood' && t.parentMoodId != null).toList();

    final List<MoodCategory> moodCategories = [];
    for (final parent in parentMoods) {
      final children = childMoods.where((c) => c.parentMoodId == parent.id).toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

      moodCategories.add(MoodCategory(
        id: parent.id,
        name: parent.name,
        description: parent.description,
        color: parent.color,
        childTags: children,
      ));
    }

    final activities = allTags.where((t) => t.type == 'activity').toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    final people = allTags.where((t) => t.type == 'people').toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    final places = allTags.where((t) => t.type == 'place').toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    return TagCollection(
      moods: moodCategories,
      activities: activities,
      people: people,
      places: places,
      rawTags: allTags,
    );
  }

  Future<Tag> createTag({
    required String name,
    required String type,
    String? description,
    String? color,
    String? parentMoodId,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('Tag name cannot be empty.');
    }
    final formattedName =
        trimmedName[0].toUpperCase() + trimmedName.substring(1);
    final normalizedType = type.trim().toLowerCase();

    final existing = await _db.rawQuery(
      'SELECT id, name FROM tags WHERE LOWER(name) = LOWER(?) AND type = ? LIMIT 1',
      [formattedName, normalizedType],
    );
    if (existing.isNotEmpty) {
      throw StateError('Tag "${existing.first['name']}" already exists.');
    }

    final tableInfo = await _db.rawQuery('PRAGMA table_info(tags)');
    final idCol = tableInfo.where((c) => c['name'] == 'id').firstOrNull;
    final isIntegerId =
        (idCol?['type']?.toString().toUpperCase() ?? '').contains('INT');

    if (isIntegerId) {
      final map = <String, Object?>{
        'name': formattedName,
        'type': normalizedType,
        'description': description,
        'color': color,
        'parent_mood_id': parentMoodId != null
            ? (int.tryParse(parentMoodId) ?? parentMoodId)
            : null,
      };
      final insertedId = await _db.insert(
        'tags',
        map,
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
      return Tag(
        id: insertedId.toString(),
        name: formattedName,
        type: normalizedType,
        description: description,
        color: color,
        parentMoodId: parentMoodId,
      );
    }

    final id = const Uuid().v4();
    final tag = Tag(
      id: id,
      name: formattedName,
      type: normalizedType,
      description: description,
      color: color,
      parentMoodId: parentMoodId,
    );

    await _db.insert('tags', tag.toMap(), conflictAlgorithm: ConflictAlgorithm.abort);
    return tag;
  }

  Future<void> updateTag(Tag tag) async {
    final trimmedName = tag.name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError('Tag name cannot be empty.');
    }
    final formattedName =
        trimmedName[0].toUpperCase() + trimmedName.substring(1);

    final existing = await _db.rawQuery(
      'SELECT id, name FROM tags WHERE LOWER(name) = LOWER(?) AND type = ? AND id != ? LIMIT 1',
      [formattedName, tag.type, tag.id],
    );
    if (existing.isNotEmpty) {
      throw StateError('Tag "${existing.first['name']}" already exists.');
    }

    await _db.update(
      'tags',
      tag.copyWith(name: formattedName).toMap(),
      where: 'id = ?',
      whereArgs: [tag.id],
    );
  }

  Future<void> deleteTag(String id) async {
    await _db.transaction((txn) async {
      await txn.delete('journal_tags', where: 'tag_id = ?', whereArgs: [id]);
      // If this was a parent mood, delete or unlink child tags
      await txn.delete('tags', where: 'parent_mood_id = ?', whereArgs: [id]);
      await txn.delete('tags', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<List<Tag>> getTagsForJournal(String journalId) async {
    final rows = await _db.rawQuery('''
      SELECT t.* FROM tags t
      JOIN journal_tags jt ON t.id = jt.tag_id
      WHERE jt.journal_id = ?
      ORDER BY t.name ASC
    ''', [journalId]);
    return rows.map((r) => Tag.fromMap(r)).toList();
  }

  Future<int> countJournalsWithTag(String tagId) async {
    final res = await _db.rawQuery('SELECT COUNT(*) as count FROM journal_tags WHERE tag_id = ?', [tagId]);
    return res.isNotEmpty ? (res.first['count'] as int? ?? 0) : 0;
  }

  Future<void> moveEmotionTag(String emotionTagId, String targetParentMoodId) async {
    await _db.update(
      'tags',
      {'parent_mood_id': targetParentMoodId},
      where: "id = ? AND type = 'mood' AND parent_mood_id IS NOT NULL",
      whereArgs: [emotionTagId],
    );
  }

  Future<Map<String, int>> getMergePreview(String sourceTagId, String targetTagId) async {
    final sourceLinksRes = await _db.rawQuery('SELECT COUNT(*) as c FROM journal_tags WHERE tag_id = ?', [sourceTagId]);
    final sourceLinks = sourceLinksRes.isNotEmpty ? (sourceLinksRes.first['c'] as int? ?? 0) : 0;

    final targetLinksRes = await _db.rawQuery('SELECT COUNT(*) as c FROM journal_tags WHERE tag_id = ?', [targetTagId]);
    final targetLinks = targetLinksRes.isNotEmpty ? (targetLinksRes.first['c'] as int? ?? 0) : 0;

    final overlapRes = await _db.rawQuery('''
      SELECT COUNT(*) as c FROM journal_tags a
      JOIN journal_tags b ON a.journal_id = b.journal_id
      WHERE a.tag_id = ? AND b.tag_id = ?
    ''', [sourceTagId, targetTagId]);
    final overlap = overlapRes.isNotEmpty ? (overlapRes.first['c'] as int? ?? 0) : 0;

    return {
      'sourceLinks': sourceLinks,
      'targetLinks': targetLinks,
      'overlap': overlap,
      'totalAfter': targetLinks + sourceLinks - overlap,
    };
  }

  Future<void> mergeEmotionTags(String sourceTagId, String targetTagId) async {
    await _db.transaction((txn) async {
      final affectedJournals = await txn.query('journal_tags', where: 'tag_id = ?', whereArgs: [sourceTagId]);
      for (final row in affectedJournals) {
        final journalId = row['journal_id']?.toString() ?? '';
        await txn.rawInsert('INSERT OR IGNORE INTO journal_tags (journal_id, tag_id) VALUES (?, ?)', [journalId, targetTagId]);
      }
      await txn.delete('journal_tags', where: 'tag_id = ?', whereArgs: [sourceTagId]);
      await txn.delete('tags', where: "id = ? AND type = 'mood' AND parent_mood_id IS NOT NULL", whereArgs: [sourceTagId]);
    });
  }
}

