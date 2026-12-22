import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uuid/uuid.dart';
import '../database/database_service.dart';
import '../database/encryption_service.dart';
import '../models/letter.dart';

class LetterRepository {
  final DatabaseService _dbService;
  final EncryptionService _cryptoService;

  LetterRepository({
    DatabaseService? dbService,
    EncryptionService? cryptoService,
  })  : _dbService = dbService ?? DatabaseService.instance,
        _cryptoService = cryptoService ?? EncryptionService.instance;

  Database get _db => _dbService.db;

  Future<List<Letter>> getAllLetters() async {
    final rows = await _db.query(
      'letters',
      where: 'deletedAt IS NULL',
      orderBy: 'updatedAt DESC',
    );

    return rows.map((r) {
      final item = Letter.fromMap(r);
      final decryptedTitle = _cryptoService.hasKey && _cryptoService.isEncrypted(item.title)
          ? _cryptoService.decrypt(item.title)
          : item.title;
      final decryptedBody = _cryptoService.hasKey && _cryptoService.isEncrypted(item.body)
          ? _cryptoService.decrypt(item.body)
          : item.body;
      return item.copyWith(title: decryptedTitle, body: decryptedBody);
    }).toList();
  }

  Future<Letter?> getLetterById(String id) async {
    final rows = await _db.query(
      'letters',
      where: 'id = ? AND deletedAt IS NULL',
      whereArgs: [id],
    );

    if (rows.isEmpty) return null;
    final item = Letter.fromMap(rows.first);
    final decryptedTitle = _cryptoService.hasKey && _cryptoService.isEncrypted(item.title)
        ? _cryptoService.decrypt(item.title)
        : item.title;
    final decryptedBody = _cryptoService.hasKey && _cryptoService.isEncrypted(item.body)
        ? _cryptoService.decrypt(item.body)
        : item.body;
    return item.copyWith(title: decryptedTitle, body: decryptedBody);
  }

  Future<Letter> createLetter({required String title, required String body}) async {
    final id = const Uuid().v4();
    final now = DateTime.now();

    final storedTitle = _cryptoService.hasKey ? _cryptoService.encrypt(title) : title;
    final storedBody = _cryptoService.hasKey ? _cryptoService.encrypt(body) : body;

    final letter = Letter(
      id: id,
      title: storedTitle,
      body: storedBody,
      createdAt: now,
      updatedAt: now,
    );

    await _db.insert('letters', letter.toMap());
    return letter.copyWith(title: title, body: body);
  }

  Future<void> updateLetter(String id, {required String title, required String body}) async {
    final now = DateTime.now();
    final nowIso = now.toIso8601String();
    final storedTitle = _cryptoService.hasKey ? _cryptoService.encrypt(title) : title;
    final storedBody = _cryptoService.hasKey ? _cryptoService.encrypt(body) : body;

    await _db.update(
      'letters',
      {
        'title': storedTitle,
        'body': storedBody,
        'updatedAt': nowIso,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteLetter(String id) async {
    final now = DateTime.now();
    final nowIso = now.toIso8601String();
    await _db.update(
      'letters',
      {'deletedAt': nowIso},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
