import 'package:flutter/material.dart';

import '../db.dart';
import '../i18n.dart';
import '../models.dart';
import '../theme.dart';
import '../tts_service.dart';
import '../ui.dart';
import 'practice_screen.dart';

/// Opens a lesson, resuming where the user left off (finished lessons restart).
Future<void> openLesson(
  BuildContext context,
  AppUser user,
  Lesson lesson,
  LessonProgress progress,
) {
  final start = progress.completed ? 0 : progress.lastStep;
  return Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => LessonScreen(user: user, lesson: lesson, startStep: start),
    ),
  );
}

/// Step-by-step walkthrough with audio narration, pause and replay.
class LessonScreen extends StatefulWidget {
  final AppUser user;
  final Lesson lesson;
  final int startStep;
  const LessonScreen({
    super.key,
    required this.user,
    required this.lesson,
    this.startStep = 0,
  });

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  late int _step;
  bool _playing = false;

  /// Language of the last build, so narration follows the language toggle.
  AppLang _lang = AppLang.fil;

  /// Incremented whenever playback is stopped or restarted, so an older
  /// playback loop that is still waiting on speech knows to quit.
  int _generation = 0;

  int get _lastIndex => widget.lesson.steps.length - 1;

  @override
  void initState() {
    super.initState();
    _step = widget.startStep.clamp(0, _lastIndex).toInt();
    _save();
  }

  @override
  void dispose() {
    _generation++;
    Narrator.instance.stop();
    super.dispose();
  }

  Future<void> _save() => AppDb.instance.saveStep(
        widget.user.id,
        widget.lesson.id,
        _step,
        widget.lesson.steps.length,
      );

  void _goTo(int index) {
    setState(() => _step = index);
    _save();
  }

  Future<void> _stopPlayback() async {
    _generation++;
    await Narrator.instance.stop();
    if (mounted) setState(() => _playing = false);
  }

  /// Reads the current step aloud, then continues to the next steps.
  Future<void> _play() async {
    final gen = ++_generation;
    setState(() => _playing = true);
    while (mounted && gen == _generation) {
      final s = widget.lesson.steps[_step];
      final started = await Narrator.instance.speak(
        '${s.title.of(_lang)}. ${s.text.of(_lang)}',
        _lang,
      );
      if (!mounted || gen != _generation) return;
      // No voice available: wait a few seconds so the walkthrough still moves.
      if (!started) await Future<void>.delayed(const Duration(seconds: 6));
      if (!mounted || gen != _generation) return;
      if (_step >= _lastIndex) break;
      _goTo(_step + 1);
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    if (mounted && gen == _generation) setState(() => _playing = false);
  }

  Future<void> _manualMove(int index) async {
    await _stopPlayback();
    if (mounted) _goTo(index);
  }

  Future<void> _replay() async {
    await _stopPlayback();
    if (!mounted) return;
    _goTo(0);
    _play();
  }

  Future<void> _openPractice() async {
    await _stopPlayback();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PracticeScreen(user: widget.user, lesson: widget.lesson),
      ),
    );
  }

  Widget _roundButton(IconData icon, String tooltip, VoidCallback? onPressed) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      iconSize: 30,
      style: IconButton.styleFrom(
        fixedSize: const Size(64, 64),
        backgroundColor: AppColors.tile,
        foregroundColor: AppColors.ink,
        disabledBackgroundColor: AppColors.tile.withValues(alpha: 0.5),
        disabledForegroundColor: AppColors.line,
      ),
      icon: Icon(icon),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lesson = widget.lesson;
    final s = lesson.steps[_step];
    final isLast = _step == _lastIndex;
    final tt = Theme.of(context).textTheme;
    final t = L.of(context);
    _lang = t.lang;
    final total = lesson.steps.length;

    return Scaffold(
      appBar: AppBar(title: Text(t.pick(lesson.title))),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Column(
            children: [
              Row(
                children: [
                  Text(
                    t.t('Hakbang ${_step + 1} ng $total',
                        'Step ${_step + 1} of $total'),
                    style: tt.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  for (var i = 0; i < total; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.only(left: 6),
                      width: i == _step ? 22 : 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: i <= _step ? AppColors.orange : AppColors.line,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              ProgressBar(value: (_step + 1) / total),
              const SizedBox(height: 16),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Container(
                    key: ValueKey<int>(_step),
                    width: double.infinity,
                    height: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.tile,
                      borderRadius: BorderRadius.circular(32),
                    ),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              IconBubble(
                                icon: iconFor(s.icon),
                                size: 96,
                                background: AppColors.blue,
                                foreground: Colors.white,
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.orange,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  '${_step + 1}/$total',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 22),
                          Text(t.pick(s.title), style: tt.titleLarge),
                          const SizedBox(height: 14),
                          const DashedDivider(),
                          const SizedBox(height: 14),
                          Text(t.pick(s.text), style: tt.bodyLarge),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _roundButton(
                    Icons.arrow_back_rounded,
                    t.t('Nakaraang hakbang', 'Previous step'),
                    _step > 0 ? () => _manualMove(_step - 1) : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(64),
                      ),
                      onPressed: _playing ? _stopPlayback : _play,
                      icon: Icon(
                        _playing ? Icons.pause_rounded : Icons.volume_up_rounded,
                        size: 28,
                      ),
                      label: Text(
                        _playing
                            ? t.t('I-pause', 'Pause')
                            : t.t('Pakinggan', 'Listen'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  _roundButton(
                    Icons.arrow_forward_rounded,
                    t.t('Susunod na hakbang', 'Next step'),
                    isLast ? null : () => _manualMove(_step + 1),
                  ),
                ],
              ),
              if (isLast) ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.orange,
                    foregroundColor: AppColors.ink,
                  ),
                  onPressed: _openPractice,
                  icon: const Icon(Icons.smartphone),
                  label: Text(t.t('Magsanay sa Cellphone', 'Practice on the Phone')),
                ),
              ],
              TextButton.icon(
                onPressed: _replay,
                icon: const Icon(Icons.replay),
                label: Text(t.t('Ulitin mula sa simula', 'Start over')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
