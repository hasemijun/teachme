// Sanity checks for the bundled lesson content. Run with: flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:teachme/content.dart';
import 'package:teachme/practice/scenarios.dart';

void expectText(Object? value, String reason) {
  expect(value is String && value.trim().isNotEmpty, isTrue, reason: reason);
}

void main() {
  test('seed content is well-formed', () {
    final moduleIds = seedModules.map((m) => m['id']).toSet();
    expect(seedLessons, isNotEmpty);

    final lessonIds = <Object?>{};
    for (final l in seedLessons) {
      final id = l['id'];
      expect(lessonIds.add(id), isTrue, reason: 'duplicate lesson id $id');
      expect(moduleIds.contains(l['module_id']), isTrue, reason: '$id module');
      final steps = l['steps'] as List;
      expect(steps, isNotEmpty, reason: '$id has no steps');
    }
  });

  test('every text has Filipino and English', () {
    for (final m in seedModules) {
      for (final k in ['title', 'title_en', 'subtitle', 'subtitle_en']) {
        expectText(m[k], 'module ${m['id']} $k');
      }
    }
    for (final l in seedLessons) {
      final id = l['id'];
      expectText(l['title'], '$id title');
      expectText(l['title_en'], '$id title_en');
      for (final s in (l['steps'] as List).cast<Map>()) {
        for (final k in ['title', 'text', 'title_en', 'text_en']) {
          expectText(s[k], '$id step $k');
        }
      }
    }
    for (final f in faqs) {
      for (final k in ['q', 'a', 'q_en', 'a_en']) {
        expectText(f[k], 'faq $k');
      }
    }
  });

  test('every lesson has a hands-on practice', () {
    for (final l in seedLessons) {
      final id = l['id'] as String;
      final p = practiceScenarios[id];
      expect(p, isNotNull, reason: '$id has no practice');
      expect(p!.steps.length, greaterThanOrEqualTo(3), reason: id);
      for (final s in p.steps) {
        expect(s.done, isNotEmpty, reason: '$id step without a goal');
        expect(s.text.fil.trim(), isNotEmpty);
        expect(s.text.en.trim(), isNotEmpty);
      }
    }
    expect(practiceScenarios.keys.toSet(),
        seedLessons.map((l) => l['id']).toSet());
  });
}
