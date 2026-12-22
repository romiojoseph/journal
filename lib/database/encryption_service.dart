import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart' as crypto;
import 'package:pointycastle/export.dart';

class EncryptionService {
  EncryptionService._();
  static final EncryptionService instance = EncryptionService._();

  Uint8List? _activeKey;

  void setKey(Uint8List key) {
    _activeKey = key;
  }

  Uint8List? getKey() => _activeKey;

  /// Clear the active key from memory by zeroing out the buffer before dereferencing.
  void clearKey() {
    if (_activeKey != null) {
      _activeKey!.fillRange(0, _activeKey!.length, 0);
    }
    _activeKey = null;
  }

  bool get hasKey => _activeKey != null;

  /// Check if text matches the format `ivHex:ciphertextHex:authTagHex`.
  /// IV is 12 bytes (24 hex chars) and auth tag is 16 bytes (32 hex chars).
  bool isEncrypted(String? text) {
    if (text == null || text.isEmpty) return false;
    final parts = text.split(':');
    if (parts.length != 3) return false;
    if (parts[0].length != 24 || parts[2].length != 32 || parts[1].isEmpty || parts[1].length % 2 != 0) {
      return false;
    }
    final hexRegex = RegExp(r'^[0-9a-fA-F]+$');
    return parts.every((part) => hexRegex.hasMatch(part));
  }

