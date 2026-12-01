import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'content.dart';
import 'i18n.dart';
import 'models.dart';
import 'pin_hash.dart';

/// A sign-in or profile problem, with the message in both languages.
class AuthException implements Exception {
  final Tr message;
  AuthException(this.message);
  @override
  String toString() => message.fil;
}

/// Name stored for the guest row. Never shown (the UI shows “Bisita” /
/// “Guest”), and it cannot be used to log in because the guest has no PIN.
const String _guestName = '__guest__';

/// Local SQLite database: accounts, session, lessons and per-user progress.
class AppDb {
  AppDb._();
  static final AppDb instance = AppDb._();

  Database? _db;
  Future<Database> get db async => _db ??= await _open();

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), 'teachme.db');
    return openDatabase(
      path,
      version: 4,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onOpen: _onOpen,
    );
  }

  Future<void> _onCreate(Database d, int version) async {
    await d.execute('''
      CREATE TABLE users(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE COLLATE NOCASE,
        pin_hash TEXT NOT NULL,
        created_at TEXT NOT NULL,
        is_guest INTEGER NOT NULL DEFAULT 0,
        failed_attempts INTEGER NOT NULL DEFAULT 0,
        locked_until TEXT
      )''');
    await d.execute('''
      CREATE TABLE app_state(
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )''');
    await d.execute('''
      CREATE TABLE modules(
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        title_en TEXT,
        subtitle TEXT NOT NULL,
        subtitle_en TEXT,
        icon TEXT NOT NULL,
        sort INTEGER NOT NULL
      )''');
    await d.execute('''
      CREATE TABLE lessons(
        id TEXT PRIMARY KEY,
        module_id TEXT NOT NULL,
        title TEXT NOT NULL,
        title_en TEXT,
        icon TEXT NOT NULL,
        sort INTEGER NOT NULL,
        steps TEXT NOT NULL
      )''');
    await d.execute('''
      CREATE TABLE progress(
        user_id INTEGER NOT NULL,
        lesson_id TEXT NOT NULL,
        last_step INTEGER NOT NULL DEFAULT 0,
        completed INTEGER NOT NULL DEFAULT 0,
        quiz_score INTEGER,
        quiz_total INTEGER,
        updated_at TEXT NOT NULL,
        PRIMARY KEY (user_id, lesson_id)
      )''');
  }

  /// Version 2: English text for lessons, and guest profiles.
  /// Version 3: practice on a pretend phone replaces the text quiz.
  /// Version 4: salted PIN hashes and login lockout.
  /// Accounts and progress are kept; lessons are re-seeded by [_onOpen].
  Future<void> _onUpgrade(Database d, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await d.execute(
          'ALTER TABLE users ADD COLUMN is_guest INTEGER NOT NULL DEFAULT 0');
      await d.execute('ALTER TABLE modules ADD COLUMN title_en TEXT');
      await d.execute('ALTER TABLE modules ADD COLUMN subtitle_en TEXT');
      await d.execute('ALTER TABLE lessons ADD COLUMN title_en TEXT');
    }
    if (oldVersion < 3) {
      // The text quiz was replaced by hands-on practice: the lessons table
      // loses its questions column (it is re-seeded right after, see
      // [_onOpen]) and old quiz scores are cleared, since they used a
      // different scale. Accounts and lesson progress are kept.
      await d.execute('DROP TABLE lessons');
      await d.execute('''
        CREATE TABLE lessons(
          id TEXT PRIMARY KEY,
          module_id TEXT NOT NULL,
          title TEXT NOT NULL,
          title_en TEXT,
          icon TEXT NOT NULL,
          sort INTEGER NOT NULL,
          steps TEXT NOT NULL
        )''');
      await d.execute(
          'UPDATE progress SET quiz_score = NULL, quiz_total = NULL');
    }
    if (oldVersion < 4) {
      // Login lockout. Old unsalted PIN hashes are upgraded to salted
      // PBKDF2 at each user's next successful login (see [login]).
      await d.execute('ALTER TABLE users '
          'ADD COLUMN failed_attempts INTEGER NOT NULL DEFAULT 0');
      await d.execute('ALTER TABLE users ADD COLUMN locked_until TEXT');
    }
  }

  /// Seeds (or re-seeds) lesson content when [kContentVersion] changes.
  Future<void> _onOpen(Database d) async {
    final rows = await d.query(
      'app_state',
      where: 'key = ?',
      whereArgs: ['content_version'],
      limit: 1,
    );
    final current = rows.isEmpty ? null : rows.first['value'] as String?;
    if (current != '$kContentVersion') {
      await _seed(d);
    }
  }

  Future<void> _seed(Database d) async {
    await d.transaction((txn) async {
      await txn.delete('modules');
      await txn.delete('lessons');
      for (final m in seedModules) {
        await txn.insert('modules', m);
      }
      for (final l in seedLessons) {
        await txn.insert('lessons', {
          'id': l['id'],
          'module_id': l['module_id'],
          'title': l['title'],
          'title_en': l['title_en'],
          'icon': l['icon'],
          'sort': l['sort'],
          'steps': jsonEncode(l['steps']),
        });
      }
      await txn.insert(
        'app_state',
        {'key': 'content_version', 'value': '$kContentVersion'},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  // ───────────── Settings ─────────────

  Future<AppLang> loadLanguage() async {
    final d = await db;
    final rows = await d.query(
      'app_state',
      where: 'key = ?',
      whereArgs: ['lang'],
      limit: 1,
    );
    return AppLang.fromCode(rows.isEmpty ? null : rows.first['value'] as String?);
  }

  Future<void> saveLanguage(AppLang lang) async {
    final d = await db;
    await d.insert(
      'app_state',
      {'key': 'lang', 'value': lang.code},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// The UI scale setting: null means automatic, otherwise a factor
  /// such as 0.75.
  Future<double?> loadUiScale() async {
    final d = await db;
    final rows = await d.query(
      'app_state',
      where: 'key = ?',
      whereArgs: ['ui_scale'],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return double.tryParse(rows.first['value'] as String); // 'auto' -> null
  }

  Future<void> saveUiScale(double? scale) async {
    final d = await db;
    await d.insert(
      'app_state',
      {'key': 'ui_scale', 'value': scale == null ? 'auto' : scale.toStringAsFixed(2)},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ───────────── Accounts ─────────────

  /// PBKDF2 rounds for new PIN hashes. Tests lower it to run fast.
  @visibleForTesting
  static int pinIterations = PinHash.iterations;

  /// Wrong PINs allowed before the account is locked for a while.
  static const int maxPinAttempts = 5;

  /// Hashing is slow on purpose, so it runs off the UI thread.
  Future<String> _hash(String pin) {
    final iter = pinIterations;
    return Isolate.run(() => PinHash.hash(pin, iter: iter));
  }

  Future<bool> _verify(String pin, String stored) =>
      Isolate.run(() => PinHash.verify(pin, stored));

  /// Lock time after [failed] wrong PINs in a row: 1 minute at the 5th,
  /// then doubling (2, 4, 8, 16) up to 30 minutes.
  static Duration lockFor(int failed) {
    if (failed < maxPinAttempts) return Duration.zero;
    final minutes = 1 << (failed - maxPinAttempts).clamp(0, 5);
    return Duration(minutes: minutes > 30 ? 30 : minutes);
  }

  static AuthException _locked(DateTime until) {
    final mins = until.difference(DateTime.now()).inSeconds ~/ 60 + 1;
    return AuthException(Tr(
      'Masyadong maraming maling PIN. Subukan muli pagkatapos ng $mins minuto.',
      'Too many wrong PINs. Try again in $mins minute${mins == 1 ? '' : 's'}.',
    ));
  }

  static final _wrongLogin = AuthException(const Tr(
    'Mali ang pangalan o PIN. Subukan muli.',
    'Wrong name or PIN. Please try again.',
  ));

  /// Checks [pin] for an account, counting wrong tries and locking the
  /// account after [maxPinAttempts]. Upgrades an old-style hash on success.
  /// Throws [AuthException] when locked or wrong.
  Future<void> _checkAccountPin(
    Database d,
    Map<String, Object?> row,
    String pin, {
    AuthException? wrong,
  }) async {
    final id = row['id'] as int;
    final lockedUntil = DateTime.tryParse(row['locked_until'] as String? ?? '');
    if (lockedUntil != null && lockedUntil.isAfter(DateTime.now())) {
      throw _locked(lockedUntil);
    }
    final stored = row['pin_hash'] as String;
    if (await _verify(pin, stored)) {
      await d.update(
        'users',
        {
          'failed_attempts': 0,
          'locked_until': null,
          if (PinHash.isLegacy(stored)) 'pin_hash': await _hash(pin),
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      return;
    }
    final failed = (row['failed_attempts'] as int? ?? 0) + 1;
    final lock = lockFor(failed);
    final until = lock == Duration.zero ? null : DateTime.now().add(lock);
    await d.update(
      'users',
      {'failed_attempts': failed, 'locked_until': until?.toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
    if (until != null) throw _locked(until);
    throw wrong ?? _wrongLogin;
  }

  void _checkPin(String pin) {
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
      throw AuthException(
        const Tr('Ang PIN ay dapat 4 na numero.', 'The PIN must be 4 digits.'),
      );
    }
  }

  Future<void> _setSession(int userId) async {
    final d = await db;
    await d.insert(
      'app_state',
      {'key': 'user_id', 'value': '$userId'},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<AppUser?> currentUser() async {
    final d = await db;
    final s = await d.query(
      'app_state',
      where: 'key = ?',
      whereArgs: ['user_id'],
      limit: 1,
    );
    if (s.isEmpty) return null;
    final id = int.tryParse(s.first['value'] as String);
    if (id == null) return null;
    final u = await d.query('users', where: 'id = ?', whereArgs: [id], limit: 1);
    if (u.isEmpty) return null;
    return _userFrom(u.first);
  }

  AppUser _userFrom(Map<String, Object?> row) => AppUser(
        id: row['id'] as int,
        name: row['name'] as String,
        isGuest: (row['is_guest'] as int? ?? 0) == 1,
      );

  static final _nameTaken = AuthException(
    const Tr(
      'May gumagamit nang may ganitong pangalan.',
      'Someone is already using this name.',
    ),
  );

  static const int maxNameLength = 40;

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
    if (n.toLowerCase() == _guestName) throw _nameTaken;
  }

  Future<AppUser> register(String name, String pin) async {
    final n = name.trim();
    _checkName(n);
    _checkPin(pin);
    final d = await db;
    final exists = await d.query(
      'users',
      where: 'name = ? COLLATE NOCASE',
      whereArgs: [n],
      limit: 1,
    );
    if (exists.isNotEmpty) throw _nameTaken;
    final id = await d.insert('users', {
      'name': n,
      'pin_hash': await _hash(pin),
      'created_at': DateTime.now().toIso8601String(),
    });
    await _setSession(id);
    return AppUser(id: id, name: n);
  }

  Future<AppUser> login(String name, String pin) async {
    final n = name.trim();
    final d = await db;
    final rows = await d.query(
      'users',
      where: 'name = ? COLLATE NOCASE AND is_guest = 0',
      whereArgs: [n],
      limit: 1,
    );
    if (rows.isEmpty) {
      // Same work and same message as a wrong PIN, so the reply does not
      // reveal which names have accounts.
      await _verify(pin, _dummyHash);
      throw _wrongLogin;
    }
    await _checkAccountPin(d, rows.first, pin);
    final u = _userFrom(rows.first);
    await _setSession(u.id);
    return u;
  }

  /// A well-formed hash no PIN matches; checking it costs the same as a
  /// real account, so unknown names take as long as wrong PINs.
  static const String _dummyHash = r'pbkdf2-sha256$100000$'
      r'AAAAAAAAAAAAAAAAAAAAAA==$AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=';

  /// Signs in with the guest profile (no name or PIN). There is at most one
  /// guest on the phone; a fresh one starts with no progress.
  Future<AppUser> continueAsGuest() async {
    final d = await db;
    final rows = await d.query(
      'users',
      where: 'is_guest = 1',
      orderBy: 'id',
      limit: 1,
    );
    final int id;
    if (rows.isNotEmpty) {
      id = rows.first['id'] as int;
    } else {
      id = await d.insert('users', {
        'name': _guestName,
        'pin_hash': '', // no PIN: a hash never equals ''
        'created_at': DateTime.now().toIso8601String(),
        'is_guest': 1,
      });
    }
    await _setSession(id);
    return AppUser(id: id, name: _guestName, isGuest: true);
  }

  /// Turns the guest profile into a normal account, keeping its progress.
  Future<AppUser> convertGuest(AppUser guest, String name, String pin) async {
    final n = name.trim();
    _checkName(n);
    _checkPin(pin);
    final d = await db;
    final clash = await d.query(
      'users',
      where: 'name = ? COLLATE NOCASE AND id != ?',
      whereArgs: [n, guest.id],
      limit: 1,
    );
    if (clash.isNotEmpty) throw _nameTaken;
    await d.update(
      'users',
      {'name': n, 'pin_hash': await _hash(pin), 'is_guest': 0},
      where: 'id = ?',
      whereArgs: [guest.id],
    );
    return AppUser(id: guest.id, name: n);
  }

  /// Ends the session. A guest's profile and progress are erased.
  Future<void> logout(AppUser user) async {
    final d = await db;
    await d.transaction((txn) async {
      await txn.delete('app_state', where: 'key = ?', whereArgs: ['user_id']);
      if (user.isGuest) {
        await txn.delete('progress', where: 'user_id = ?', whereArgs: [user.id]);
        await txn.delete(
          'users',
          where: 'id = ? AND is_guest = 1',
          whereArgs: [user.id],
        );
      }
    });
  }

  /// Changes the name and/or PIN. A new PIN needs the current one
  /// ([currentPin]), so someone holding an unlocked phone cannot take over
  /// the account.
  Future<AppUser> updateProfile(
    AppUser u, {
    String? name,
    String? pin,
    String? currentPin,
  }) async {
    final d = await db;
    final values = <String, Object?>{};
    var newName = u.name;
    final n = name?.trim() ?? '';
    if (n.isNotEmpty && n != u.name) {
      _checkName(n);
      final clash = await d.query(
        'users',
        where: 'name = ? COLLATE NOCASE AND id != ?',
        whereArgs: [n, u.id],
        limit: 1,
      );
      if (clash.isNotEmpty) throw _nameTaken;
      values['name'] = n;
      newName = n;
    }
    if (pin != null && pin.isNotEmpty) {
      _checkPin(pin);
      final row = await d.query('users', where: 'id = ?', whereArgs: [u.id]);
      if (row.isEmpty) throw _wrongLogin;
      await _checkAccountPin(
        d,
        row.first,
        currentPin ?? '',
        wrong: AuthException(const Tr(
          'Mali ang kasalukuyang PIN.',
          'The current PIN is wrong.',
        )),
      );
      values['pin_hash'] = await _hash(pin);
    }
    if (values.isNotEmpty) {
      await d.update('users', values, where: 'id = ?', whereArgs: [u.id]);
    }
    return AppUser(id: u.id, name: newName);
  }

  Future<void> resetProgress(int userId) async {
    final d = await db;
    await d.delete('progress', where: 'user_id = ?', whereArgs: [userId]);
  }

  // ───────────── Lessons & progress ─────────────

  Future<Catalog> loadCatalog(int userId) async {
    final d = await db;
    final modules = (await d.query('modules', orderBy: 'sort'))
        .map(LessonModule.fromMap)
        .toList();

    final lessons = <String, List<Lesson>>{};
    for (final r in await d.query('lessons', orderBy: 'sort')) {
      final l = Lesson.fromMap(r);
      lessons.putIfAbsent(l.moduleId, () => []).add(l);
    }

    final progress = <String, LessonProgress>{};
    final rows = await d.query(
      'progress',
      where: 'user_id = ?',
      whereArgs: [userId],
    );
    for (final r in rows) {
      progress[r['lesson_id'] as String] = LessonProgress.fromMap(r);
    }
    return Catalog(modules: modules, lessons: lessons, progress: progress);
  }

  Future<void> _ensureRow(Database d, int userId, String lessonId) async {
    await d.insert(
      'progress',
      {
        'user_id': userId,
        'lesson_id': lessonId,
        'last_step': 0,
        'completed': 0,
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  /// Remembers where the user is. Reaching the last step marks the lesson done.
  Future<void> saveStep(
    int userId,
    String lessonId,
    int step,
    int totalSteps,
  ) async {
    final d = await db;
    await _ensureRow(d, userId, lessonId);
    final reachedEnd = step >= totalSteps - 1;
    await d.rawUpdate(
      'UPDATE progress SET last_step = ?, '
      'completed = CASE WHEN completed = 1 OR ? = 1 THEN 1 ELSE 0 END, '
      'updated_at = ? WHERE user_id = ? AND lesson_id = ?',
      [
        step,
        reachedEnd ? 1 : 0,
        DateTime.now().toIso8601String(),
        userId,
        lessonId,
      ],
    );
  }

  /// Keeps the best practice score for the lesson (steps done without a
  /// hint or mistake, out of [total]).
  Future<void> savePractice(
    int userId,
    String lessonId,
    int score,
    int total,
  ) async {
    final d = await db;
    await _ensureRow(d, userId, lessonId);
    await d.rawUpdate(
      'UPDATE progress SET '
      'quiz_score = CASE WHEN quiz_score IS NULL OR quiz_score < ? THEN ? ELSE quiz_score END, '
      'quiz_total = ?, updated_at = ? WHERE user_id = ? AND lesson_id = ?',
      [score, score, total, DateTime.now().toIso8601String(), userId, lessonId],
    );
  }
}
