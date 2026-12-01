import 'package:flutter/material.dart';

import '../db.dart';
import '../i18n.dart';
import '../models.dart';
import '../theme.dart';
import '../ui.dart';

/// Per-lesson status and best practice score for the signed-in user (a tab).
class ProgressScreen extends StatefulWidget {
  final AppUser user;
  const ProgressScreen({super.key, required this.user});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  Catalog? _catalog;

  @override
  void initState() {
    super.initState();
    AppDb.instance.loadCatalog(widget.user.id).then((c) {
      if (mounted) setState(() => _catalog = c);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = L.of(context);
    final c = _catalog;
    return Column(
      children: [
        PageHeader(title: s.t('Aking Progreso', 'My Progress')),
        Expanded(
          child: c == null
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    _summary(s, c),
                    const SizedBox(height: 16),
                    for (final l in c.allLessons) ...[
                      _row(context, s, c, l),
                      const SizedBox(height: 10),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _summary(L s, Catalog c) {
    final total = c.allLessons.length;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.blue,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${c.completedCount}',
                style: const TextStyle(
                  fontSize: 52,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 6, bottom: 4),
                child: Text(
                  s.t('/ $total aralin', '/ $total lessons'),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.cream,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            s.t('ang tapos na', 'finished'),
            style: const TextStyle(fontSize: 17, color: AppColors.cream),
          ),
          const SizedBox(height: 16),
          ProgressBar(
            value: total == 0 ? 0 : c.completedCount / total,
            trackColor: const Color(0x33FFFFFF),
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, L s, Catalog c, Lesson l) {
    final tt = Theme.of(context).textTheme;
    final p = c.progressOf(l.id);
    final done = p.practiceScore != null;
    final practice = !done
        ? s.t('Wala pang pagsasanay', 'No practice yet')
        : s.t(
            'Pagsasanay: ${p.practiceScore}/${p.practiceTotal}',
            'Practice: ${p.practiceScore}/${p.practiceTotal}',
          );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.tile,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          IconBubble(icon: iconFor(l.icon), size: 52),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.pick(l.title), style: tt.titleMedium?.copyWith(fontSize: 19)),
                const SizedBox(height: 4),
                Text(
                  statusText(s, p, l),
                  style: tt.bodySmall?.copyWith(color: AppColors.muted),
                ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: done ? AppColors.blue : AppColors.cream,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    practice,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: done ? Colors.white : AppColors.muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          p.completed
              ? const IconBubble(
                  icon: Icons.check_rounded,
                  size: 36,
                  background: AppColors.orange,
                )
              : Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.line, width: 3),
                  ),
                ),
        ],
      ),
    );
  }
}
