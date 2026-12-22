import 'dart:convert';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../database/database_service.dart';
import '../database/encryption_service.dart';
import '../models/app_settings.dart';

class SettingsRepository {
  final DatabaseService _dbService;
  final EncryptionService _cryptoService;

  SettingsRepository({
    DatabaseService? dbService,
    EncryptionService? cryptoService,
  })  : _dbService = dbService ?? DatabaseService.instance,
        _cryptoService = cryptoService ?? EncryptionService.instance;

  Database get _db => _dbService.db;

  Future<String?> getSetting(String key) async {
    final rows = await _db.query(
      'settings',
      where: 'key = ?',
      whereArgs: [key],
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setSetting(String key, String value) async {
    await _db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteSetting(String key) async {
    await _db.delete('settings', where: 'key = ?', whereArgs: [key]);
  }

  Future<AppSettings> getAllSettings() async {
    final rows = await _db.query('settings');
    final map = <String, String>{};
    for (final row in rows) {
      final key = row['key'] as String;
      final val = row['value'] as String? ?? '';
      map[key] = val;
    }
    return AppSettings(values: map);
  }

  Future<String?> getJournalDraft() async {
    final raw = await getSetting('journal_draft_content');
    if (raw == null || raw.isEmpty) return null;
    if (_cryptoService.hasKey && _cryptoService.isEncrypted(raw)) {
      return _cryptoService.decrypt(raw);
    }
    return raw;
  }

  Future<List<String>> getJournalDraftTags() async {
    final raw = await getSetting('journal_draft_tags');
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> saveJournalDraft({required String content, List<String>? tagIds}) async {
    final stored = _cryptoService.hasKey ? _cryptoService.encrypt(content) : content;
    await setSetting('journal_draft_content', stored);
    if (tagIds != null) {
      await setSetting('journal_draft_tags', jsonEncode(tagIds));
    }
  }

  Future<void> clearJournalDraft() async {
    await deleteSetting('journal_draft_content');
    await deleteSetting('journal_draft_tags');
  }

  Future<String?> getFollowUpDraft(String journalId) async {
    // Check JSON drafts map first (Next.js format)
    final rawMap = await getSetting('follow_up_drafts');
    if (rawMap != null && rawMap.isNotEmpty) {
      try {
        final map = jsonDecode(rawMap) as Map<String, dynamic>;
        if (map.containsKey(journalId)) {
          final entry = map[journalId];
          String content = '';
          if (entry is Map && entry.containsKey('content')) {
            content = entry['content']?.toString() ?? '';
          } else if (entry is String) {
            content = entry;
          }
          if (content.isNotEmpty && _cryptoService.hasKey && _cryptoService.isEncrypted(content)) {
            return _cryptoService.decrypt(content);
          }
          return content;
        }
      } catch (_) {}
    }

    // Fallback to separate key
    final fallback = await getSetting('follow_up_draft_$journalId');
    if (fallback != null && fallback.isNotEmpty) {
      if (_cryptoService.hasKey && _cryptoService.isEncrypted(fallback)) {
        return _cryptoService.decrypt(fallback);
      }
      return fallback;
    }
    return null;
  }

  Future<void> saveFollowUpDraft(String journalId, String content) async {
    final encContent = _cryptoService.hasKey ? _cryptoService.encrypt(content) : content;
    final rawMap = await getSetting('follow_up_drafts');
    Map<String, dynamic> drafts = {};
    if (rawMap != null && rawMap.isNotEmpty) {
      try {
        drafts = Map<String, dynamic>.from(jsonDecode(rawMap) as Map);
      } catch (_) {}
    }
    drafts[journalId] = {
      'content': encContent,
      'savedAt': DateTime.now().millisecondsSinceEpoch,
    };
    await setSetting('follow_up_drafts', jsonEncode(drafts));
    // Clean up legacy separate key if present
    await deleteSetting('follow_up_draft_$journalId');
  }

  Future<void> deleteFollowUpDraft(String journalId) async {
    final rawMap = await getSetting('follow_up_drafts');
    if (rawMap != null && rawMap.isNotEmpty) {
      try {
        final drafts = Map<String, dynamic>.from(jsonDecode(rawMap) as Map);
        if (drafts.containsKey(journalId)) {
          drafts.remove(journalId);
          await setSetting('follow_up_drafts', jsonEncode(drafts));
        }
      } catch (_) {}
    }
    await deleteSetting('follow_up_draft_$journalId');
  }

  Future<bool> isPinEnabled() async {
    final val = await getSetting('security_pin_enabled');
    final hash = await getSetting('security_pin_hash');
    return val == 'true' || (hash != null && hash.isNotEmpty);
  }

  Future<String> getOrCreateEncryptionSalt() async {
    final existing = await getSetting('encryption_salt');
    if (existing != null && existing.isNotEmpty) return existing;
    final salt = _cryptoService.generateSalt();
    await setSetting('encryption_salt', salt);
    return salt;
  }

  /// Enable encryption and migrate all records to encrypted format using Argon2id and AES-256-GCM
  Future<void> enableEncryption(String passphrase) async {
    final salt = await getOrCreateEncryptionSalt();
    final key = _cryptoService.deriveKey(passphrase, salt, kdfAlgorithm: 'argon2id');
    final hash = _cryptoService.hashPassphraseArgon2(passphrase);

    _cryptoService.setKey(key);

    await _db.transaction((txn) async {
      // Migrate journals
      final journals = await txn.query('journals');
      for (final j in journals) {
        final content = j['content'] as String? ?? '';
        if (!_cryptoService.isEncrypted(content) && content.isNotEmpty) {
          final encrypted = _cryptoService.encrypt(content, key);
          await txn.update(
            'journals',
            {'content': encrypted},
            where: 'id = ?',
            whereArgs: [j['id']],
          );
        }
      }

      // Migrate follow-ups
      final followUps = await txn.query('follow_ups');
      for (final f in followUps) {
        final content = f['content'] as String? ?? '';
        if (!_cryptoService.isEncrypted(content) && content.isNotEmpty) {
          final encrypted = _cryptoService.encrypt(content, key);
          await txn.update(
            'follow_ups',
            {'content': encrypted},
            where: 'id = ?',
            whereArgs: [f['id']],
          );
        }
      }

      // Migrate letters
      final letters = await txn.query('letters');
      for (final l in letters) {
        final title = l['title'] as String? ?? '';
        final body = l['body'] as String? ?? '';
        final encTitle = !_cryptoService.isEncrypted(title) && title.isNotEmpty
            ? _cryptoService.encrypt(title, key)
            : title;
        final encBody = !_cryptoService.isEncrypted(body) && body.isNotEmpty
            ? _cryptoService.encrypt(body, key)
            : body;

        await txn.update(
          'letters',
          {'title': encTitle, 'body': encBody},
          where: 'id = ?',
          whereArgs: [l['id']],
        );
      }

      // Migrate draft
      final draftRow = await txn.query('settings', where: 'key = ?', whereArgs: ['journal_draft_content']);
      if (draftRow.isNotEmpty) {
        final draftVal = draftRow.first['value'] as String? ?? '';
        if (!_cryptoService.isEncrypted(draftVal) && draftVal.isNotEmpty) {
          await txn.update(
            'settings',
            {'value': _cryptoService.encrypt(draftVal, key)},
            where: 'key = ?',
            whereArgs: ['journal_draft_content'],
          );
        }
      }

      // Migrate follow-up drafts
      final fuDraftsRow = await txn.query('settings', where: 'key = ?', whereArgs: ['follow_up_drafts']);
      if (fuDraftsRow.isNotEmpty) {
        final raw = fuDraftsRow.first['value'] as String? ?? '';
        if (raw.isNotEmpty) {
          try {
            final drafts = Map<String, dynamic>.from(jsonDecode(raw) as Map);
            final migrated = <String, dynamic>{};
            for (final e in drafts.entries) {
              final val = e.value;
              if (val is Map) {
                final c = val['content']?.toString() ?? '';
                if (c.isNotEmpty && !_cryptoService.isEncrypted(c)) {
                  migrated[e.key] = {...val, 'content': _cryptoService.encrypt(c, key)};
                } else {
                  migrated[e.key] = val;
                }
              } else if (val is String && val.isNotEmpty && !_cryptoService.isEncrypted(val)) {
                migrated[e.key] = {'content': _cryptoService.encrypt(val, key), 'savedAt': DateTime.now().millisecondsSinceEpoch};
              } else {
                migrated[e.key] = val;
              }
            }
            await txn.update(
              'settings',
              {'value': jsonEncode(migrated)},
              where: 'key = ?',
              whereArgs: ['follow_up_drafts'],
            );
          } catch (_) {}
        }
      }

      // Save settings (both formats for compatibility)
      await txn.insert('settings', {'key': 'security_pin_enabled', 'value': 'true'}, conflictAlgorithm: ConflictAlgorithm.replace);
      await txn.insert('settings', {'key': 'security_pin_hash', 'value': hash}, conflictAlgorithm: ConflictAlgorithm.replace);
      await txn.insert('settings', {'key': 'encryption_salt', 'value': salt}, conflictAlgorithm: ConflictAlgorithm.replace);
      await txn.insert('settings', {'key': 'kdf_algorithm', 'value': 'argon2id'}, conflictAlgorithm: ConflictAlgorithm.replace);
      await txn.insert('settings', {'key': 'vault_locked', 'value': 'false'}, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  /// Verify passphrase against stored hash (supporting Argon2 and SHA-256 fallback).
  /// Automatically and atomically upgrades legacy PBKDF2 keys and SHA-256 hashes to Argon2id.
  Future<bool> verifyPassphrase(String passphrase) async {
    final salt = await getSetting('encryption_salt');
    final storedHash = await getSetting('security_pin_hash');
    if (storedHash == null || storedHash.isEmpty) return false;

    final isValid = _cryptoService.verifyStoredPassphrase(passphrase, storedHash, salt);
    if (!isValid) return false;

    if (salt != null && salt.isNotEmpty) {
      final currentKdf = await getSetting('kdf_algorithm');

      if (currentKdf != 'argon2id') {
        // Transparent atomic migration from legacy PBKDF2 to Argon2id
        final oldKey = _cryptoService.deriveKeyPBKDF2(passphrase, salt);
        final newKey = _cryptoService.deriveKeyArgon2(passphrase, salt);
        final newHash = _cryptoService.hashPassphraseArgon2(passphrase);

        await _db.transaction((txn) async {
          // Re-encrypt journals
          final journals = await txn.query('journals');
          for (final j in journals) {
            final content = j['content'] as String? ?? '';
            if (_cryptoService.isEncrypted(content)) {
              final decrypted = _cryptoService.decrypt(content, oldKey);
              final reEncrypted = _cryptoService.encrypt(decrypted, newKey);
              await txn.update(
                'journals',
                {'content': reEncrypted},
                where: 'id = ?',
                whereArgs: [j['id']],
              );
            }
          }

          // Re-encrypt follow-ups
          final followUps = await txn.query('follow_ups');
          for (final f in followUps) {
            final content = f['content'] as String? ?? '';
            if (_cryptoService.isEncrypted(content)) {
              final decrypted = _cryptoService.decrypt(content, oldKey);
              final reEncrypted = _cryptoService.encrypt(decrypted, newKey);
              await txn.update(
                'follow_ups',
                {'content': reEncrypted},
                where: 'id = ?',
                whereArgs: [f['id']],
              );
            }
          }

          // Re-encrypt letters
          final letters = await txn.query('letters');
          for (final l in letters) {
            final title = l['title'] as String? ?? '';
            final body = l['body'] as String? ?? '';
            final decTitle = _cryptoService.isEncrypted(title) ? _cryptoService.decrypt(title, oldKey) : title;
            final decBody = _cryptoService.isEncrypted(body) ? _cryptoService.decrypt(body, oldKey) : body;

            final encTitle = decTitle.isNotEmpty ? _cryptoService.encrypt(decTitle, newKey) : decTitle;
            final encBody = decBody.isNotEmpty ? _cryptoService.encrypt(decBody, newKey) : decBody;

            await txn.update(
              'letters',
              {'title': encTitle, 'body': encBody},
              where: 'id = ?',
              whereArgs: [l['id']],
            );
          }

          // Re-encrypt draft
          final draftRow = await txn.query('settings', where: 'key = ?', whereArgs: ['journal_draft_content']);
          if (draftRow.isNotEmpty) {
            final draftVal = draftRow.first['value'] as String? ?? '';
            if (_cryptoService.isEncrypted(draftVal)) {
              final dec = _cryptoService.decrypt(draftVal, oldKey);
              await txn.update(
                'settings',
                {'value': _cryptoService.encrypt(dec, newKey)},
                where: 'key = ?',
                whereArgs: ['journal_draft_content'],
              );
            }
          }

          // Re-encrypt follow-up drafts
          final fuDraftsRow = await txn.query('settings', where: 'key = ?', whereArgs: ['follow_up_drafts']);
          if (fuDraftsRow.isNotEmpty) {
            final raw = fuDraftsRow.first['value'] as String? ?? '';
            if (raw.isNotEmpty) {
              try {
                final drafts = Map<String, dynamic>.from(jsonDecode(raw) as Map);
                final updated = <String, dynamic>{};
                for (final e in drafts.entries) {
                  final val = e.value;
                  if (val is Map) {
                    final c = val['content']?.toString() ?? '';
                    if (_cryptoService.isEncrypted(c)) {
                      final dec = _cryptoService.decrypt(c, oldKey);
                      updated[e.key] = {...val, 'content': _cryptoService.encrypt(dec, newKey)};
                    } else {
                      updated[e.key] = val;
                    }
                  } else {
                    updated[e.key] = val;
                  }
                }
                await txn.update(
                  'settings',
                  {'value': jsonEncode(updated)},
                  where: 'key = ?',
                  whereArgs: ['follow_up_drafts'],
                );
              } catch (_) {}
            }
          }

          // Upgrade hashes and record algorithm
          await txn.insert('settings', {'key': 'security_pin_hash', 'value': newHash}, conflictAlgorithm: ConflictAlgorithm.replace);
          await txn.insert('settings', {'key': 'kdf_algorithm', 'value': 'argon2id'}, conflictAlgorithm: ConflictAlgorithm.replace);
        });

        // Zero out old key buffer
        oldKey.fillRange(0, oldKey.length, 0);
        _cryptoService.setKey(newKey);
      } else {
        // Already Argon2id! Just derive and set key
        final key = _cryptoService.deriveKeyArgon2(passphrase, salt);
        _cryptoService.setKey(key);

        // If stored hash was still legacy SHA-256 for any reason, upgrade it to Argon2id
        if (!storedHash.startsWith(r'$argon2')) {
          final newHash = _cryptoService.hashPassphraseArgon2(passphrase);
          await setSetting('security_pin_hash', newHash);
        }
      }
      return true;
    }
    return false;
  }

  /// Disable encryption and decrypt all records back to plaintext
  Future<bool> disableEncryption(String passphrase) async {
    final valid = await verifyPassphrase(passphrase);
    if (!valid) return false;

    final key = _cryptoService.getKey()!;

    await _db.transaction((txn) async {
      // Decrypt journals
      final journals = await txn.query('journals');
      for (final j in journals) {
        final content = j['content'] as String? ?? '';
        if (_cryptoService.isEncrypted(content)) {
          final decrypted = _cryptoService.decrypt(content, key);
          await txn.update(
            'journals',
            {'content': decrypted},
            where: 'id = ?',
            whereArgs: [j['id']],
          );
        }
      }

      // Decrypt follow-ups
      final followUps = await txn.query('follow_ups');
      for (final f in followUps) {
        final content = f['content'] as String? ?? '';
        if (_cryptoService.isEncrypted(content)) {
          final decrypted = _cryptoService.decrypt(content, key);
          await txn.update(
            'follow_ups',
            {'content': decrypted},
            where: 'id = ?',
            whereArgs: [f['id']],
          );
        }
      }

      // Decrypt letters
      final letters = await txn.query('letters');
      for (final l in letters) {
        final title = l['title'] as String? ?? '';
        final body = l['body'] as String? ?? '';
        final decTitle = _cryptoService.isEncrypted(title) ? _cryptoService.decrypt(title, key) : title;
        final decBody = _cryptoService.isEncrypted(body) ? _cryptoService.decrypt(body, key) : body;

        await txn.update(
          'letters',
          {'title': decTitle, 'body': decBody},
          where: 'id = ?',
          whereArgs: [l['id']],
        );
      }

      // Decrypt draft
      final draftRow = await txn.query('settings', where: 'key = ?', whereArgs: ['journal_draft_content']);
      if (draftRow.isNotEmpty) {
        final draftVal = draftRow.first['value'] as String? ?? '';
        if (_cryptoService.isEncrypted(draftVal)) {
          await txn.update(
            'settings',
            {'value': _cryptoService.decrypt(draftVal, key)},
            where: 'key = ?',
            whereArgs: ['journal_draft_content'],
          );
        }
      }

      // Decrypt follow-up drafts
      final fuDraftsRow = await txn.query('settings', where: 'key = ?', whereArgs: ['follow_up_drafts']);
      if (fuDraftsRow.isNotEmpty) {
        final raw = fuDraftsRow.first['value'] as String? ?? '';
        if (raw.isNotEmpty) {
          try {
            final drafts = Map<String, dynamic>.from(jsonDecode(raw) as Map);
            final decrypted = <String, dynamic>{};
            for (final e in drafts.entries) {
              final val = e.value;
              if (val is Map) {
                final c = val['content']?.toString() ?? '';
                if (_cryptoService.isEncrypted(c)) {
                  decrypted[e.key] = {...val, 'content': _cryptoService.decrypt(c, key)};
                } else {
                  decrypted[e.key] = val;
                }
              } else if (val is String && _cryptoService.isEncrypted(val)) {
                decrypted[e.key] = {'content': _cryptoService.decrypt(val, key), 'savedAt': DateTime.now().millisecondsSinceEpoch};
              } else {
                decrypted[e.key] = val;
              }
            }
            await txn.update(
              'settings',
              {'value': jsonEncode(decrypted)},
              where: 'key = ?',
              whereArgs: ['follow_up_drafts'],
            );
          } catch (_) {}
        }
      }

      await txn.delete('settings', where: 'key = ?', whereArgs: ['security_pin_enabled']);
      await txn.delete('settings', where: 'key = ?', whereArgs: ['security_pin_hash']);
      await txn.delete('settings', where: 'key = ?', whereArgs: ['kdf_algorithm']);
      await txn.delete('settings', where: 'key = ?', whereArgs: ['vault_locked']);
      await txn.delete('settings', where: 'key = ?', whereArgs: ['encryption_salt']);
    });

    _cryptoService.clearKey();
    return true;
  }
}
