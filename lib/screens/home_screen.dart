import 'package:flutter/material.dart';

import '../db.dart';
import '../i18n.dart';
import '../models.dart';
import '../theme.dart';
import '../ui.dart';
import 'help_screen.dart';
import 'lesson_screen.dart';
import 'profile_screen.dart';
import 'progress_screen.dart';

/// Main screen after login: four tabs with a bottom navigation bar.
class HomeScreen extends StatefulWidget {
  final AppUser user;
  const HomeScreen({super.key, required this.user});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late AppUser _user = widget.user;
  int _tab = 0;

  /// Bumped on every tab tap so the opened tab reloads fresh data.
  int _visit = 0;

  void _select(int i) => setState(() {
        _tab = i;
        _visit++;
      });

  @override
  Widget build(BuildContext context) {
    final key = ValueKey('$_tab-$_visit');
    final Widget page = switch (_tab) {
      0 => _HomeTab(key: key, user: _user),
      1 => ProgressScreen(key: key, user: _user),
      2 => HelpScreen(key: key),
      _ => ProfileScreen(
          key: key,
          user: _user,
          onChanged: (u) => setState(() => _user = u),
        ),
    };
    return Scaffold(
      body: SafeArea(bottom: false, child: page),
      bottomNavigationBar: _BottomBar(selected: _tab, onSelected: _select),
    );
  }
}