  /// Generate a random 32-byte hex salt using a cryptographically secure RNG.
  String generateSalt() {
    final random = Random.secure();
    final bytes = Uint8List(32);
    for (int i = 0; i < 32; i++) {
      bytes[i] = random.nextInt(256);
    }
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// Timing-safe constant-time comparison to prevent timing side-channel attacks.
  static bool constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    int diff = 0;
    for (int i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  /// Derive 32-byte key from passphrase and salt using Argon2id (RFC 9106 gold standard).
  /// Memory: 64 MB, Iterations: 3, Lanes: 4, Key length: 32 bytes (256-bit).
  Uint8List deriveKeyArgon2(String passphrase, String salt) {
    final saltBytes = Uint8List.fromList(utf8.encode(salt));
    final passphraseBytes = Uint8List.fromList(utf8.encode(passphrase));

    const memory = 65536;
    const iterations = 3;
    const lanes = 4;
    const desiredKeyLength = 32;

    final generator = Argon2BytesGenerator();
    generator.init(Argon2Parameters(
      Argon2Parameters.ARGON2_id,
      saltBytes,
      desiredKeyLength: desiredKeyLength,
      iterations: iterations,
      memory: memory,
      lanes: lanes,
      version: Argon2Parameters.ARGON2_VERSION_13,
    ));

    return generator.process(passphraseBytes);
  }

  /// Derive 32-byte key from passphrase and salt using PBKDF2-HMAC-SHA256.
  /// Retained for backward-compatible migration of legacy databases.
  Uint8List deriveKeyPBKDF2(String passphrase, String salt, [int iterations = 100000]) {
    final saltBytes = Uint8List.fromList(utf8.encode(salt));
    final passphraseBytes = Uint8List.fromList(utf8.encode(passphrase));

    final derivator = KeyDerivator('SHA-256/HMAC/PBKDF2')
      ..init(Pbkdf2Parameters(saltBytes, iterations, 32));

    return derivator.process(passphraseBytes);
  }

  /// Derive 32-byte key using either Argon2id or legacy PBKDF2.
  Uint8List deriveKey(String passphrase, String salt, {String kdfAlgorithm = 'argon2id'}) {
    if (kdfAlgorithm == 'pbkdf2') {
      return deriveKeyPBKDF2(passphrase, salt);
    }
    return deriveKeyArgon2(passphrase, salt);
  }

  /// Hash passphrase using Argon2id in standard Modular Crypt Format (RFC 9106).
  /// Format: `$argon2id$v=19$m=65536,t=3,p=4$<saltB64>$<hashB64>`
  String hashPassphraseArgon2(String passphrase, [Uint8List? customSalt]) {
    final salt = customSalt ?? Uint8List(16);
    if (customSalt == null) {
      final random = Random.secure();
      for (int i = 0; i < 16; i++) {
        salt[i] = random.nextInt(256);
      }
    }

    const memory = 65536;
    const iterations = 3;
    const lanes = 4;
    const desiredKeyLength = 32;

    final generator = Argon2BytesGenerator();
    generator.init(Argon2Parameters(
      Argon2Parameters.ARGON2_id,
      salt,
      desiredKeyLength: desiredKeyLength,
      iterations: iterations,
      memory: memory,
      lanes: lanes,
      version: Argon2Parameters.ARGON2_VERSION_13,
    ));

    final hashBytes = generator.process(Uint8List.fromList(utf8.encode(passphrase)));
    final saltB64 = base64.encode(salt).replaceAll('=', '');
    final hashB64 = base64.encode(hashBytes).replaceAll('=', '');

    return '\$argon2id\$v=19\$m=$memory,t=$iterations,p=$lanes\$$saltB64\$$hashB64';
  }

  /// Hash passphrase for storage. Uses standard Argon2id.
  String hashPassphrase(String passphrase, [String? salt]) {
    return hashPassphraseArgon2(passphrase);
  }

  /// Verify passphrase against stored hash with timing-safe comparison.
  /// Supports modern Argon2 (argon2id/argon2i/argon2d) and legacy SHA-256 fallbacks.
  bool verifyStoredPassphrase(String passphrase, String storedHash, [String? salt]) {
    if (storedHash.isEmpty) return false;

    // Check if stored hash is Argon2 format ($argon2id$, $argon2i$, $argon2d$)
    if (storedHash.startsWith(r'$argon2')) {
      return _verifyArgon2(passphrase, storedHash);
    }

    // Fallback: legacy SHA-256 ($passphrase:$salt or plain sha256) with constant-time equality
    try {
      final expectedBytes = _hexToBytes(storedHash);
      if (salt != null && salt.isNotEmpty) {
        final computed = crypto.sha256.convert(utf8.encode('$passphrase:$salt')).bytes;
        if (constantTimeEquals(computed, expectedBytes)) return true;
      }

      final direct = crypto.sha256.convert(utf8.encode(passphrase)).bytes;
      if (constantTimeEquals(direct, expectedBytes)) return true;
    } catch (_) {
      // In case storedHash is not valid hex
      return false;
    }

    return false;
  }

  bool _verifyArgon2(String passphrase, String storedHash) {
    try {
      final parts = storedHash.split(r'$');
      if (parts.length < 5) return false;

      int index = 1;
      final typeStr = parts[index++];
      int type = Argon2Parameters.ARGON2_id;
      if (typeStr == 'argon2i') {
        type = Argon2Parameters.ARGON2_i;
      } else if (typeStr == 'argon2d') {
        type = Argon2Parameters.ARGON2_d;
      }

      int version = Argon2Parameters.ARGON2_VERSION_13;
      if (index < parts.length && parts[index].startsWith('v=')) {
        final vNum = int.tryParse(parts[index].substring(2));
        if (vNum == 16) version = Argon2Parameters.ARGON2_VERSION_10;
        index++;
      }

      final paramsStr = parts[index++];
      int memory = 65536;
      int iterations = 3;
      int lanes = 4;
      for (final param in paramsStr.split(',')) {
        final kv = param.split('=');
        if (kv.length == 2) {
          if (kv[0] == 'm') memory = int.tryParse(kv[1]) ?? memory;
          if (kv[0] == 't') iterations = int.tryParse(kv[1]) ?? iterations;
          if (kv[0] == 'p') lanes = int.tryParse(kv[1]) ?? lanes;
        }
      }

      final saltB64 = _normalizeBase64(parts[index++]);
      final hashB64 = _normalizeBase64(parts[index++]);
      final saltBytes = Uint8List.fromList(base64.decode(saltB64));
      final expectedHashBytes = Uint8List.fromList(base64.decode(hashB64));

      final generator = Argon2BytesGenerator();
      generator.init(Argon2Parameters(
        type,
        saltBytes,
        desiredKeyLength: expectedHashBytes.length,
        iterations: iterations,
        memory: memory,
        lanes: lanes,
        version: version,
      ));

      final computed = generator.process(Uint8List.fromList(utf8.encode(passphrase)));
      return constantTimeEquals(computed, expectedHashBytes);
    } catch (_) {
      return false;
    }
  }

  String _normalizeBase64(String input) {
    var b64 = input.replaceAll('-', '+').replaceAll('_', '/');
    final remainder = b64.length % 4;
    if (remainder > 0) {
      b64 = b64.padRight(b64.length + (4 - remainder), '=');
    }
    return b64;
  }

  /// Encrypt plaintext using AES-256-GCM authenticated encryption.
  /// Output format: `ivHex:ciphertextHex:authTagHex`
  String encrypt(String text, [Uint8List? keyOverride]) {
    if (text.isEmpty) return text;
    final key = keyOverride ?? _activeKey;
    if (key == null) throw Exception('Encryption key is not set');

    final random = Random.secure();
    final iv = Uint8List(12); // 96-bit IV (NIST SP 800-38D recommendation)
    for (int i = 0; i < 12; i++) {
      iv[i] = random.nextInt(256);
    }

    final cipher = GCMBlockCipher(AESEngine());
    final params = AEADParameters(
      KeyParameter(key),
      128, // 16-byte auth tag
      iv,
      Uint8List(0),
    );
    cipher.init(true, params);

    final inputBytes = Uint8List.fromList(utf8.encode(text));
    final output = cipher.process(inputBytes);

    // GCMBlockCipher appends 16-byte auth tag to the end of ciphertext
    final ciphertextBytes = output.sublist(0, output.length - 16);
    final authTagBytes = output.sublist(output.length - 16);

    final ivHex = iv.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    final ciphertextHex = ciphertextBytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    final authTagHex = authTagBytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

    return '$ivHex:$ciphertextHex:$authTagHex';
  }

  /// Decrypt ciphertext using AES-256-GCM.
  /// Verifies the 128-bit authentication tag before returning plaintext.
  String decrypt(String encryptedText, [Uint8List? keyOverride]) {
    if (encryptedText.isEmpty || !isEncrypted(encryptedText)) {
      return encryptedText;
    }

    final key = keyOverride ?? _activeKey;
    if (key == null) throw Exception('Encryption key is not set for decryption');

    try {
      final parts = encryptedText.split(':');
      final iv = _hexToBytes(parts[0]);
      final ciphertext = _hexToBytes(parts[1]);
      final authTag = _hexToBytes(parts[2]);

      final cipher = GCMBlockCipher(AESEngine());
      final params = AEADParameters(
        KeyParameter(key),
        128,
        iv,
        Uint8List(0),
      );
      cipher.init(false, params);

      // PointyCastle decrypt expects ciphertext + authTag concatenated
      final combined = Uint8List(ciphertext.length + authTag.length);
      combined.setRange(0, ciphertext.length, ciphertext);
      combined.setRange(ciphertext.length, combined.length, authTag);

      final decryptedBytes = cipher.process(combined);
      return utf8.decode(decryptedBytes);
    } catch (e) {
      throw FormatException('Decryption failed: corrupted data or invalid authentication tag ($e)');
    }
  }

  Uint8List _hexToBytes(String hex) {
    final bytes = Uint8List(hex.length ~/ 2);
    for (int i = 0; i < hex.length; i += 2) {
      bytes[i ~/ 2] = int.parse(hex.substring(i, i + 2), radix: 16);
    }
    return bytes;
  }
}
