import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// PIN hashing: PBKDF2-HMAC-SHA256 with a random salt per account.
///
/// A 4-digit PIN has only 10,000 possible values, so no hash can make it
/// strong on its own. The slow hash raises the cost of guessing from a
/// copied database; the real protections are the login lockout (in db.dart)
/// and keeping the database on the phone (Android backup is turned off).
///
/// Stored format: `pbkdf2-sha256$<iterations>$<salt b64>$<hash b64>`.
class PinHash {
  PinHash._();

  static const int iterations = 100000;
  static const String _scheme = 'pbkdf2-sha256';

  static final Random _random = Random.secure();

  static String hash(String pin, {int iter = iterations}) {
    final salt = Uint8List.fromList(
        List<int>.generate(16, (_) => _random.nextInt(256)));
    final dk = derive(utf8.encode(pin), salt, iter, 32);
    return '$_scheme\$$iter\$${base64.encode(salt)}\$${base64.encode(dk)}';
  }

  /// True if [pin] matches [stored]. Also accepts the old unsalted format
  /// (64 hex characters) so existing accounts keep working; see [isLegacy].
  static bool verify(String pin, String stored) {
    if (isLegacy(stored)) {
      final old = sha256.convert(utf8.encode('teachme|$pin')).toString();
      return _equal(utf8.encode(old), utf8.encode(stored));
    }
    final parts = stored.split(r'$');
    if (parts.length != 4 || parts[0] != _scheme) return false;
    final iter = int.tryParse(parts[1]);
    if (iter == null || iter < 1 || iter > 10000000) return false;
    final Uint8List salt;
    final Uint8List expected;
    try {
      salt = base64.decode(parts[2]);
      expected = base64.decode(parts[3]);
    } on FormatException {
      return false;
    }
    final dk = derive(utf8.encode(pin), salt, iter, expected.length);
    return _equal(dk, expected);
  }

  /// Hashes made before version 4 (unsalted SHA-256). They are replaced
  /// with a new hash the next time the user logs in successfully.
  static bool isLegacy(String stored) =>
      RegExp(r'^[0-9a-f]{64}$').hasMatch(stored);

  /// Same-time comparison, so the time taken does not reveal how many
  /// bytes matched.
  static bool _equal(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  /// PBKDF2-HMAC-SHA256 (RFC 8018), checked against RFC 7914's test vectors.
  static Uint8List derive(
      List<int> password, List<int> salt, int iter, int length) {
    final hmac = Hmac(sha256, password);
    final out = BytesBuilder();
    for (var block = 1; out.length < length; block++) {
      final s = Uint8List(salt.length + 4)
        ..setAll(0, salt)
        ..buffer.asByteData().setUint32(salt.length, block);
      var u = hmac.convert(s).bytes;
      final t = Uint8List.fromList(u);
      for (var i = 1; i < iter; i++) {
        u = hmac.convert(u).bytes;
        for (var j = 0; j < t.length; j++) {
          t[j] ^= u[j];
        }
      }
      out.add(t);
    }
    return Uint8List.fromList(out.toBytes().sublist(0, length));
  }
}
