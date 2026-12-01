import 'package:flutter/material.dart';

import 'i18n.dart';
import 'models.dart';
import 'theme.dart';
import 'ui_scale.dart';

const Map<String, IconData> _icons = {
  'phone_android': Icons.phone_android,
  'shield': Icons.shield,
  'call': Icons.call,
  'touch_app': Icons.touch_app,
  'dialpad': Icons.dialpad,
  'phone_in_talk': Icons.phone_in_talk,
  'call_end': Icons.call_end,
  'sms': Icons.sms,
  'message': Icons.message,
  'add_circle': Icons.add_circle,
  'edit': Icons.edit,
  'send': Icons.send,
  'camera_alt': Icons.camera_alt,
  'photo_library': Icons.photo_library,
  'wifi': Icons.wifi,
  'settings': Icons.settings,
  'lock': Icons.lock,
  'check_circle': Icons.check_circle,
  'warning': Icons.warning,
  'schedule': Icons.schedule,
  'card_giftcard': Icons.card_giftcard,
  'block': Icons.block,
  'people': Icons.people,
  'link': Icons.link,
  'search': Icons.search,
  'verified_user': Icons.verified_user,
  'help': Icons.help,
  'campaign': Icons.campaign,
  'credit_card': Icons.credit_card,
  'vpn_key': Icons.vpn_key,
  'report_problem': Icons.report_problem,
};

IconData iconFor(String key) => _icons[key] ?? Icons.info;

String statusText(L s, LessonProgress p, Lesson l) {
  if (p.completed) return s.t('Tapos na', 'Finished');
  if (p.lastStep > 0) {
    return s.t(
      'Nasa hakbang ${p.lastStep + 1} ng ${l.steps.length}',
      'On step ${p.lastStep + 1} of ${l.steps.length}',
    );
  }
  return s.t('Hindi pa nasisimulan', 'Not started yet');
}

/// Short status for lesson tiles.
String tileStatus(L s, LessonProgress p, Lesson l) {
  if (p.completed) return s.t('Tapos na', 'Done');
  if (p.lastStep > 0) {
    return s.t(
      'Hakbang ${p.lastStep + 1} ng ${l.steps.length}',
      'Step ${p.lastStep + 1} of ${l.steps.length}',
    );
  }
  return s.t('Bago', 'New');
}

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Animated progress bar.
class ProgressBar extends StatelessWidget {
  final double value;
  final Color? color;
  final Color? trackColor;
  const ProgressBar({super.key, required this.value, this.color, this.trackColor});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value),
      duration: const Duration(milliseconds: 500),
      builder: (context, v, _) => ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: LinearProgressIndicator(
          value: v,
          minHeight: 12,
          color: color,
          backgroundColor: trackColor,
        ),
      ),
    );
  }
}

/// Thin dashed line used to split a tile into sections.
class DashedDivider extends StatelessWidget {
  final Color color;
  const DashedDivider({super.key, this.color = AppColors.line});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 1.5,
      width: double.infinity,
      child: CustomPaint(painter: _DashPainter(color)),
    );
  }
}

class _DashPainter extends CustomPainter {
  final Color color;
  _DashPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.height;
    const dash = 5.0, gap = 4.0;
    for (var x = 0.0; x < size.width; x += dash + gap) {
      canvas.drawLine(
        Offset(x, size.height / 2),
        Offset((x + dash).clamp(0, size.width), size.height / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

/// Round icon holder, like the white circles on the tiles.
class IconBubble extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color background;
  final Color foreground;
  const IconBubble({
    super.key,
    required this.icon,
    this.size = 56,
    this.background = AppColors.bubble,
    this.foreground = AppColors.ink,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: Icon(icon, size: size * 0.5, color: foreground),
    );
  }
}

/// Circle with the user's first letter (or a person icon for guests).
class UserAvatar extends StatelessWidget {
  final AppUser user;
  final double size;
  const UserAvatar({super.key, required this.user, this.size = 60});

  @override
  Widget build(BuildContext context) {
    final letter = user.isGuest || user.name.isEmpty
        ? null
        : user.name.characters.first.toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.blue,
        shape: BoxShape.circle,
      ),
      child: letter == null
          ? Icon(Icons.person, color: Colors.white, size: size * 0.55)
          : Text(
              letter,
              style: TextStyle(
                color: Colors.white,
                fontSize: size * 0.45,
                fontWeight: FontWeight.w800,
              ),
            ),
    );
  }
}

/// Big bold page title with the language button on the right.
class PageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  const PageHeader({super.key, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: tt.headlineMedium),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: tt.bodyMedium?.copyWith(color: AppColors.muted),
                  ),
              ],
            ),
          ),
          const LanguageButton(),
        ],
      ),
    );
  }
}

