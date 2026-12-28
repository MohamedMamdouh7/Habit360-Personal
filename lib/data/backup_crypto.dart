import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';

/// Pure-Dart authenticated password encryption for backup JSON files.
/// Uses SHA-256 counter-mode keystream with random salt + HMAC-SHA256 tag.
class BackupCrypto {
  BackupCrypto._();

  static const String envelopeKey = 'habit360_encrypted_v1';

  static bool isEncrypted(String raw) {
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> &&
          decoded['format'] == envelopeKey;
    } catch (_) {
      return false;
    }
  }

  static Uint8List _deriveKey(String password, List<int> salt, String domain) {
    final input = utf8.encode('$domain:$password:');
    final combined = <int>[...input, ...salt];
    return Uint8List.fromList(sha256.convert(combined).bytes);
  }

  static Uint8List _xorStream(Uint8List data, Uint8List key) {
    final out = Uint8List(data.length);
    var offset = 0;
    var counter = 0;
    while (offset < data.length) {
      final blockInput = <int>[
        ...key,
        (counter >> 24) & 0xFF,
        (counter >> 16) & 0xFF,
        (counter >> 8) & 0xFF,
        counter & 0xFF,
      ];
      final stream = sha256.convert(blockInput).bytes;
      for (var i = 0; i < stream.length && offset < data.length; i++) {
        out[offset] = data[offset] ^ stream[i];
        offset++;
      }
      counter++;
    }
    return out;
  }

  static String encrypt(String plainJson, String password) {
    final rng = Random.secure();
    final salt = List<int>.generate(16, (_) => rng.nextInt(256));
    final encKey = _deriveKey(password, salt, 'enc');
    final macKey = _deriveKey(password, salt, 'mac');
    final plainBytes = Uint8List.fromList(utf8.encode(plainJson));
    final cipher = _xorStream(plainBytes, encKey);
    final mac = Hmac(sha256, macKey).convert(cipher).toString();
    return const JsonEncoder.withIndent('  ').convert({
      'format': envelopeKey,
      'salt': base64Encode(salt),
      'cipher': base64Encode(cipher),
      'mac': mac,
    });
  }

  /// Returns decrypted JSON string, or `null` if password is wrong or corrupted.
  static String? decrypt(String rawEnvelope, String password) {
    try {
      final decoded = jsonDecode(rawEnvelope);
      if (decoded is! Map<String, dynamic> ||
          decoded['format'] != envelopeKey) {
        return null;
      }
      final salt = base64Decode(decoded['salt'] as String);
      final cipher = base64Decode(decoded['cipher'] as String);
      final expectedMac = decoded['mac'] as String;
      final macKey = _deriveKey(password, salt, 'mac');
      final actualMac = Hmac(sha256, macKey).convert(cipher).toString();
      if (actualMac != expectedMac) return null;
      final encKey = _deriveKey(password, salt, 'enc');
      final plainBytes = _xorStream(cipher, encKey);
      return utf8.decode(plainBytes);
    } catch (_) {
      return null;
    }
  }
}
