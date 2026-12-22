import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uuid/uuid.dart';
import '../database/database_service.dart';
import '../database/encryption_service.dart';
import '../models/follow_up.dart';

class FollowUpRepository {
  final DatabaseService _dbService;
  final EncryptionService _cryptoService;

  FollowUpRepository({
    DatabaseService? dbService,
    EncryptionService? cryptoService,
  })  : _dbService = dbService ?? DatabaseService.instance,
        _cryptoService = cryptoService ?? EncryptionService.instance;

  Database get _db => _dbService.db;

  Future<List<FollowUp>> getFollowUpsForJournal(String journalId) async {
    final rows = await _db.query(
      'follow_ups',
      where: 'journal_id = ? AND deletedAt IS NULL',
      whereArgs: [journalId],
      orderBy: 'createdAt ASC',
    );

    return rows.map((r) {
      final item = FollowUp.fromMap(r);
      final decryptedContent = _cryptoService.hasKey && _cryptoService.isEncrypted(item.content)
          ? _cryptoService.decrypt(item.content)
          : item.content;
      return item.copyWith(content: decryptedContent);
    }).toList();
  }

  Future<FollowUp?> getFollowUpById(String id) async {
    final rows = await _db.query(
      'follow_ups',
      where: 'id = ? AND deletedAt IS NULL',
      whereArgs: [id],
    );

    if (rows.isEmpty) return null;
    final item = FollowUp.fromMap(rows.first);
    final decryptedContent = _cryptoService.hasKey && _cryptoService.isEncrypted(item.content)
        ? _cryptoService.decrypt(item.content)
        : item.content;
    return item.copyWith(content: decryptedContent);
  }

  Future<FollowUp> createFollowUp(String journalId, String content) async {
    final id = const Uuid().v4();
    final now = DateTime.now();

    final storedContent = _cryptoService.hasKey
        ? _cryptoService.encrypt(content)
        : content;

    final followUp = FollowUp(
      id: id,
      journalId: journalId,
      content: storedContent,
      createdAt: now,
      updatedAt: now,
    );

    try {
      await _db.insert('follow_ups', followUp.toMap());
      return followUp.copyWith(content: content);
    } catch (e) {
      // Legacy Next.js DBs have `follow_ups.id` as INTEGER PRIMARY KEY, which
      // rejects UUID strings with a SQLite datatype mismatch.
      if (e.toString().contains('datatype mismatch')) {
        final map = followUp.toMap()..remove('id');
        final rowId = await _db.insert('follow_ups', map);
        return FollowUp(
          id: rowId.toString(),
          journalId: journalId,
          content: content,
          createdAt: now,
          updatedAt: now,
        );
      }
      rethrow;
    }
  }

  Future<void> updateFollowUp(String id, String content) async {
    final now = DateTime.now();
    final nowIso = now.toIso8601String();
    final storedContent = _cryptoService.hasKey
        ? _cryptoService.encrypt(content)
        : content;

    await _db.update(
      'follow_ups',
      {
        'content': storedContent,
        'updatedAt': nowIso,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteFollowUp(String id) async {
    final now = DateTime.now();
    final nowIso = now.toIso8601String();
    await _db.update(
      'follow_ups',
      {'deletedAt': nowIso},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
