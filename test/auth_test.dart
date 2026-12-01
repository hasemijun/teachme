// Login security: salted PIN hashes, lockout, PIN change, name checks.
// Run with: flutter test
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:teachme/db.dart';
import 'package:teachme/pin_hash.dart';

Future<String> storedHash(String name) async {
  final d = await AppDb.instance.db;
  final r = await d.query('users', where: 'name = ?', whereArgs: [name]);
  return r.first['pin_hash'] as String;
}

Future<void> expectAuthError(Future<Object?> f, String english) async {
  try {
    await f;
    fail('expected an error: $english');
  } on AuthException catch (e) {
    expect(e.message.en, contains(english));
  }
}

void main() {
  final db = AppDb.instance;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await deleteDatabase(p.join(await getDatabasesPath(), 'teachme.db'));
    AppDb.pinIterations = 1000; // fast for tests; the app uses 100,000
  });

  test('PINs are stored salted, never as the PIN itself', () async {
    await db.register('Ana', '1234');
    await db.register('Ben', '1234');
    final a = await storedHash('Ana');
    final b = await storedHash('Ben');
    expect(a, startsWith(r'pbkdf2-sha256$'));
    expect(a, isNot(contains('1234')));
    expect(a, isNot(b), reason: 'same PIN, different salt');
    expect((await db.login('ana', '1234')).name, 'Ana');
  });

  test('unknown name and wrong PIN give the same message', () async {
    await expectAuthError(db.login('Nobody', '1234'), 'Wrong name or PIN');
    await expectAuthError(db.login('Ana', '9999'), 'Wrong name or PIN');
  });

  test('locks after 5 wrong PINs, even for the right PIN', () async {
    await db.login('Ana', '1234'); // resets the counter
    for (var i = 0; i < AppDb.maxPinAttempts - 1; i++) {
      await expectAuthError(db.login('Ana', '0000'), 'Wrong name or PIN');
    }
    await expectAuthError(db.login('Ana', '0000'), 'Too many wrong PINs');
    await expectAuthError(db.login('Ana', '1234'), 'Too many wrong PINs');
    // Other accounts are not affected.
    expect((await db.login('Ben', '1234')).name, 'Ben');

    // When the lock time has passed, the right PIN works and resets it.
    final d = await db.db;
    await d.update('users', {'locked_until': '2000-01-01T00:00:00.000'},
        where: 'name = ?', whereArgs: ['Ana']);
    expect((await db.login('Ana', '1234')).name, 'Ana');
    final row = (await d.query('users', where: 'name = ?', whereArgs: ['Ana']))
        .first;
    expect(row['failed_attempts'], 0);
    expect(row['locked_until'], isNull);
  });

  test('lock time grows and is capped', () {
    expect(AppDb.lockFor(4), Duration.zero);
    expect(AppDb.lockFor(5), const Duration(minutes: 1));
    expect(AppDb.lockFor(6), const Duration(minutes: 2));
    expect(AppDb.lockFor(9), const Duration(minutes: 16));
    expect(AppDb.lockFor(10), const Duration(minutes: 30));
    expect(AppDb.lockFor(50), const Duration(minutes: 30));
  });

  test('old unsalted hashes are upgraded at the next login', () async {
    final d = await db.db;
    final old = sha256.convert(utf8.encode('teachme|5678')).toString();
    await d.insert('users', {
      'name': 'Lola',
      'pin_hash': old,
      'created_at': DateTime.now().toIso8601String(),
    });
    expect((await db.login('Lola', '5678')).name, 'Lola');
    final now = await storedHash('Lola');
    expect(PinHash.isLegacy(now), isFalse);
    expect(PinHash.verify('5678', now), isTrue);
  });

  test('changing the PIN needs the current PIN', () async {
    final u = await db.login('Ben', '1234');
    await expectAuthError(
        db.updateProfile(u, pin: '4321'), 'The current PIN is wrong');
    await expectAuthError(
        db.updateProfile(u, pin: '4321', currentPin: '1111'),
        'The current PIN is wrong');
    await db.updateProfile(u, pin: '4321', currentPin: '1234');
    await expectAuthError(db.login('Ben', '1234'), 'Wrong name or PIN');
    expect((await db.login('Ben', '4321')).name, 'Ben');
    // Renaming alone does not need the PIN.
    final renamed = await db.updateProfile(u, name: 'Benjie');
    expect(renamed.name, 'Benjie');
  });

  test('names are checked', () async {
    await expectAuthError(db.register('', '1234'), 'enter your name');
    await expectAuthError(db.register('A' * 41, '1234'), 'too long');
    await expectAuthError(db.register('Ana\nAdmin', '1234'), 'not allowed');
    await expectAuthError(db.register('Ana\u202Eabc', '1234'), 'not allowed');
    await expectAuthError(db.register('ANA', '1234'), 'already using');
    await expectAuthError(db.register('Carlo', '12a4'), '4 digits');
    expect((await db.register('  Carlo  ', '2468')).name, 'Carlo');
  });

  test('guest profile cannot be logged into', () async {
    await db.continueAsGuest();
    await expectAuthError(db.login('__guest__', ''), 'Wrong name or PIN');
    await expectAuthError(db.login('__guest__', '0000'), 'Wrong name or PIN');
  });
}
