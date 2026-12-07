// Accounts and progress on Firebase, against fake Firebase services.
// The security rules are tested separately with the Firebase emulator
// (test/rules). Run with: flutter test
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mock_exceptions/mock_exceptions.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teachme/db.dart';
import 'package:teachme/i18n.dart';
import 'package:teachme/models.dart';

/// Fresh fake Firebase.
({AppDb db, MockFirebaseAuth auth, FakeFirebaseFirestore fs}) setup() {
  final auth = MockFirebaseAuth();
  final fs = FakeFirebaseFirestore();
  return (db: AppDb(auth: auth, firestore: fs), auth: auth, fs: fs);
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
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('register: profile, name entry, made-up email, 6-digit PIN', () async {
    final f = setup();
    final u = await f.db.register('  Ana  ', '123456');
    expect(u.name, 'Ana');
    expect(f.auth.currentUser!.uid, u.id);
    final profile = await f.fs.collection('users').doc(u.id).get();
    expect(profile.data()!['name'], 'Ana');
    expect(profile.data()!['isGuest'], false);
    final entry =
        await f.fs.collection('usernames').doc(AppDb.nameKey('ana')).get();
    expect(entry.data()!['uid'], u.id);
    expect(entry.data()!['email'], endsWith('@users.teachme.invalid'));
    expect(entry.id, isNot(contains('ana')), reason: 'names are hashed');
  });

  test('names and PINs are checked', () async {
    final db = setup().db;
    await expectAuthError(db.register('Ana', '1234'), '6 digits');
    await expectAuthError(db.register('Ana', '12345a'), '6 digits');
    await expectAuthError(db.register('', '123456'), 'enter your name');
    await expectAuthError(db.register('A' * 41, '123456'), 'too long');
    await expectAuthError(db.register('Ana\nAdmin', '123456'), 'not allowed');
    await expectAuthError(db.register('Ana\u202Eabc', '123456'), 'not allowed');
  });

  test('a name can be taken only once (any capitalisation)', () async {
    final f = setup();
    await f.db.register('Ana', '123456');
    await f.auth.signOut();
    await expectAuthError(f.db.register('ANA', '654321'), 'already using');
  });

  test('login finds the account by name', () async {
    final f = setup();
    final u = await f.db.register('Ben', '111111');
    await f.auth.signOut();
    final again = await f.db.login('ben', '111111');
    expect(again.id, u.id);
    expect(again.name, 'Ben');
  });

  test('unknown name and wrong PIN give the same message', () async {
    final f = setup();
    await f.db.register('Carlo', '222222');
    await f.auth.signOut();
    await expectAuthError(f.db.login('Nobody', '222222'), 'Wrong name or PIN');
    whenCalling(Invocation.method(#signInWithEmailAndPassword, null))
        .on(f.auth)
        .thenThrow(FirebaseAuthException(code: 'invalid-credential'));
    await expectAuthError(f.db.login('Carlo', '999999'), 'Wrong name or PIN');
  });

  test('Firebase throttling gets a plain message', () async {
    final f = setup();
    await f.db.register('Dina', '333333');
    await f.auth.signOut();
    whenCalling(Invocation.method(#signInWithEmailAndPassword, null))
        .on(f.auth)
        .thenThrow(FirebaseAuthException(code: 'too-many-requests'));
    await expectAuthError(f.db.login('Dina', '333333'), 'Too many wrong PINs');
  });

  test('no internet gets a plain message', () async {
    final f = setup();
    await f.db.register('Dina', '333333');
    await f.auth.signOut();
    whenCalling(Invocation.method(#signInWithEmailAndPassword, null))
        .on(f.auth)
        .thenThrow(FirebaseAuthException(code: 'network-request-failed'));
    await expectAuthError(f.db.login('Dina', '333333'), 'needs the internet');
  });

  test('progress: steps, completion, best practice score', () async {
    final f = setup();
    final u = await f.db.register('Elena', '444444');
    await f.db.saveStep(u.id, 'tawag', 2, 5);
    var c = await f.db.loadCatalog(u.id);
    expect(c.allLessons, hasLength(8));
    expect(c.modules.map((m) => m.id), ['basic', 'safety']);
    expect(c.progressOf('tawag').lastStep, 2);
    expect(c.progressOf('tawag').completed, isFalse);
    await f.db.saveStep(u.id, 'tawag', 4, 5);
    await f.db.saveStep(u.id, 'tawag', 0, 5); // reopened: stays completed
    c = await f.db.loadCatalog(u.id);
    expect(c.progressOf('tawag').completed, isTrue);
    await f.db.savePractice(u.id, 'tawag', 5, 7);
    await f.db.savePractice(u.id, 'tawag', 3, 7);
    c = await f.db.loadCatalog(u.id);
    expect(c.progressOf('tawag').practiceScore, 5);
    expect(c.progressOf('tawag').practiceTotal, 7);
    expect(c.practicesDone, 1);
    await f.db.resetProgress(u.id);
    expect((await f.db.loadCatalog(u.id)).progress, isEmpty);
  });

  test('guest: progress is saved under the guest account', () async {
    final f = setup();
    final g = await f.db.continueAsGuest();
    expect(g.isGuest, isTrue);
    expect(f.auth.currentUser!.isAnonymous, isTrue);
    await f.db.saveStep(g.id, 'text', 1, 5);
    expect((await f.db.loadCatalog(g.id)).progressOf('text').lastStep, 1);
    final me = await f.db.currentUser();
    expect(me!.isGuest, isTrue);
  });

  // Turning a guest into an account (linkWithCredential) cannot run on the
  // auth mock; it is checked on a phone with the real Firebase. Here: if it
  // fails, the claimed name is released and the guest is unchanged.
  test('guest to account: failure releases the name', () async {
    final f = setup();
    final g = await f.db.continueAsGuest();
    whenCalling(Invocation.method(#linkWithCredential, null))
        .on(f.auth.currentUser!)
        .thenThrow(FirebaseAuthException(code: 'network-request-failed'));
    await expectAuthError(f.db.convertGuest(g, 'Fe', '555555'), 'needs the internet');
    final entry = await f.fs.collection('usernames').doc(AppDb.nameKey('Fe')).get();
    expect(entry.exists, isFalse);
    expect((await f.db.currentUser())!.isGuest, isTrue);
  });

  test('guest logout erases the guest data', () async {
    final f = setup();
    final g = await f.db.continueAsGuest();
    await f.db.saveStep(g.id, 'wifi', 1, 5);
    await f.db.logout(g);
    expect(f.auth.currentUser, isNull);
    final docs = await f.fs.collection('users').doc(g.id).collection('progress').get();
    expect(docs.docs, isEmpty);
  });

  test('rename moves the name entry; PIN change needs the current PIN',
      () async {
    final f = setup();
    final u = await f.db.register('Gina', '666666');
    final r = await f.db.updateProfile(u, name: 'Georgina');
    expect(r.name, 'Georgina');
    final oldEntry =
        await f.fs.collection('usernames').doc(AppDb.nameKey('Gina')).get();
    final newEntry =
        await f.fs.collection('usernames').doc(AppDb.nameKey('Georgina')).get();
    expect(oldEntry.exists, isFalse);
    expect(newEntry.data()!['uid'], u.id);

    whenCalling(Invocation.method(#reauthenticateWithCredential, null))
        .on(f.auth.currentUser!)
        .thenThrow(FirebaseAuthException(code: 'wrong-password'));
    await expectAuthError(
        f.db.updateProfile(r, pin: '777777', currentPin: '000000'),
        'current PIN is wrong');
    await expectAuthError(f.db.updateProfile(r, pin: '777'), '6 digits');
  });

  test('settings stay on the phone', () async {
    final db = setup().db;
    expect(await db.loadLanguage(), AppLang.fil);
    await db.saveLanguage(AppLang.en);
    expect(await db.loadLanguage(), AppLang.en);
    expect(await db.loadUiScale(), isNull);
    await db.saveUiScale(0.85);
    expect(await db.loadUiScale(), 0.85);
    await db.saveUiScale(null);
    expect(await db.loadUiScale(), isNull);
  });

  test('user ids are strings (Firebase uids)', () {
    const u = AppUser(id: 'abc123', name: 'X');
    expect(u.id, isA<String>());
  });
}
