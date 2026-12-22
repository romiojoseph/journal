import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uuid/uuid.dart';
import '../utils/platform_utils.dart';

class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  Database? _db;
  String? _storagePath;
  String? _dbPath;

  Database get db {
    if (_db == null) {
      throw StateError(
        'DatabaseService has not been initialized. Call initialize() first.',
      );
    }
    return _db!;
  }

  String get storagePath =>
      _storagePath ?? p.join(_resolveStorageDirectory().path, 'storage');
  String get dbPath => _dbPath ?? p.join(storagePath, 'journal.db');

  /// Resolves the storage base directory.
  ///
  /// Prefers an existing `<cwd>/storage` (dev / normal launches), then an
  /// existing `<exe-dir>/storage` (launched via shortcut from another cwd),
  /// and finally defaults to creating `<cwd>/storage`.
  Directory _resolveStorageDirectory() {
    final cwdStorage = Directory(p.join(Directory.current.path, 'storage'));
    if (cwdStorage.existsSync()) return Directory(Directory.current.path);

    final exeDir = p.dirname(Platform.resolvedExecutable);
    final exeStorage = Directory(p.join(exeDir, 'storage'));
    if (exeStorage.existsSync()) return Directory(exeDir);

    return Directory.current;
  }

  Future<void> initialize() async {
    if (_db != null) return;

    if (AppPlatform.isDesktop) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    // Determine storage location
    final baseDir = _resolveStorageDirectory();
    final currentDirStorage = Directory(p.join(baseDir.path, 'storage'));
    if (!currentDirStorage.existsSync()) {
      currentDirStorage.createSync(recursive: true);
    }
    _storagePath = currentDirStorage.path;
    _dbPath = p.join(_storagePath!, 'journal.db');

    final bool isNewDb = !File(_dbPath!).existsSync();

    _db = await openDatabase(
      _dbPath!,
      version: 1,
      onCreate: (db, version) async {
        await _createTables(db);
      },
      onOpen: (db) async {
        await _createTables(db);
        if (isNewDb) {
          await _seedInitialData(db);
        }
      },
    );

    // Standard silent SQLite maintenance: optimize query planner and reclaim unused disk space
    await _performMaintenance();
  }

  Future<void> _createTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS journals (
        id TEXT PRIMARY KEY,
        content TEXT NOT NULL,
        createdAt DATETIME DEFAULT CURRENT_TIMESTAMP,
        updatedAt DATETIME DEFAULT CURRENT_TIMESTAMP,
        deletedAt DATETIME,
        isBookmarked BOOLEAN DEFAULT 0,
        quoted_journal_id TEXT,
        quoted_follow_up_id TEXT,
        mood_sentence_id TEXT,
        FOREIGN KEY (quoted_journal_id) REFERENCES journals (id) ON DELETE SET NULL,
        FOREIGN KEY (quoted_follow_up_id) REFERENCES follow_ups (id) ON DELETE SET NULL
      );
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS tags (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        description TEXT,
        color TEXT,
        parent_mood_id TEXT,
        CONSTRAINT unique_tag_name_type UNIQUE (name, type),
        FOREIGN KEY (parent_mood_id) REFERENCES tags (id) ON DELETE SET NULL
      );
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS journal_tags (
        journal_id TEXT,
        tag_id TEXT,
        PRIMARY KEY (journal_id, tag_id),
        FOREIGN KEY (journal_id) REFERENCES journals (id) ON DELETE CASCADE,
        FOREIGN KEY (tag_id) REFERENCES tags (id) ON DELETE CASCADE
      );
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS follow_ups (
        id TEXT PRIMARY KEY,
        journal_id TEXT NOT NULL,
        content TEXT NOT NULL,
        createdAt DATETIME DEFAULT CURRENT_TIMESTAMP,
        updatedAt DATETIME DEFAULT CURRENT_TIMESTAMP,
        deletedAt DATETIME,
        FOREIGN KEY (journal_id) REFERENCES journals (id) ON DELETE CASCADE
      );
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS settings (
        key TEXT PRIMARY KEY,
        value TEXT
      );
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS letters (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        body TEXT NOT NULL DEFAULT '',
        createdAt DATETIME DEFAULT CURRENT_TIMESTAMP,
        updatedAt DATETIME DEFAULT CURRENT_TIMESTAMP,
        deletedAt DATETIME
      );
    ''');

    await db.execute('DROP TABLE IF EXISTS sync_changes;');

    // Ensure server_session_id exists in settings
    final sessionRow = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: ['server_session_id'],
    );
    if (sessionRow.isEmpty) {
      final sessionId = const Uuid().v4();
      await db.insert('settings', {
        'key': 'server_session_id',
        'value': sessionId,
      });
    }

    // Schema migrations for databases migrated from Next.js or earlier versions.
    // CREATE TABLE IF NOT EXISTS does not alter existing tables, so we check
    // the live schema and add any missing columns non-destructively.
    final journalColumns = (await db.rawQuery(
      'PRAGMA table_info(journals)',
    )).map((r) => r['name'] as String).toSet();
    if (!journalColumns.contains('deletedAt')) {
      await db.execute('ALTER TABLE journals ADD COLUMN deletedAt DATETIME');
    }
    if (!journalColumns.contains('mood_sentence_id')) {
      await db.execute('ALTER TABLE journals ADD COLUMN mood_sentence_id TEXT');
    }
    if (!journalColumns.contains('quoted_journal_id')) {
      await db.execute(
        'ALTER TABLE journals ADD COLUMN quoted_journal_id TEXT',
      );
    }
    if (!journalColumns.contains('quoted_follow_up_id')) {
      await db.execute(
        'ALTER TABLE journals ADD COLUMN quoted_follow_up_id TEXT',
      );
    }
    if (!journalColumns.contains('isBookmarked')) {
      await db.execute(
        'ALTER TABLE journals ADD COLUMN isBookmarked BOOLEAN DEFAULT 0',
      );
    }

    final followUpColumns = (await db.rawQuery(
      'PRAGMA table_info(follow_ups)',
    )).map((r) => r['name'] as String).toSet();
    if (!followUpColumns.contains('deletedAt')) {
      await db.execute('ALTER TABLE follow_ups ADD COLUMN deletedAt DATETIME');
    }

    final letterColumns = (await db.rawQuery(
      'PRAGMA table_info(letters)',
    )).map((r) => r['name'] as String).toSet();
    if (!letterColumns.contains('deletedAt')) {
      await db.execute('ALTER TABLE letters ADD COLUMN deletedAt DATETIME');
    }

    // Create indexes after schema migrations so migrated Next.js DBs have all columns.
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_journals_feed ON journals(deletedAt, createdAt DESC);
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_journals_bookmarked ON journals(isBookmarked, createdAt DESC);
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_journals_quoted_journal_id ON journals(quoted_journal_id);
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_journal_tags_tag_id ON journal_tags(tag_id);
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_follow_ups_journal_id ON follow_ups(journal_id, deletedAt, createdAt);
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_tags_type ON tags(type);
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_letters_feed ON letters(deletedAt, updatedAt DESC);
    ''');

    // Migrate legacy camelCase security settings to canonical snake_case keys.
    for (final pair in const [
      ('securityPinEnabled', 'security_pin_enabled'),
      ('securityPinHash', 'security_pin_hash'),
    ]) {
      final legacy = await db.query(
        'settings',
        where: 'key = ?',
        whereArgs: [pair.$1],
      );
      if (legacy.isNotEmpty) {
        final canonical = await db.query(
          'settings',
          where: 'key = ?',
          whereArgs: [pair.$2],
        );
        if (canonical.isEmpty) {
          await db.insert('settings', {
            'key': pair.$2,
            'value': legacy.first['value'],
          });
        }
        await db.delete('settings', where: 'key = ?', whereArgs: [pair.$1]);
      }
    }

    // Normalize any existing lowercase tag names to start with an uppercase letter.
    final tagRows = await db.query('tags', columns: ['id', 'name', 'type']);
    for (final row in tagRows) {
      final id = row['id']?.toString();
      final type = row['type']?.toString();
      final name = (row['name']?.toString() ?? '').trim();
      if (id == null || type == null || name.isEmpty) continue;
      if (name[0] != name[0].toUpperCase()) {
        final formatted = name[0].toUpperCase() + name.substring(1);
        final existing = await db.rawQuery(
          'SELECT id FROM tags WHERE LOWER(name) = LOWER(?) AND type = ? AND id != ? LIMIT 1',
          [formatted, type, id],
        );
        if (existing.isNotEmpty) {
          final targetId = existing.first['id']?.toString() ?? '';
          if (targetId.isEmpty) continue;
          await db.transaction((txn) async {
            final links = await txn.query(
              'journal_tags',
              where: 'tag_id = ?',
              whereArgs: [id],
            );
            for (final link in links) {
              await txn.rawInsert(
                'INSERT OR IGNORE INTO journal_tags (journal_id, tag_id) VALUES (?, ?)',
                [link['journal_id']?.toString(), targetId],
              );
            }
            await txn.delete('journal_tags', where: 'tag_id = ?', whereArgs: [id]);
            await txn.delete('tags', where: 'id = ?', whereArgs: [id]);
          });
        } else {
          await db.update(
            'tags',
            {'name': formatted},
            where: 'id = ?',
            whereArgs: [id],
          );
        }
      }
    }
  }

  Future<void> _seedInitialData(Database db) async {
    try {
      final countRes = await db.rawQuery('SELECT COUNT(*) as count FROM tags');
      final count = countRes.isNotEmpty
          ? countRes.first['count'] as int?
          : null;
      if (count != null && count > 0) return;

      const uuid = Uuid();

      // Seed simple tags (activities, people, places)
      final simpleFiles = [
        {
          'file': 'assets/data/activities.json',
          'key': 'activities',
          'type': 'activity',
        },
        {'file': 'assets/data/people.json', 'key': 'people', 'type': 'people'},
        {'file': 'assets/data/places.json', 'key': 'places', 'type': 'place'},
      ];

      for (final item in simpleFiles) {
        try {
          final jsonString = await rootBundle.loadString(item['file']!);
          final data = jsonDecode(jsonString) as Map<String, dynamic>;
          final tagList = (data[item['key']] as List<dynamic>?) ?? [];
          for (final tag in tagList) {
            await db.rawInsert(
              'INSERT OR IGNORE INTO tags (id, name, type) VALUES (?, ?, ?)',
              [uuid.v4(), tag.toString(), item['type']],
            );
          }
        } catch (e) {
          debugPrint('Error loading ${item['file']}: $e');
        }
      }

      // Seed moods
      try {
        final moodsString = await rootBundle.loadString(
          'assets/data/moods.json',
        );
        final moodsData = jsonDecode(moodsString) as Map<String, dynamic>;
        final moodsList = (moodsData['moods'] as List<dynamic>?) ?? [];

        for (final m in moodsList) {
          final moodMap = m as Map<String, dynamic>;
          final parentId = uuid.v4();
          final parentName = moodMap['name'] as String;
          final description = moodMap['emotionDescription'] as String?;
          final color = moodMap['color'] as String?;

          await db.rawInsert(
            'INSERT OR IGNORE INTO tags (id, name, type, description, color) VALUES (?, ?, ?, ?, ?)',
            [parentId, parentName, 'mood', description, color],
          );

          // Get actual parent ID from DB
          final parentRow = await db.query(
            'tags',
            where: "name = ? AND type = 'mood' AND parent_mood_id IS NULL",
            whereArgs: [parentName],
          );

          final actualParentId = parentRow.isNotEmpty
              ? parentRow.first['id'] as String
              : parentId;
          final childTags = (moodMap['tags'] as List<dynamic>?) ?? [];
          for (final child in childTags) {
            await db.rawInsert(
              'INSERT OR IGNORE INTO tags (id, name, type, parent_mood_id) VALUES (?, ?, ?, ?)',
              [uuid.v4(), child.toString(), 'mood', actualParentId],
            );
          }
        }
      } catch (e) {
        debugPrint('Error seeding moods: $e');
      }
    } catch (e) {
      debugPrint('Error in _seedInitialData: $e');
    }
  }

  /// Open the storage folder in Windows Explorer
  Future<void> openStorageFolder() async {
    if (Platform.isWindows) {
      await Process.run('explorer.exe', [storagePath]);
    } else if (Platform.isMacOS) {
      await Process.run('open', [storagePath]);
    } else if (Platform.isLinux) {
      await Process.run('xdg-open', [storagePath]);
    }
  }

  /// Standard silent SQLite maintenance to reclaim unused disk space and optimize queries.
  Future<void> _performMaintenance() async {
    try {
      await _db?.execute('PRAGMA auto_vacuum = INCREMENTAL;');
      await _db?.execute('PRAGMA optimize;');
      await _db?.execute('PRAGMA incremental_vacuum;');

      final res = await _db?.rawQuery('PRAGMA freelist_count;');
      final freePages = res != null && res.isNotEmpty
          ? (res.first.values.first as int? ?? 0)
          : 0;

      if (freePages > 0) {
        await _db?.execute('VACUUM;');
      }
    } catch (e) {
      debugPrint('Database maintenance skipped: $e');
    }
  }

}
