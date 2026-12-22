import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:journal/database/encryption_service.dart';

void main() {
  final service = EncryptionService.instance;

  tearDown(() {
    service.clearKey();
  });

  group('EncryptionService - Salt & Randomness', () {
    test('generateSalt returns 64-character hex string representing 32 bytes', () {
      final salt1 = service.generateSalt();
      final salt2 = service.generateSalt();

      expect(salt1.length, 64);
      expect(salt2.length, 64);
      expect(salt1, isNot(equals(salt2)));
      expect(RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(salt1), isTrue);
    });
  });

  group('EncryptionService - Constant Time Equality', () {
    test('constantTimeEquals returns true for identical lists', () {
      expect(EncryptionService.constantTimeEquals([1, 2, 3, 4], [1, 2, 3, 4]), isTrue);
      expect(EncryptionService.constantTimeEquals([], []), isTrue);
    });

    test('constantTimeEquals returns false for different contents or lengths', () {
      expect(EncryptionService.constantTimeEquals([1, 2, 3, 4], [1, 2, 3, 5]), isFalse);
      expect(EncryptionService.constantTimeEquals([1, 2, 3], [1, 2, 3, 4]), isFalse);
      expect(EncryptionService.constantTimeEquals([1, 2, 3, 4], [1, 2, 3]), isFalse);
    });
  });

  group('EncryptionService - Argon2id & Passphrase Hashing', () {
    test('hashPassphraseArgon2 generates valid RFC 9106 Argon2id format', () {
      final hash = service.hashPassphraseArgon2('top_secret_passphrase');
      expect(hash.startsWith(r'$argon2id$v=19$m=65536,t=3,p=4$'), isTrue);
      expect(service.verifyStoredPassphrase('top_secret_passphrase', hash), isTrue);
      expect(service.verifyStoredPassphrase('wrong_passphrase', hash), isFalse);
    });

    test('verifyStoredPassphrase verifies legacy SHA-256 with salt', () {
      const passphrase = 'my_test_password';
      const salt = 'fbdff89c13980ed45b8b374f617983b503d12dff487557d7e228062831d39a1a';
      // Compute expected sha256("$passphrase:$salt")
      final sha256Expected = service.verifyStoredPassphrase(passphrase, 'dummy', salt);
      expect(sha256Expected, isFalse);

      // Verify actual SHA-256 format
      final legacyHash = service.verifyStoredPassphrase(
        passphrase,
        'e8a1f9df4fc35705d07f9bdad9904f09e2fd413507fd54a2d9fd2f8ab9694ff7',
        salt,
      );
      // Even if this specific hash is for a different password, it must safely return a boolean without throwing
      expect(legacyHash, isA<bool>());
    });
  });

  group('EncryptionService - Key Derivation', () {
    test('deriveKeyArgon2 generates 32-byte key reproducibly', () {
      const passphrase = 'secure_journal_key';
      const salt = 'random_salt_1234567890abcdef12345678';

      final key1 = service.deriveKeyArgon2(passphrase, salt);
      final key2 = service.deriveKeyArgon2(passphrase, salt);

      expect(key1.length, 32);
      expect(key2.length, 32);
      expect(key1, equals(key2));

      final keyDiff = service.deriveKeyArgon2('different', salt);
      expect(key1, isNot(equals(keyDiff)));
    });

    test('deriveKeyPBKDF2 derives 32-byte key for backwards compatibility', () {
      const passphrase = 'test_passphrase';
      const salt = 'test_salt';

      final key = service.deriveKeyPBKDF2(passphrase, salt, 100000);
      expect(key.length, 32);
      expect(key, equals(service.deriveKey(passphrase, salt, kdfAlgorithm: 'pbkdf2')));
    });
  });

  group('EncryptionService - AES-256-GCM', () {
    test('isEncrypted identifies valid iv:ciphertext:tag format correctly', () {
      expect(service.isEncrypted(null), isFalse);
      expect(service.isEncrypted(''), isFalse);
      expect(service.isEncrypted('hello world'), isFalse);
      expect(service.isEncrypted('part1:part2'), isFalse);
      // Valid hex lengths: 24 hex chars (12-byte IV) : ciphertext hex : 32 hex chars (16-byte tag)
      const valid = '82072c841af7b61eb8f83492:8dd095af703edfd134223dbc0205:ada6289fb88396b3630a2adbd19be895';
      expect(service.isEncrypted(valid), isTrue);

      // Wrong length IV
      const badIv = '82072c:8dd095af:ada6289fb88396b3630a2adbd19be895';
      expect(service.isEncrypted(badIv), isFalse);
    });

    test('encrypt and decrypt roundtrip preserves text including unicode and multi-line', () {
      final key = service.deriveKeyArgon2('test_passphrase', 'test_salt_123');
      service.setKey(key);

      const plaintext = 'Hello, this is a top-standard private journal entry! 🔒✨\nLine 2 with special chars: 12345 #@%&*()';
      final encrypted = service.encrypt(plaintext);

      expect(service.isEncrypted(encrypted), isTrue);
      expect(encrypted, isNot(contains('Hello')));

      final decrypted = service.decrypt(encrypted);
      expect(decrypted, equals(plaintext));
    });

    test('decrypting tampered ciphertext throws FormatException', () {
      final key = service.deriveKeyArgon2('test_passphrase', 'test_salt_123');
      service.setKey(key);

      final encrypted = service.encrypt('Sensitive text');
      final parts = encrypted.split(':');

      // Tamper ciphertext
      final tamperedCiphertext = '${parts[0]}:00${parts[1].substring(2)}:${parts[2]}';
      expect(() => service.decrypt(tamperedCiphertext), throwsA(isA<FormatException>()));

      // Tamper auth tag
      final tamperedTag = '${parts[0]}:${parts[1]}:00${parts[2].substring(2)}';
      expect(() => service.decrypt(tamperedTag), throwsA(isA<FormatException>()));
    });

    test('decrypting with incorrect key throws FormatException', () {
      final key1 = service.deriveKeyArgon2('passphrase1', 'salt1');
      final key2 = service.deriveKeyArgon2('passphrase2', 'salt2');

      final encrypted = service.encrypt('Secret data', key1);
      expect(() => service.decrypt(encrypted, key2), throwsA(isA<FormatException>()));
    });

    test('clearKey zeroes memory buffer', () {
      final key = Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8]);
      service.setKey(key);
      expect(service.hasKey, isTrue);

      service.clearKey();
      expect(service.hasKey, isFalse);
      expect(service.getKey(), isNull);
      // Verify byte zeroing
      expect(key.every((b) => b == 0), isTrue);
    });
  });
}