class _BottomBar extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelected;
  const _BottomBar({required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final s = L.of(context);
    final items = [
      (Icons.home_outlined, Icons.home_rounded, s.t('Simula', 'Home')),
      (Icons.bar_chart_outlined, Icons.bar_chart_rounded, s.t('Progreso', 'Progress')),
      (Icons.help_outline, Icons.help_rounded, s.t('Tulong', 'Help')),
      (Icons.person_outline, Icons.person_rounded, 'Profile'),
    ];
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.tile,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: Semantics(
                    selected: i == selected,
                    button: true,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => onSelected(i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: 60,
                              height: 36,
                              decoration: BoxDecoration(
                                color: i == selected
                                    ? AppColors.blue
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Icon(
                                i == selected ? items[i].$2 : items[i].$1,
                                size: 28,
                                color: i == selected
                                    ? Colors.white
                                    : AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              items[i].$3,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                color: AppColors.ink,
                                fontWeight: i == selected
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Greeting, summary card, module tabs and the grid of lesson tiles.
class _HomeTab extends StatefulWidget {
  final AppUser user;
  const _HomeTab({super.key, required this.user});

  @override
  State<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<_HomeTab> {
  Catalog? _catalog;
  int _module = 0; // 0 = all lessons, otherwise index into modules + 1

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final c = await AppDb.instance.loadCatalog(widget.user.id);
    if (mounted) setState(() => _catalog = c);
  }

  Future<void> _open(Lesson l, LessonProgress p) async {
    await openLesson(context, widget.user, l, p);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final c = _catalog;
    if (c == null) return const Center(child: CircularProgressIndicator());
    final s = L.of(context);
    final tt = Theme.of(context).textTheme;
    final lessons = _module == 0
        ? c.allLessons
        : c.lessons[c.modules[_module - 1].id] ?? <Lesson>[];
    final next = c.continueLesson;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          _header(s, tt),
          const SizedBox(height: 20),
          _SummaryCard(catalog: c),
          const SizedBox(height: 20),
          TextTabs(
            labels: [
              s.t('Lahat ng Aralin', 'All Lessons'),
              for (final m in c.modules) s.pick(m.title),
            ],
            selected: _module,
            onSelected: (i) => setState(() => _module = i),
          ),
          if (_module > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              child: Text(
                s.pick(c.modules[_module - 1].subtitle),
                style: tt.bodyMedium?.copyWith(color: AppColors.muted),
              ),
            ),
          const SizedBox(height: 12),
          if (next == null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _AllDoneBanner(),
            ),
          for (var i = 0; i < lessons.length; i += 2)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _tile(c, lessons[i], next)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: i + 1 < lessons.length
                          ? _tile(c, lessons[i + 1], next)
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _header(L s, TextTheme tt) {
    final u = widget.user;
    return Row(
      children: [
        UserAvatar(user: u),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.t(
                  'Kumusta, ${u.displayName(s.lang)}!',
                  'Hi, ${u.displayName(s.lang)}!',
                ),
                style: tt.titleLarge,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                longDate(DateTime.now(), s.lang),
                style: tt.bodyMedium?.copyWith(color: AppColors.muted),
              ),
            ],
          ),
        ),
        const LanguageButton(),
      ],
    );
  }

  Widget _tile(Catalog c, Lesson l, Lesson? next) {
    final p = c.progressOf(l.id);
    return LessonTile(
      lesson: l,
      progress: p,
      highlighted: next?.id == l.id,
      onTap: () => _open(l, p),
    );
  }
}

/// The orange card at the top: overall progress at a glance.
class _SummaryCard extends StatelessWidget {
  final Catalog catalog;
  const _SummaryCard({required this.catalog});

  @override
  Widget build(BuildContext context) {
    final s = L.of(context);
    final tt = Theme.of(context).textTheme;
    final c = catalog;
    final total = c.allLessons.length;
    final pct = total == 0 ? 0 : (c.completedCount * 100 / total).round();
    final avg = c.averagePracticePercent;
    const labelStyle = TextStyle(
      fontSize: 15,
      height: 1.2,
      color: AppColors.onOrangeMuted,
      fontWeight: FontWeight.w500,
    );
    const valueStyle = TextStyle(
      fontSize: 24,
      fontWeight: FontWeight.w900,
      color: AppColors.ink,
      letterSpacing: -0.5,
    );

    Widget stat(String value, String label) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: valueStyle),
              const SizedBox(height: 2),
              Text(label, style: labelStyle),
            ],
          ),
        );

    return Container(
      padding: const EdgeInsets.fromLTRB(22, 20, 18, 20),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('$pct%', style: tt.displaySmall),
                        const Padding(
                          padding: EdgeInsets.only(left: 6, bottom: 6),
                          child: Icon(
                            Icons.north_east,
                            size: 22,
                            color: AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.t('ng mga aralin ang tapos na', 'of lessons finished'),
                      style: labelStyle.copyWith(fontSize: 17),
                    ),
                  ],
                ),
              ),
              const IconBubble(icon: Icons.school_outlined, size: 56),
            ],
          ),
          const SizedBox(height: 16),
          const DashedDivider(color: Color(0x591F1D1B)),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              stat('${c.completedCount}/$total', s.t('Aralin', 'Lessons')),
              stat('${c.practicesDone}', s.t('Pagsasanay', 'Practices')),
              stat(
                avg == null ? '–' : '$avg%',
                s.t('Karaniwang iskor', 'Average score'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AllDoneBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = L.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.blue,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          const IconBubble(
            icon: Icons.emoji_events,
            background: AppColors.orange,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              s.t(
                'Magaling! Natapos mo na ang lahat ng aralin.',
                'Well done! You have finished all the lessons.',
              ),
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A lesson in the grid. The lesson to continue is shown in dark blue.
class LessonTile extends StatelessWidget {
  final Lesson lesson;
  final LessonProgress progress;
  final bool highlighted;
  final VoidCallback onTap;
  const LessonTile({
    super.key,
    required this.lesson,
    required this.progress,
    required this.highlighted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final s = L.of(context);
    final p = progress;
    final fg = highlighted ? Colors.white : AppColors.ink;
    final sub = highlighted ? const Color(0xFFE8D8C9) : AppColors.muted;
    final status = highlighted
        ? (p.started ? s.t('Ipagpatuloy', 'Continue') : s.t('Simulan', 'Start'))
        : tileStatus(s, p, lesson);

    return Material(
      color: highlighted ? AppColors.blue : AppColors.tile,
      borderRadius: BorderRadius.circular(28),
      elevation: highlighted ? 6 : 0,
      shadowColor: const Color(0x664B607F),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconBubble(icon: iconFor(lesson.icon), size: 52),
                  const Spacer(),
                  Icon(
                    Icons.volume_up_outlined,
                    size: 20,
                    color: highlighted ? sub : AppColors.muted,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                s.pick(lesson.title),
                style: TextStyle(
                  fontSize: 19,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                s.t(
                  '${lesson.steps.length} hakbang',
                  '${lesson.steps.length} steps',
                ),
                style: TextStyle(fontSize: 16, color: sub),
              ),
              const Spacer(),
              const SizedBox(height: 12),
              DashedDivider(
                color: highlighted ? const Color(0x59FFFFFF) : AppColors.line,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      status,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                  ),
                  _badge(),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Orange "play" pill for the highlighted tile, a check when finished,
  /// otherwise a small ring showing how far the lesson has gone.
  Widget _badge() {
    if (highlighted) {
      return Container(
        width: 44,
        height: 28,
        decoration: BoxDecoration(
          color: AppColors.orange,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.play_arrow_rounded, color: AppColors.ink),
      );
    }
    if (progress.completed) {
      return const IconBubble(
        icon: Icons.check_rounded,
        size: 28,
        background: AppColors.orange,
      );
    }
    final total = lesson.steps.length;
    return SizedBox(
      width: 24,
      height: 24,
      child: CircularProgressIndicator(
        value: total == 0 ? 0 : progress.lastStep / total,
        strokeWidth: 3.5,
      ),
    );
  }
}
