import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'content.dart';
import 'i18n.dart';
import 'models.dart';

/// A sign-in or profile problem, with the message in both languages.
class AuthException implements Exception {
  final Tr message;
  AuthException(this.message);
  @override
  String toString() => message.fil;
}

/// Accounts and progress in Firebase; settings on the phone.
///
/// Firebase layout (see firestore.rules and docs/FIREBASE.md):
///
///   users/{uid}                   { name, isGuest, createdAt }
///   users/{uid}/progress/{lesson} { lastStep, completed, practiceScore,
///                                   practiceTotal, updatedAt }
///   usernames/{sha256(name)}      { uid, email }
///
/// Sign-in is Firebase email/password: each account gets a made-up email
/// address (never used for mail) and the 6-digit PIN is the password.
/// `usernames` maps a name to that address, so people only type their name.
///
/// Firestore keeps a cache on the phone: once signed in, lessons and
/// progress work offline and sync when the phone is back online. Creating
/// an account, logging in and starting as a guest need the internet.
class AppDb {
  AppDb({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _authOverride = auth,
        _fsOverride = firestore;

  /// The app-wide instance. Tests replace it with one using fakes.
  static AppDb instance = AppDb();

  final FirebaseAuth? _authOverride;
  final FirebaseFirestore? _fsOverride;
  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;
  FirebaseFirestore get _fs => _fsOverride ?? FirebaseFirestore.instance;

  static const int maxNameLength = 40;
  static const int pinLength = 6;

  /// Domain for the made-up sign-in addresses. `.invalid` is reserved
  /// (RFC 2606), so no mail can ever be sent to it.
  static const String _emailDomain = 'users.teachme.invalid';

  CollectionReference<Map<String, dynamic>> get _users =>
      _fs.collection('users');
  CollectionReference<Map<String, dynamic>> get _usernames =>
      _fs.collection('usernames');
  CollectionReference<Map<String, dynamic>> _progress(String uid) =>
      _users.doc(uid).collection('progress');

  // ───────────── Settings (on the phone) ─────────────

  Future<AppLang> loadLanguage() async =>
      AppLang.fromCode((await SharedPreferences.getInstance()).getString('lang'));

  Future<void> saveLanguage(AppLang lang) async =>
      (await SharedPreferences.getInstance()).setString('lang', lang.code);

  /// The UI scale setting: null means automatic.
  Future<double?> loadUiScale() async =>
      (await SharedPreferences.getInstance()).getDouble('ui_scale');

  Future<void> saveUiScale(double? scale) async {
    final p = await SharedPreferences.getInstance();
    scale == null ? await p.remove('ui_scale') : await p.setDouble('ui_scale', scale);
  }

  // ───────────── Errors ─────────────

  static final _nameTaken = AuthException(const Tr(
    'May gumagamit nang may ganitong pangalan.',
    'Someone is already using this name.',
  ));
  static final _wrongLogin = AuthException(const Tr(
    'Mali ang pangalan o PIN. Subukan muli.',
    'Wrong name or PIN. Please try again.',
  ));
  static final _tooMany = AuthException(const Tr(
    'Masyadong maraming maling PIN. Maghintay ng ilang minuto at subukan muli.',
    'Too many wrong PINs. Wait a few minutes and try again.',
  ));
  static final _offline = AuthException(const Tr(
    'Kailangan ng internet para dito. Kumonekta sa Wi-Fi o mobile data at subukan muli.',
    'This needs the internet. Connect to Wi-Fi or mobile data and try again.',
  ));
  static final _wrongCurrentPin = AuthException(const Tr(
    'Mali ang kasalukuyang PIN.',
    'The current PIN is wrong.',
  ));

  /// Turns Firebase errors into plain, bilingual messages.
  AuthException _translate(FirebaseAuthException e, {AuthException? wrong}) {
    switch (e.code) {
      case 'wrong-password':
      case 'invalid-credential':
      case 'user-not-found':
      case 'invalid-email':
        return wrong ?? _wrongLogin;
      case 'too-many-requests':
      case 'user-disabled':
        return _tooMany;
      case 'network-request-failed':
        return _offline;
      case 'email-already-in-use':
      case 'credential-already-in-use':
        return _nameTaken;
      default:
        return AuthException(Tr(
          'May problema: ${e.code}. Subukan muli.',
          'Something went wrong: ${e.code}. Please try again.',
        ));
    }
  }

  /// Turns Firestore errors (not sign-in ones) into plain messages.
  AuthException _storeError(FirebaseException e) {
    if (e.code == 'unavailable' || e.code == 'deadline-exceeded') {
      return _offline;
    }
    return AuthException(Tr(
      'May problema: ${e.code}. Subukan muli.',
      'Something went wrong: ${e.code}. Please try again.',
    ));
  }

  // ───────────── Checks ─────────────

  void _checkPin(String pin) {
    if (!RegExp(r'^\d{6}$').hasMatch(pin)) {
      throw AuthException(
        const Tr('Ang PIN ay dapat 6 na numero.', 'The PIN must be 6 digits.'),
      );
    }
  }

  void _checkName(String n) {
    if (n.isEmpty) {
      throw AuthException(
        const Tr('Ilagay ang inyong pangalan.', 'Please enter your name.'),
      );
    }
    if (n.length > maxNameLength) {
      throw AuthException(const Tr(
        'Masyadong mahaba ang pangalan (hanggang 40 titik lang).',
        'The name is too long (40 characters at most).',
      ));
    }
    // No hidden control or formatting characters (newlines, tabs,
    // right-to-left overrides) that could make two names look the same.
    if (RegExp(r'[\u0000-\u001F\u007F-\u009F\u200B-\u200F\u202A-\u202E\u2066-\u2069\uFEFF]')
        .hasMatch(n)) {
      throw AuthException(const Tr(
        'May hindi puwedeng titik sa pangalan.',
        'The name has characters that are not allowed.',
      ));
    }
  }

  /// Document id for a name: case-insensitive, and a hash so the list of
  /// names cannot be read from the database.
  static String nameKey(String name) =>
      sha256.convert(utf8.encode(name.trim().toLowerCase())).toString();

  static String _newEmail() {
    final r = Random.secure();
    final id = List.generate(16, (_) => r.nextInt(256))
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    return 'u$id@$_emailDomain';
  }

  // ───────────── Accounts ─────────────

  Future<AppUser?> currentUser() async {
    final u = _auth.currentUser;
    if (u == null) return null;
    final doc = await _users.doc(u.uid).get();
    final data = doc.data();
    if (data == null) {
      // Signed in, but the profile is missing (e.g. sign-up was cut off).
      if (u.isAnonymous) return AppUser(id: u.uid, name: '', isGuest: true);
      return null;
    }
    return AppUser(
      id: u.uid,
      name: data['name'] as String? ?? '',
      isGuest: data['isGuest'] == true,
    );
  }

  /// Claims [name] for the signed-in user (fails if someone else has it).
  Future<void> _claimName(String uid, String name, String email) async {
    try {
      await _usernames.doc(nameKey(name)).set({'uid': uid, 'email': email});
    } on FirebaseException catch (e) {
      // The security rules refuse to overwrite another user's name.
      if (e.code == 'permission-denied') throw _nameTaken;
      rethrow;
    }
  }

  Future<bool> _nameFree(String name) async =>
      !(await _usernames.doc(nameKey(name)).get()).exists;

  Future<AppUser> register(String name, String pin) async {
    final n = name.trim();
    _checkName(n);
    _checkPin(pin);
    try {
      if (!await _nameFree(n)) throw _nameTaken;
      final email = _newEmail();
      final cred =
          await _auth.createUserWithEmailAndPassword(email: email, password: pin);
      final uid = cred.user!.uid;
      try {
        await _claimName(uid, n, email);
      } catch (_) {
        await cred.user!.delete(); // someone took the name at the same moment
        rethrow;
      }
      await _users.doc(uid).set({
        'name': n,
        'isGuest': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return AppUser(id: uid, name: n);
    } on FirebaseAuthException catch (e) {
      throw _translate(e);
    } on FirebaseException catch (e) {
      throw _storeError(e);
    }
  }

  Future<AppUser> login(String name, String pin) async {
    final n = name.trim();
    if (n.isEmpty || !RegExp(r'^\d{6}$').hasMatch(pin)) throw _wrongLogin;
    try {
      final entry = await _usernames.doc(nameKey(n)).get();
      final email = entry.data()?['email'] as String?;
      // Unknown name: same message as a wrong PIN, so the reply does not
      // reveal which names have accounts.
      if (email == null) throw _wrongLogin;
      final cred =
          await _auth.signInWithEmailAndPassword(email: email, password: pin);
      final user = await currentUser();
      if (user == null) throw _wrongLogin;
      return AppUser(id: cred.user!.uid, name: user.name);
    } on FirebaseAuthException catch (e) {
      throw _translate(e);
    } on FirebaseException catch (e) {
      throw _storeError(e);
    }
  }

  /// Signs in as a guest (Firebase anonymous sign-in). A guest can later
  /// create an account and keep their progress.
  Future<AppUser> continueAsGuest() async {
    try {
      final cred = await _auth.signInAnonymously();
      final uid = cred.user!.uid;
      await _users.doc(uid).set({
        'name': '',
        'isGuest': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return AppUser(id: uid, name: '', isGuest: true);
    } on FirebaseAuthException catch (e) {
      throw _translate(e);
    } on FirebaseException catch (e) {
      throw _storeError(e);
    }
  }

  /// Turns the guest profile into a normal account, keeping its progress.
  Future<AppUser> convertGuest(AppUser guest, String name, String pin) async {
    final n = name.trim();
    _checkName(n);
    _checkPin(pin);
    final u = _auth.currentUser;
    if (u == null || u.uid != guest.id) throw _wrongLogin;
    try {
      if (!await _nameFree(n)) throw _nameTaken;
      final email = _newEmail();
      await _claimName(u.uid, n, email);
      try {
        await u.linkWithCredential(
            EmailAuthProvider.credential(email: email, password: pin));
      } catch (_) {
        await _usernames.doc(nameKey(n)).delete();
        rethrow;
      }
      await _users.doc(u.uid).update({'name': n, 'isGuest': false});
      return AppUser(id: u.uid, name: n);
    } on FirebaseAuthException catch (e) {
      throw _translate(e);
    } on FirebaseException catch (e) {
      throw _storeError(e);
    }
  }

  /// Ends the session. A guest's profile, progress and account are erased.
  Future<void> logout(AppUser user) async {
    final u = _auth.currentUser;
    if (user.isGuest && u != null && u.isAnonymous) {
      await resetProgress(u.uid);
      await _users.doc(u.uid).delete();
      try {
        await u.delete();
      } on FirebaseAuthException {
        // Offline or expired: the account is left empty and signed out.
      }
    }
    await _auth.signOut();
  }

  /// Changes the name and/or PIN. A new PIN needs the current one, so
  /// someone holding an unlocked phone cannot take over the account.
  Future<AppUser> updateProfile(
    AppUser u, {
    String? name,
    String? pin,
    String? currentPin,
  }) async {
    final fu = _auth.currentUser;
    if (fu == null || fu.uid != u.id) throw _wrongLogin;
    var newName = u.name;
    try {
      final n = name?.trim() ?? '';
      if (pin != null && pin.isNotEmpty) {
        _checkPin(pin);
        final email = fu.email;
        if (email == null) throw _wrongLogin;
        try {
          await fu.reauthenticateWithCredential(EmailAuthProvider.credential(
              email: email, password: currentPin ?? ''));
        } on FirebaseAuthException catch (e) {
          throw _translate(e, wrong: _wrongCurrentPin);
        }
        await fu.updatePassword(pin);
      }
      if (n.isNotEmpty && n != u.name) {
        _checkName(n);
        final sameName = nameKey(n) == nameKey(u.name);
        if (!sameName && !await _nameFree(n)) throw _nameTaken;
        final email = fu.email!;
        if (!sameName) {
          await _claimName(fu.uid, n, email);
          await _usernames.doc(nameKey(u.name)).delete();
        }
        await _users.doc(fu.uid).update({'name': n});
        newName = n;
      }
      return AppUser(id: u.id, name: newName);
    } on FirebaseAuthException catch (e) {
      throw _translate(e);
    } on FirebaseException catch (e) {
      throw _storeError(e);
    }
  }

  // ───────────── Lessons & progress ─────────────

  Future<void> resetProgress(String userId) async {
    final docs = await _progress(userId).get();
    final batch = _fs.batch();
    for (final d in docs.docs) {
      batch.delete(d.reference);
    }
    await batch.commit();
  }

  /// Lessons are built into the app (lib/content.dart); progress comes from
  /// Firestore (or its offline cache).
  Future<Catalog> loadCatalog(String userId) async {
    final modules = [
      for (final m in seedModules) LessonModule.fromMap(m),
    ]..sort((a, b) => _sortOf(seedModules, a.id).compareTo(_sortOf(seedModules, b.id)));
    final lessons = <String, List<Lesson>>{};
    final sorted = [...seedLessons]
      ..sort((a, b) => (a['sort'] as int).compareTo(b['sort'] as int));
    for (final l in sorted) {
      final lesson = Lesson.fromMap({...l, 'steps': jsonEncode(l['steps'])});
      lessons.putIfAbsent(lesson.moduleId, () => []).add(lesson);
    }
    final progress = <String, LessonProgress>{};
    for (final d in (await _progress(userId).get()).docs) {
      progress[d.id] = LessonProgress.fromFirestore(d.data());
    }
    return Catalog(modules: modules, lessons: lessons, progress: progress);
  }

  static int _sortOf(List<Map<String, Object>> list, String id) =>
      list.firstWhere((m) => m['id'] == id)['sort'] as int;

  /// Remembers where the user is. Reaching the last step marks the lesson
  /// done. Works offline (written to the cache, synced later).
  Future<void> saveStep(
    String userId,
    String lessonId,
    int step,
    int totalSteps,
  ) async {
    final ref = _progress(userId).doc(lessonId);
    final old = (await ref.get()).data();
    final done = old?['completed'] == true || step >= totalSteps - 1;
    await ref.set({
      'lastStep': step,
      'completed': done,
      'updatedAt': DateTime.now().toIso8601String(),
    }, SetOptions(merge: true));
  }

  /// Keeps the best practice score for the lesson (steps done without a
  /// hint or mistake, out of [total]).
  Future<void> savePractice(
    String userId,
    String lessonId,
    int score,
    int total,
  ) async {
    final ref = _progress(userId).doc(lessonId);
    final old = (await ref.get()).data();
    final best = old?['practiceScore'] as int?;
    await ref.set({
      if (old == null) 'lastStep': 0,
      if (old == null) 'completed': false,
      'practiceScore': (best == null || score > best) ? score : best,
      'practiceTotal': total,
      'updatedAt': DateTime.now().toIso8601String(),
    }, SetOptions(merge: true));
  }
}