/// Horizontal text tabs with a short orange dash under the selected one.
class TextTabs extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;
  const TextTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => onSelected(i),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                child: Column(
                  children: [
                    Text(
                      labels[i],
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight:
                            i == selected ? FontWeight.w800 : FontWeight.w500,
                        color: i == selected ? AppColors.ink : AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: i == selected ? 22 : 0,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.orange,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Pill button that switches between Filipino and English. It shows the
/// language you will switch *to*, so either reader can find it.
class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context) {
    final s = L.of(context);
    final other = s.isEnglish ? AppLang.fil : AppLang.en;
    return Tooltip(
      message: other.label,
      child: TextButton.icon(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          backgroundColor: AppColors.tile,
          foregroundColor: AppColors.ink,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          textStyle: const TextStyle(
            fontFamily: 'Roboto',
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        onPressed: () => s.set(other),
        icon: const Icon(Icons.translate, size: 20),
        label: Text(other == AppLang.en ? 'EN' : 'FIL'),
      ),
    );
  }
}

/// Two large buttons to choose Filipino or English.
class LanguagePicker extends StatelessWidget {
  /// Set when the picker sits on a [AppColors.tile] card, so the unselected
  /// side still stands out.
  final bool onTile;
  const LanguagePicker({super.key, this.onTile = false});

  @override
  Widget build(BuildContext context) {
    final s = L.of(context);
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<AppLang>(
        showSelectedIcon: false,
        style: onTile
            ? SegmentedButton.styleFrom(backgroundColor: AppColors.cream)
            : null,
        segments: [
          for (final l in AppLang.values)
            ButtonSegment(value: l, label: Text(l.label)),
        ],
        selected: {s.lang},
        onSelectionChanged: (v) => s.set(v.first),
      ),
    );
  }
}

/// Display size setting: − / + buttons with the current percentage, and a
/// switch for the automatic size picked from the screen.
class DisplaySizeControl extends StatelessWidget {
  const DisplaySizeControl({super.key});

  @override
  Widget build(BuildContext context) {
    final s = L.of(context);
    final ui = UiScale.of(context);
    final tt = Theme.of(context).textTheme;
    final pct = (ui.effective * 100).round();
    final canShrink = ui.effective > kMinScale + 0.001;
    final canGrow = ui.effective < ui.max - 0.001;

    Widget stepButton(IconData icon, String tip, VoidCallback? onPressed) =>
        IconButton(
          tooltip: tip,
          onPressed: onPressed,
          iconSize: 30,
          style: IconButton.styleFrom(
            fixedSize: const Size(60, 60),
            backgroundColor: AppColors.cream,
            foregroundColor: AppColors.ink,
            disabledBackgroundColor: AppColors.cream.withValues(alpha: 0.5),
            disabledForegroundColor: AppColors.line,
          ),
          icon: Icon(icon),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            stepButton(
              Icons.remove_rounded,
              s.t('Mas maliit', 'Smaller'),
              canShrink ? () => ui.set(ui.effective - kScaleStep) : null,
            ),
            Expanded(
              child: Column(
                children: [
                  Text(
                    '$pct%',
                    style: tt.headlineMedium,
                    semanticsLabel: s.t('Laki: $pct porsiyento',
                        'Size: $pct percent'),
                  ),
                  Text(
                    ui.isAuto
                        ? s.t('Awtomatiko', 'Automatic')
                        : s.t('Pinili mo', 'Your choice'),
                    style: tt.bodySmall?.copyWith(color: AppColors.muted),
                  ),
                ],
              ),
            ),
            stepButton(
              Icons.add_rounded,
              s.t('Mas malaki', 'Larger'),
              canGrow ? () => ui.set(ui.effective + kScaleStep) : null,
            ),
          ],
        ),
        const SizedBox(height: 12),
        const DashedDivider(),
        const SizedBox(height: 4),
        MergeSemantics(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.t('Awtomatiko', 'Automatic'),
                      style: tt.titleMedium?.copyWith(fontSize: 18),
                    ),
                    Text(
                      s.t(
                        'Batay sa laki ng screen: ${(ui.auto * 100).round()}%',
                        'Based on screen size: ${(ui.auto * 100).round()}%',
                      ),
                      style: tt.bodySmall?.copyWith(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              Switch(
                value: ui.isAuto,
                onChanged: (on) =>
                    on ? ui.useAuto() : ui.set(ui.effective),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
