import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

/// Stores passwords as salted PBKDF2 hashes. Plain text is never saved.
class PasswordHasher {
  static const int iterations = 100000;
  static const int bits = 256;

  static Future<({String salt, String hash})> hashPassword(String password) async {
    final saltBytes = _randomBytes(16);
    final hash = await _derive(password, saltBytes);
    return (salt: base64Encode(saltBytes), hash: hash);
  }

  static Future<bool> verify({
    required String password,
    required String salt,
    required String expectedHash,
  }) async {
    final actual = await _derive(password, base64Decode(salt));
    return _constantTimeEquals(actual, expectedHash);
  }

  static Future<String> _derive(String password, List<int> saltBytes) async {
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: bits,
    );
    final secretKey = await pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(password)),
      nonce: saltBytes,
    );
    final bytes = await secretKey.extractBytes();
    return base64Encode(bytes);
  }

  static List<int> _randomBytes(int length) {
    final random = Random.secure();
    return List<int>.generate(length, (_) => random.nextInt(256));
  }

  static bool _constantTimeEquals(String a, String b) {
    final left = utf8.encode(a);
    final right = utf8.encode(b);
    if (left.length != right.length) return false;
    var diff = 0;
    for (var i = 0; i < left.length; i++) {
      diff |= left[i] ^ right[i];
    }
    return diff == 0;
  }
}
