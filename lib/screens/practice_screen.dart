import 'package:flutter/material.dart';

import '../db.dart';
import '../i18n.dart';
import '../models.dart';
import '../practice/scenarios.dart';
import '../practice/session.dart';
import '../practice/sim_view.dart';
import '../theme.dart';
import '../tts_service.dart';
import '../ui.dart';

/// Hands-on practice on a pretend phone (replaces the old text quiz).
/// The score is the number of steps done without a hint or a mistake.
class PracticeScreen extends StatefulWidget {
  final AppUser user;
  final Lesson lesson;
  const PracticeScreen({super.key, required this.user, required this.lesson});

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  late PracticeSession _session;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _session = PracticeSession(practiceScenarios[widget.lesson.id]!);
    _session.addListener(_onChange);
    _saved = false;
  }

  void _restart() {
    Narrator.instance.stop();
    _session.removeListener(_onChange);
    _session.dispose();
    setState(_start);
  }

  void _onChange() {
    if (_session.finished && !_saved) {
      _saved = true;
      AppDb.instance.savePractice(
        widget.user.id,
        widget.lesson.id,
        _session.score,
        _session.total,
      );
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    Narrator.instance.stop();
    _session.removeListener(_onChange);
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = L.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('Pagsasanay', 'Practice')),
        actions: const [LanguageButton(), SizedBox(width: 8)],
      ),
      body: SafeArea(
        child: _session.finished ? _result(s) : _practice(s),
      ),
    );
  }

  Widget _practice(L s) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: _instruction(s),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: FittedBox(
              child: PhoneSimView(sim: _session.sim),
            ),
          ),
        ),
      ],
    );
  }

  Widget _instruction(L s) {
    final tt = Theme.of(context).textTheme;
    final ses = _session;
    final miss = ses.feedback != FeedbackKind.none;
    final isMistake = ses.feedback == FeedbackKind.mistake;
    final bg = miss ? AppColors.orange : AppColors.blue;
    final fg = miss ? AppColors.ink : Colors.white;

    final Widget body;
    if (miss) {
      body = Column(
        key: const ValueKey('feedback'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBubble(
                icon: isMistake ? Icons.close_rounded : Icons.info_outline,
                size: 36,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isMistake
                      ? s.t('Hindi pa tama', 'Not quite')
                      : s.t('Halos tama!', 'Almost!'),
                  style: tt.titleMedium?.copyWith(color: fg),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(s.pick(ses.feedbackText!),
              style: tt.bodyMedium?.copyWith(color: fg, height: 1.3)),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: ses.dismissFeedback,
              child: Text(s.t('Sige, subukan muli', 'OK, try again')),
            ),
          ),
        ],
      );
    } else {
      body = Column(
        key: ValueKey('step-${ses.index}'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.orange,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  s.t('Hakbang ${ses.index + 1} ng ${ses.total}',
                      'Step ${ses.index + 1} of ${ses.total}'),
                  style: const TextStyle(
                    fontFamily: 'Roboto',
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
              if (ses.justCompleted) ...[
                const SizedBox(width: 8),
                const Icon(Icons.check_circle, color: Colors.white, size: 22),
                const SizedBox(width: 4),
                Text(s.t('Tama!', 'Correct!'),
                    style: tt.bodyMedium?.copyWith(
                        color: Colors.white, fontWeight: FontWeight.w800)),
              ],
              const Spacer(),
              IconButton(
                tooltip: s.t('Pakinggan', 'Listen'),
                onPressed: () =>
                    Narrator.instance.speak(s.pick(ses.step.text), s.lang),
                icon: const Icon(Icons.volume_up_rounded, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            s.pick(ses.step.text),
            style: tt.titleMedium?.copyWith(color: Colors.white, fontSize: 19),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  s.t('Pagsasanay lang: walang totoong tawag o text.',
                      'Practice only: no real calls or texts.'),
                  style: const TextStyle(
                    fontFamily: 'Roboto',
                    fontSize: 13.5,
                    color: AppColors.cream,
                  ),
                ),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 44),
                  backgroundColor: ses.hintShown
                      ? AppColors.orange
                      : const Color(0x26FFFFFF),
                  foregroundColor: ses.hintShown ? AppColors.ink : Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  textStyle: const TextStyle(
                    fontFamily: 'Roboto',
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                onPressed: ses.showHint,
                icon: const Icon(Icons.lightbulb_outline, size: 20),
                label: Text(s.t('Tulong', 'Hint')),
              ),
            ],
          ),
        ],
      );
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 12, 12, 14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(28),
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: body,
      ),
    );
  }

  Widget _result(L s) {
    final tt = Theme.of(context).textTheme;
    final ses = _session;
    final perfect = ses.score == ses.total;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.orange,
            borderRadius: BorderRadius.circular(32),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text('${ses.score}/${ses.total}',
                        style: tt.displaySmall?.copyWith(fontSize: 64)),
                  ),
                  IconBubble(
                    icon: perfect ? Icons.emoji_events : Icons.smartphone,
                    size: 64,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                s.t('hakbang na nagawa mo nang mag-isa',
                    'steps done on your own'),
                style: const TextStyle(
                  fontFamily: 'Roboto',
                  fontSize: 17,
                  color: AppColors.onOrangeMuted,
                ),
              ),
              const SizedBox(height: 16),
              const DashedDivider(color: Color(0x591F1D1B)),
              const SizedBox(height: 16),
              Text(s.pick(ses.scenario.finish), style: tt.titleMedium),
              if (ses.mistakes > 0) ...[
                const SizedBox(height: 10),
                Text(
                  s.t(
                    'Nagkamali ka ng ${ses.mistakes} beses. Okay lang: dito ka natututo, at walang totoong nangyari.',
                    'You made ${ses.mistakes} mistake${ses.mistakes == 1 ? '' : 's'}. That’s okay: this is where you learn, and nothing real happened.',
                  ),
                  style: tt.bodyMedium,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: _restart,
          icon: const Icon(Icons.replay),
          label: Text(s.t('Magsanay Muli', 'Practice Again')),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => Navigator.of(context)
            ..pop()
            ..pop(),
          child: Text(s.t('Tapos Na', 'Done')),
        ),
      ],
    );
  }
}
