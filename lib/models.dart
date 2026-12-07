import 'dart:convert';

import 'i18n.dart';

class AppUser {
  /// Firebase user id.
  final String id;
  final String name;

  /// Guest profiles have no name or PIN (Firebase anonymous sign-in).
  /// Their progress is kept until they log out, or carried over if they
  /// create an account.
  final bool isGuest;
  const AppUser({required this.id, required this.name, this.isGuest = false});

  String displayName(AppLang lang) =>
      isGuest ? const Tr('Bisita', 'Guest').of(lang) : name;
}

/// Reads a bilingual field: `key` is Filipino, `key_en` is English. Falls back
/// to Filipino when no English text was given.
Tr _tr(Map<String, Object?> m, String key) {
  final fil = m[key] as String;
  final en = m['${key}_en'] as String?;
  return Tr(fil, (en == null || en.isEmpty) ? fil : en);
}

class LessonModule {
  final String id;
  final Tr title;
  final Tr subtitle;
  final String icon;
  const LessonModule({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  factory LessonModule.fromMap(Map<String, Object?> m) => LessonModule(
        id: m['id'] as String,
        title: _tr(m, 'title'),
        subtitle: _tr(m, 'subtitle'),
        icon: m['icon'] as String,
      );
}

class LessonStep {
  final Tr title;
  final Tr text;
  final String icon;
  const LessonStep({required this.title, required this.text, required this.icon});

  factory LessonStep.fromJson(Map<String, dynamic> j) => LessonStep(
        title: _tr(j, 'title'),
        text: _tr(j, 'text'),
        icon: j['icon'] as String,
      );
}

class Lesson {
  final String id;
  final String moduleId;
  final Tr title;
  final String icon;
  final List<LessonStep> steps;
  const Lesson({
    required this.id,
    required this.moduleId,
    required this.title,
    required this.icon,
    required this.steps,
  });

  factory Lesson.fromMap(Map<String, Object?> m) {
    final steps = (jsonDecode(m['steps'] as String) as List<dynamic>)
        .map((e) => LessonStep.fromJson(e as Map<String, dynamic>))
        .toList();
    return Lesson(
      id: m['id'] as String,
      moduleId: m['module_id'] as String,
      title: _tr(m, 'title'),
      icon: m['icon'] as String,
      steps: steps,
    );
  }
}

class LessonProgress {
  final int lastStep;
  final bool completed;
  /// Best practice score so far: steps done without a hint or mistake.
  /// (Stored in Firestore as practiceScore / practiceTotal.)
  final int? practiceScore;
  final int? practiceTotal;
  final String? updatedAt;
  const LessonProgress({
    this.lastStep = 0,
    this.completed = false,
    this.practiceScore,
    this.practiceTotal,
    this.updatedAt,
  });

  bool get started => completed || lastStep > 0;

  factory LessonProgress.fromFirestore(Map<String, dynamic> m) =>
      LessonProgress(
        lastStep: (m['lastStep'] as num?)?.toInt() ?? 0,
        completed: m['completed'] == true,
        practiceScore: (m['practiceScore'] as num?)?.toInt(),
        practiceTotal: (m['practiceTotal'] as num?)?.toInt(),
        updatedAt: m['updatedAt'] as String?,
      );
}

/// Everything the list/home/progress screens need in one load.
class Catalog {
  final List<LessonModule> modules;
  final Map<String, List<Lesson>> lessons; // by module id
  final Map<String, LessonProgress> progress; // by lesson id
  const Catalog({
    required this.modules,
    required this.lessons,
    required this.progress,
  });

  List<Lesson> get allLessons => [
        for (final m in modules) ...?lessons[m.id],
      ];

  LessonProgress progressOf(String lessonId) =>
      progress[lessonId] ?? const LessonProgress();

  int get completedCount =>
      allLessons.where((l) => progressOf(l.id).completed).length;

  /// Lessons whose practice has been finished at least once.
  int get practicesDone =>
      allLessons.where((l) => progressOf(l.id).practiceScore != null).length;

  /// Average best practice score in percent, or null if none was done.
  int? get averagePracticePercent {
    var sum = 0.0;
    var n = 0;
    for (final l in allLessons) {
      final p = progressOf(l.id);
      if (p.practiceScore != null && (p.practiceTotal ?? 0) > 0) {
        sum += p.practiceScore! / p.practiceTotal!;
        n++;
      }
    }
    return n == 0 ? null : (sum / n * 100).round();
  }

  /// Most recently touched unfinished lesson, else the first unfinished one.
  Lesson? get continueLesson {
    Lesson? recent;
    var recentStamp = '';
    for (final l in allLessons) {
      final p = progressOf(l.id);
      final stamp = p.updatedAt ?? '';
      if (p.started && !p.completed && stamp.compareTo(recentStamp) >= 0) {
        recent = l;
        recentStamp = stamp;
      }
    }
    if (recent != null) return recent;
    for (final l in allLessons) {
      if (!progressOf(l.id).completed) return l;
    }
    return null;
  }
}
