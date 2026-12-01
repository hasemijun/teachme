// Checks the PIN hashing. Run with: flutter test
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teachme/pin_hash.dart';

String hex(List<int> b) =>
    b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

void main() {
  test('PBKDF2-HMAC-SHA256 matches RFC 7914 test vectors', () {
    expect(
      hex(PinHash.derive(utf8.encode('passwd'), utf8.encode('salt'), 1, 64)),
      '55ac046e56e3089fec1691c22544b605f94185216dde0465e68b9d57c20dacbc'
      '49ca9cccf179b645991664b39d77ef317c71b845b1e30bd509112041d3a19783',
    );
    expect(
      hex(PinHash.derive(
          utf8.encode('Password'), utf8.encode('NaCl'), 80000, 64)),
      '4ddcd8f60b98be21830cee5ef22701f9641a4418d04c0414aeff08876b34ab56'
      'a1d425a1225833549adb841b51c9b3176a272bdebba1d078478f62b397f33c8d',
    );
  });

  test('hash and verify', () {
    final h = PinHash.hash('1234', iter: 1000);
    expect(h, startsWith(r'pbkdf2-sha256$1000$'));
    expect(PinHash.verify('1234', h), isTrue);
    expect(PinHash.verify('4321', h), isFalse);
    expect(PinHash.hash('1234', iter: 1000), isNot(h), reason: 'random salt');
    expect(PinHash.verify('1234', 'nonsense'), isFalse);
    expect(PinHash.verify('1234', r'pbkdf2-sha256$x$y$z'), isFalse);
  });

  test('old unsalted hashes still verify', () {
    final old = sha256.convert(utf8.encode('teachme|1234')).toString();
    expect(PinHash.isLegacy(old), isTrue);
    expect(PinHash.verify('1234', old), isTrue);
    expect(PinHash.verify('0000', old), isFalse);
    expect(PinHash.isLegacy(PinHash.hash('1234', iter: 10)), isFalse);
  });
}
