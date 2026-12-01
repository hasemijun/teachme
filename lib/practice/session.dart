import 'package:flutter/foundation.dart';

import '../i18n.dart';
import 'sim.dart';

/// One thing the learner has to do on the pretend phone.
class PracticeStep {
  /// What to do, shown above the phone.
  final Tr text;

  /// Any of these events completes the step.
  final Set<String> done;

  /// Which part of the phone to highlight when the learner asks for help.
  /// It can depend on where they are (e.g. home screen vs. inside an app).
  final String? Function(PhoneSim sim)? hint;

  /// Events that are wrong here, with a short explanation. They count
  /// against the score.
  final Map<String, Tr> mistakes;

  /// Events that are not wrong but need a redo (e.g. declining a call we
  /// asked them to answer when that is also a safe choice). No penalty.
  final Map<String, Tr> retries;

  /// Runs when the step begins (e.g. makes the phone ring).
  final void Function(PhoneSim sim)? onStart;

  /// Run [onStart] again after a mistake or retry (e.g. ring again).
  final bool restartAfterMiss;

  const PracticeStep({
    required this.text,
    required this.done,
    this.hint,
    this.mistakes = const {},
    this.retries = const {},
    this.onStart,
    this.restartAfterMiss = false,
  });
}

/// A full practice for one lesson.
class PracticeScenario {
  final void Function(PhoneSim sim)? setup;
  final List<PracticeStep> steps;

  /// Mistakes that count in every step (e.g. tapping a scam link).
  final Map<String, Tr> mistakes;

  /// Shown when the practice is finished.
  final Tr finish;

  const PracticeScenario({
    this.setup,
    required this.steps,
    this.mistakes = const {},
    required this.finish,
  });
}

enum FeedbackKind { none, mistake, retry }

/// Runs a [PracticeScenario] on a fresh [PhoneSim].
class PracticeSession extends ChangeNotifier {
  final PracticeScenario scenario;
  final PhoneSim sim = PhoneSim();

  int index = 0;
  bool finished = false;
  int mistakes = 0;

  /// Steps where the learner used a hint or made a mistake.
  final Set<int> helped = {};

  FeedbackKind feedback = FeedbackKind.none;
  Tr? feedbackText;

  /// Briefly true after a step is done (for a "Correct!" flash).
  bool justCompleted = false;

  bool _disposed = false;

  PracticeSession(this.scenario) {
    sim.onEvent = _onEvent;
    scenario.setup?.call(sim);
    _startStep();
  }

  PracticeStep get step => scenario.steps[index];
  int get total => scenario.steps.length;

  /// Steps done on their own, without a hint or a mistake.
  int get score => total - helped.length;

  bool get hintShown => sim.highlight != null;

  void showHint() {
    if (finished) return;
    helped.add(index);
    sim.setHighlight(step.hint?.call(sim));
    _notify();
  }

  void dismissFeedback() {
    feedback = FeedbackKind.none;
    feedbackText = null;
    _notify();
  }

  void _onEvent(String event) {
    if (finished || _disposed) return;
    final s = step;
    if (s.done.contains(event)) {
      _complete();
      return;
    }
    final mistake = s.mistakes[event] ?? scenario.mistakes[event];
    final retry = s.retries[event];
    if (mistake != null || retry != null) {
      if (mistake != null) {
        mistakes++;
        helped.add(index);
      }
      feedback = mistake != null ? FeedbackKind.mistake : FeedbackKind.retry;
      feedbackText = mistake ?? retry;
      if (mistake != null) sim.setHighlight(s.hint?.call(sim));
      if (s.restartAfterMiss) {
        sim.later(const Duration(milliseconds: 1500), () {
          if (!finished && identical(step, s)) s.onStart?.call(sim);
        });
      }
      _notify();
      return;
    }
    // The learner moved somewhere else: point the hint at the new target.
    if (sim.highlight != null) sim.setHighlight(s.hint?.call(sim));
  }

  void _complete() {
    sim.setHighlight(null);
    feedback = FeedbackKind.none;
    feedbackText = null;
    justCompleted = true;
    index++;
    if (index >= total) {
      index = total - 1;
      finished = true;
    } else {
      _startStep();
    }
    sim.later(const Duration(milliseconds: 1100), () {
      justCompleted = false;
      _notify();
    });
    _notify();
  }

  void _startStep() => step.onStart?.call(sim);

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    sim.dispose();
    super.dispose();
  }
}
