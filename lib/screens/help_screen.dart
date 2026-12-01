import 'package:flutter/material.dart';

import '../content.dart';
import '../i18n.dart';
import '../theme.dart';
import '../ui.dart';

/// Frequently asked questions (a tab).
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final s = L.of(context);
    return Column(
      children: [
        PageHeader(
          title: s.t('Tulong', 'Help'),
          subtitle: s.t('Mga madalas itanong', 'Frequently asked questions'),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              for (final f in faqs)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Material(
                    color: AppColors.tile,
                    borderRadius: BorderRadius.circular(24),
                    clipBehavior: Clip.antiAlias,
                    child: ExpansionTile(
                      leading: const IconBubble(
                        icon: Icons.help_outline,
                        size: 44,
                        background: AppColors.cream,
                      ),
                      title: Text(
                        s.t(f['q']!, f['q_en'] ?? f['q']!),
                        style: tt.titleMedium?.copyWith(fontSize: 19),
                      ),
                      childrenPadding:
                          const EdgeInsets.fromLTRB(20, 0, 20, 20),
                      expandedCrossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const DashedDivider(),
                        const SizedBox(height: 14),
                        Text(
                          s.t(f['a']!, f['a_en'] ?? f['a']!),
                          style: tt.bodyLarge?.copyWith(fontSize: 19),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
