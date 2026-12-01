import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../i18n.dart';
import 'sim.dart';

// A generic, brand-free pretend Android phone. Colors here imitate a real
// phone (green to call, red to hang up) rather than the TeachMe palette, so
// what the learner practices looks like what they will see.

const _font = 'Roboto';
const _ink = Color(0xFF1C1B1F);
const _grey = Color(0xFF6B6F76);
const _callGreen = Color(0xFF1DB954);
const _callRed = Color(0xFFE53935);
const _blue = Color(0xFF3B6FD8);
const _hintColor = Color(0xFFF3701E);

TextStyle _ts(double size,
        {FontWeight w = FontWeight.w400, Color c = _ink, double? h}) =>
    TextStyle(
      fontFamily: _font,
      fontSize: size,
      fontWeight: w,
      color: c,
      height: h,
      decoration: TextDecoration.none,
    );

/// The pretend phone, drawn at a fixed size ([outer]); place it inside a
/// FittedBox so it scales to the space available.
class PhoneSimView extends StatelessWidget {
  final PhoneSim sim;
  const PhoneSimView({super.key, required this.sim});

  static const screen = Size(360, 760);
  static const bezel = 9.0;
  static const outer = Size(360 + bezel * 2, 760 + bezel * 2);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: sim,
      builder: (context, _) {
        final s = L.of(context);
        sim.lang = s.lang;
        return _SimScope(
          sim: sim,
          highlight: sim.highlight,
          child: SizedBox.fromSize(
            size: outer,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(46),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF3F4F86), Color(0xFF26345F)],
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 18,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(bezel),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(38),
                  child: DefaultTextStyle(
                    style: _ts(14),
                    child: _Screen(sim: sim),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SimScope extends InheritedWidget {
  final PhoneSim sim;
  final String? highlight;
  const _SimScope({
    required this.sim,
    required this.highlight,
    required super.child,
  });

  static _SimScope of(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<_SimScope>()!;

  @override
  bool updateShouldNotify(_SimScope old) => true;
}

/// Wraps a tappable part of the phone. When the practice asks for a hint,
/// the matching target gets a pulsing orange ring.
class SimTarget extends StatefulWidget {
  final String id;
  final Widget child;
  final double radius;
  final VoidCallback? onTap;
  const SimTarget({
    super.key,
    required this.id,
    required this.child,
    this.radius = 16,
    this.onTap,
  });

  @override
  State<SimTarget> createState() => _SimTargetState();
}

class _SimTargetState extends State<SimTarget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final on = _SimScope.of(context).highlight == widget.id;
    if (on && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!on && _pulse.isAnimating) {
      _pulse.stop();
    }
    Widget child = widget.child;
    if (widget.onTap != null) {
      child = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: child,
      );
    }
    child = Semantics(button: widget.onTap != null, child: child);
    if (!on) return child;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          left: -5,
          top: -5,
          right: -5,
          bottom: -5,
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (context, _) => DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(widget.radius + 5),
                  border: Border.all(color: _hintColor, width: 3.5),
                  boxShadow: [
                    BoxShadow(
                      color: _hintColor.withValues(alpha: 0.25 + 0.35 * _pulse.value),
                      blurRadius: 6 + 10 * _pulse.value,
                      spreadRadius: 1 + 3 * _pulse.value,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ───────────────────────── screen frame

class _Screen extends StatelessWidget {
  final PhoneSim sim;
  const _Screen({required this.sim});

  @override
  Widget build(BuildContext context) {
    final inCall = sim.call != null;
    final dark = inCall || sim.app == 'home' || sim.app == 'camera';
    final Widget background;
    if (inCall) {
      background = const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1F2B45), Color(0xFF3B4C70)],
          ),
        ),
      );
    } else if (sim.app == 'home') {
      background = const _Wallpaper();
    } else if (sim.app == 'camera') {
      background = const ColoredBox(color: Colors.black);
    } else if (sim.app == 'settings') {
      background = const ColoredBox(color: Color(0xFFF3F4F8));
    } else {
      background = const ColoredBox(color: Colors.white);
    }

    return Stack(
      children: [
        Positioned.fill(child: background),
        Column(
          children: [
            _StatusBar(sim: sim, light: dark),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Column(
                      children: [
                        Expanded(child: _content()),
                        if (sim.focus != null && !inCall) _Keyboard(sim: sim),
                      ],
                    ),
                  ),
                  if (inCall) Positioned.fill(child: _CallScreen(sim: sim)),
                ],
              ),
            ),
            _NavBar(sim: sim, light: dark),
          ],
        ),
        // camera punch hole
        Positioned(
          top: 8,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              width: 13,
              height: 13,
              decoration: const BoxDecoration(
                color: Color(0xFF0B0B0F),
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
        if (sim.notice != null)
          Positioned(
            top: 34,
            left: 10,
            right: 10,
            child: _NoticeBanner(sim: sim, notice: sim.notice!),
          ),
        if (sim.toast != null)
          Positioned(
            left: 30,
            right: 30,
            bottom: 64,
            child: _Toast(text: sim.toast!),
          ),
      ],
    );
  }

  Widget _content() {
    switch (sim.app) {
      case 'phone':
        return _PhoneApp(sim: sim);
      case 'messages':
        return _MessagesApp(sim: sim);
      case 'camera':
        return _CameraApp(sim: sim);
      case 'gallery':
        return _GalleryApp(sim: sim);
      case 'settings':
        return _SettingsApp(sim: sim);
      case 'browser':
        return _BrowserApp(sim: sim);
      case 'bank':
        return const _BankApp();
      case 'clock':
        return const _ClockApp();
      default:
        return _HomeScreen(sim: sim);
    }
  }
}

class _StatusBar extends StatelessWidget {
  final PhoneSim sim;
  final bool light;
  const _StatusBar({required this.sim, required this.light});

  @override
  Widget build(BuildContext context) {
    final c = light ? Colors.white : _ink;
    final now = TimeOfDay.now();
    final time =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    return SizedBox(
      height: 30,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22),
        child: Row(
          children: [
            Text(time, style: _ts(13, w: FontWeight.w600, c: c)),
            const Spacer(),
            if (sim.wifiOn && sim.wifiConnected != null)
              Icon(Icons.wifi, size: 16, color: c),
            const SizedBox(width: 4),
            Icon(Icons.signal_cellular_alt, size: 15, color: c),
            const SizedBox(width: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: c,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '100',
                style: _ts(9,
                    w: FontWeight.w700, c: light ? const Color(0xFF3B4C70) : Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  final PhoneSim sim;
  final bool light;
  const _NavBar({required this.sim, required this.light});

  @override
  Widget build(BuildContext context) {
    final s = L.of(context);
    final c = light ? Colors.white : _ink;
    Widget btn(String id, Widget icon, String label, VoidCallback onTap) =>
        Expanded(
          child: Center(
            child: SimTarget(
              id: id,
              radius: 18,
              onTap: onTap,
              child: Tooltip(
                message: label,
                child: SizedBox(width: 64, height: 40, child: Center(child: icon)),
              ),
            ),
          ),
        );
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          btn(
            'nav:recents',
            RotatedBox(
              quarterTurns: 1,
              child: Icon(Icons.density_medium, size: 22, color: c),
            ),
            s.t('Mga bukas na app', 'Recent apps'),
            sim.recents,
          ),
          btn('nav:home', Icon(Icons.circle_outlined, size: 26, color: c),
              'Home', sim.goHome),
          btn('nav:back', Icon(Icons.arrow_back_ios_new, size: 20, color: c),
              s.t('Bumalik', 'Back'), sim.back),
        ],
      ),
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  final PhoneSim sim;
  final SimNotice notice;
  const _NoticeBanner({required this.sim, required this.notice});

  @override
  Widget build(BuildContext context) {
    final s = L.of(context);
    return SimTarget(
      id: 'notice',
      radius: 20,
      onTap: sim.tapNotification,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [
            BoxShadow(color: Color(0x33000000), blurRadius: 14, offset: Offset(0, 4)),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _AppGlyph(app: 'messages', size: 36),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(s.pick(notice.title),
                            style: _ts(14, w: FontWeight.w700),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ),
                      Text(s.t('Ngayon', 'Now'), style: _ts(11, c: _grey)),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(s.pick(notice.body),
                      style: _ts(13, c: const Color(0xFF3A3D42)),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Toast extends StatelessWidget {
  final Tr text;
  const _Toast({required this.text});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xE6303236),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(L.of(context).pick(text),
            textAlign: TextAlign.center,
            style: _ts(13, c: Colors.white)),
      ),
    );
  }
}

// ───────────────────────── home screen

class _Wallpaper extends StatelessWidget {
  const _Wallpaper();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFA9A2E3), Color(0xFF7D8DD9), Color(0xFFA49BE2)],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            left: -120,
            right: -120,
            top: 40,
            child: AspectRatio(
              aspectRatio: 1,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.07),
                ),
              ),
            ),
          ),
          Positioned(
            left: 75,
            right: 75,
            top: 150,
            child: AspectRatio(
              aspectRatio: 1,
              child: Container(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0x266E7FD0),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// App icon artwork (no brand logos).
class _AppGlyph extends StatelessWidget {
  final String app;
  final double size;
  const _AppGlyph({required this.app, this.size = 58});

  static const _style = <String, (List<Color>, IconData, Color)>{
    'phone': ([Color(0xFF34D27B), Color(0xFF14A85A)], Icons.call, Colors.white),
    'messages': ([Colors.white, Color(0xFFEAF1FF)], Icons.chat_bubble, _blue),
    'browser': ([Color(0xFF8B6CF0), Color(0xFF5B3FD0)], Icons.public, Colors.white),
    'camera': ([Color(0xFFF2F2F4), Color(0xFFD5D7DC)], Icons.camera_alt, _ink),
    'gallery': ([Color(0xFFFF5F8F), Color(0xFFE5308A)], Icons.local_florist, Colors.white),
    'settings': ([Color(0xFF8E9AAF), Color(0xFF5E6B82)], Icons.settings, Colors.white),
    'bank': ([Color(0xFF14A39A), Color(0xFF0E7C7B)], Icons.account_balance, Colors.white),
    'clock': ([Color(0xFF2F3D66), Color(0xFF1A2443)], Icons.access_time_filled, Colors.white),
  };

  @override
  Widget build(BuildContext context) {
    final st = _style[app]!;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.31),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: st.$1,
        ),
        boxShadow: const [
          BoxShadow(color: Color(0x26000000), blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: Icon(st.$2, size: size * 0.52, color: st.$3),
    );
  }
}

class _AppIcon extends StatelessWidget {
  final PhoneSim sim;
  final String app;
  final String label;
  const _AppIcon({required this.sim, required this.app, required this.label});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 78,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SimTarget(
            id: 'app:$app',
            radius: 18,
            onTap: () => sim.openApp(app),
            child: _AppGlyph(app: app),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: _ts(12.5, w: FontWeight.w600, c: Colors.white).copyWith(
              shadows: const [Shadow(color: Color(0x66000000), blurRadius: 4)],
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeScreen extends StatelessWidget {
  final PhoneSim sim;
  const _HomeScreen({required this.sim});

  @override
  Widget build(BuildContext context) {
    final s = L.of(context);
    final now = DateTime.now();
    final time =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final date = longDate(now, s.lang).split(', ');

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: Column(
        children: [
          const SizedBox(height: 120),
          SizedBox(
            height: 166,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // weather widget
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF3F84E5), Color(0xFF5DA8F2)],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Align(
                          alignment: Alignment.topRight,
                          child: SizedBox(
                            width: 56,
                            height: 46,
                            child: Stack(
                              children: [
                                Positioned(
                                  right: 2,
                                  top: 0,
                                  child: Icon(Icons.wb_sunny,
                                      size: 40, color: Color(0xFFFFC83D)),
                                ),
                                Positioned(
                                  left: 0,
                                  bottom: 0,
                                  child: Icon(Icons.cloud,
                                      size: 34, color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text('24°', style: _ts(26, w: FontWeight.w500, c: Colors.white)),
                        Text(s.t('Bahagyang maaraw', 'Partly sunny'),
                            style: _ts(12.5, c: Colors.white)),
                        Text(s.t('Maynila', 'Manila'),
                            style: _ts(11.5, c: Colors.white70)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    children: [
                      Expanded(
                        child: _Pill(
                          colors: const [
                            Color(0xFFFFF7D6),
                            Color(0xFFE4F6E9),
                            Color(0xFFFCEBD3),
                          ],
                          children: [
                            Text(time, style: _ts(12.5, w: FontWeight.w600)),
                            Text(s.t('Magandang araw', 'Good day'),
                                style: _ts(15.5, w: FontWeight.w600)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Expanded(
                        child: _Pill(
                          colors: const [Color(0xFF1DAFD8), Color(0xFF35C98A)],
                          children: [
                            Text(date.first,
                                style: _ts(12.5, w: FontWeight.w600, c: Colors.white)),
                            Text(date.length > 1 ? date[1] : '',
                                style: _ts(15.5, w: FontWeight.w700, c: Colors.white)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          GestureDetector(
            onTap: sim.notNeeded,
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  const Icon(Icons.search, color: _grey),
                  const SizedBox(width: 10),
                  Text(s.t('Maghanap', 'Search'), style: _ts(14, c: _grey)),
                  const Spacer(),
                  const Icon(Icons.mic, color: Color(0xFF4B7BE5)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 26),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _AppIcon(sim: sim, app: 'gallery', label: 'Gallery'),
              _AppIcon(sim: sim, app: 'settings', label: 'Settings'),
              _AppIcon(sim: sim, app: 'bank', label: 'Bangko Bayan'),
              _AppIcon(sim: sim, app: 'clock', label: s.t('Orasan', 'Clock')),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final w in [6.0, 8.0, 6.0])
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: w,
                  height: w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: w == 8 ? 0.95 : 0.55),
                  ),
                ),
            ],
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _AppIcon(sim: sim, app: 'phone', label: 'Phone'),
              _AppIcon(sim: sim, app: 'messages', label: 'Messages'),
              _AppIcon(sim: sim, app: 'browser', label: 'Internet'),
              _AppIcon(sim: sim, app: 'camera', label: 'Camera'),
            ],
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final List<Color> colors;
  final List<Widget> children;
  const _Pill({required this.colors, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(40),
        gradient: LinearGradient(colors: colors),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: children,
      ),
    );
  }
}

// ───────────────────────── shared app pieces

class _AppHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onBack;
  final List<Widget> actions;
  final double size;
  const _AppHeader({
    required this.title,
    this.onBack,
    this.actions = const [],
    this.size = 26,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(onBack == null ? 20 : 6, 8, 10, 8),
      child: Row(
        children: [
          if (onBack != null)
            IconButton(
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back, color: _ink),
            ),
          Expanded(
            child: Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _ts(size, w: FontWeight.w700)),
          ),
          ...actions,
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final String label;
  final int color;
  final double size;
  final bool unknown;
  const _Avatar({
    required this.label,
    required this.color,
    this.size = 44,
    this.unknown = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: unknown ? const Color(0xFF9AA0AA) : Color(color),
      ),
      child: unknown
          ? Icon(Icons.person, color: Colors.white, size: size * 0.6)
          : Text(label.characters.first,
              style: _ts(size * 0.42, w: FontWeight.w700, c: Colors.white)),
    );
  }
}

// ───────────────────────── phone app & calls

class _PhoneApp extends StatelessWidget {
  final PhoneSim sim;
  const _PhoneApp({required this.sim});

  @override
  Widget build(BuildContext context) {
    final s = L.of(context);
    final keypad = sim.phoneTab == 'keypad';
    return Column(
      children: [
        const _AppHeader(title: 'Phone'),
        Expanded(child: keypad ? _keypad(s) : _recents(s)),
        Container(
          height: 64,
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Color(0xFFE6E8EC))),
          ),
          child: Row(
            children: [
              _tab('phone:keypadTab', Icons.dialpad, 'Keypad', keypad,
                  sim.openKeypad),
              _tab('phone:recentsTab', Icons.access_time,
                  s.t('Kamakailan', 'Recents'), !keypad, sim.showRecents),
              _tab('phone:contactsTab', Icons.person_outline,
                  s.t('Mga Contact', 'Contacts'), false, sim.notNeeded),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tab(String id, IconData icon, String label, bool on, VoidCallback f) {
    final c = on ? _blue : _grey;
    return Expanded(
      child: Center(
        child: SimTarget(
          id: id,
          radius: 14,
          onTap: f,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: c, size: 26),
                Text(label,
                    style: _ts(12, w: on ? FontWeight.w700 : FontWeight.w500, c: c)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _recents(L s) {
    Widget row(String name, int color, String detail, IconData icon) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Row(
            children: [
              _Avatar(label: name, color: color),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: _ts(16, w: FontWeight.w600)),
                    Row(
                      children: [
                        Icon(icon, size: 14, color: _grey),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(detail,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _ts(13, c: _grey)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          child: Text(s.t('Kamakailang tawag', 'Recent calls'),
              style: _ts(13, w: FontWeight.w600, c: _grey)),
        ),
        row(s.pick(contacts['liza']!.name), contacts['liza']!.color,
            s.t('Tinawagan mo · Kahapon', 'Outgoing · Yesterday'), Icons.call_made),
        row(s.pick(contacts['mia']!.name), contacts['mia']!.color,
            s.t('Papasok · 2 araw', 'Incoming · 2 days ago'), Icons.call_received),
      ],
    );
  }

  Widget _keypad(L s) {
    const keys = [
      ('1', ''), ('2', 'ABC'), ('3', 'DEF'),
      ('4', 'GHI'), ('5', 'JKL'), ('6', 'MNO'),
      ('7', 'PQRS'), ('8', 'TUV'), ('9', 'WXYZ'),
      ('*', ''), ('0', '+'), ('#', ''),
    ];
    return Column(
      children: [
        const SizedBox(height: 10),
        SizedBox(
          height: 56,
          child: Row(
            children: [
              const SizedBox(width: 56),
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      sim.dialed.isEmpty ? ' ' : PhoneSim.formatNumber(sim.dialed),
                      style: _ts(32, w: FontWeight.w400),
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 56,
                child: sim.dialed.isEmpty
                    ? null
                    : IconButton(
                        tooltip: s.t('Burahin', 'Delete'),
                        onPressed: sim.deleteDigit,
                        icon: const Icon(Icons.backspace_outlined, color: _grey),
                      ),
              ),
            ],
          ),
        ),
        const Spacer(),
        SimTarget(
          id: 'phone:digits',
          radius: 18,
          child: SizedBox(
            width: 300,
            child: Wrap(
              alignment: WrapAlignment.center,
              runSpacing: 6,
              children: [
                for (final k in keys)
                  SizedBox(
                    width: 96,
                    height: 62,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(31),
                      onTap: () => sim.pressDigit(k.$1),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(k.$1, style: _ts(30, h: 1.0)),
                          if (k.$2.isNotEmpty)
                            Text(k.$2, style: _ts(10, c: _grey, w: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        SimTarget(
          id: 'phone:call',
          radius: 36,
          onTap: sim.startCall,
          child: Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: _callGreen,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.call, color: Colors.white, size: 34),
          ),
        ),
        const SizedBox(height: 14),
      ],
    );
  }
}

class _CallScreen extends StatelessWidget {
  final PhoneSim sim;
  const _CallScreen({required this.sim});

  @override
  Widget build(BuildContext context) {
    final s = L.of(context);
    final call = sim.call!;
    final contact = PhoneSim.contactByNumber(call.number);
    final String status;
    switch (call.status) {
      case CallStatus.incoming:
        status = s.t('Papasok na tawag', 'Incoming call');
      case CallStatus.dialing:
        status = s.t('Tumatawag…', 'Calling…');
      case CallStatus.connected:
        final m = (call.seconds ~/ 60).toString().padLeft(2, '0');
        final sec = (call.seconds % 60).toString().padLeft(2, '0');
        status = '$m:$sec';
    }

    Widget round(String id, Color color, IconData icon, String label,
            VoidCallback f, {double size = 72}) =>
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SimTarget(
              id: id,
              radius: size / 2,
              onTap: f,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: Icon(icon, color: Colors.white, size: size * 0.46),
              ),
            ),
            const SizedBox(height: 6),
            Text(label, style: _ts(13, c: Colors.white70)),
          ],
        );

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1F2B45), Color(0xFF3B4C70)],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22),
        child: Column(
          children: [
            const SizedBox(height: 46),
            _Avatar(
              label: s.pick(call.name),
              color: contact?.color ?? 0xFF9AA0AA,
              unknown: contact == null,
              size: 96,
            ),
            const SizedBox(height: 16),
            Text(s.pick(call.name),
                textAlign: TextAlign.center,
                style: _ts(25, w: FontWeight.w600, c: Colors.white)),
            const SizedBox(height: 4),
            Text(PhoneSim.formatNumber(call.number),
                style: _ts(15, c: Colors.white70)),
            const SizedBox(height: 6),
            Text(status, style: _ts(15, c: Colors.white70, w: FontWeight.w600)),
            const SizedBox(height: 18),
            if (call.status == CallStatus.connected && call.script != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.record_voice_over,
                        color: Colors.white70, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(s.pick(call.script!),
                          style: _ts(14.5, c: Colors.white, h: 1.35)
                              .copyWith(fontStyle: FontStyle.italic)),
                    ),
                  ],
                ),
              ),
            const Spacer(),
            if (call.status == CallStatus.incoming)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  round('call:decline', _callRed, Icons.call_end,
                      s.t('Tanggihan', 'Decline'), sim.declineCall),
                  round('call:answer', _callGreen, Icons.call,
                      s.t('Sagutin', 'Answer'), sim.answerCall),
                ],
              )
            else ...[
              if (call.otpOption && call.status == CallStatus.connected) ...[
                SimTarget(
                  id: 'call:otp',
                  radius: 24,
                  onTap: sim.sayOtp,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.white70, width: 1.5),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.pin, color: Colors.white, size: 20),
                        const SizedBox(width: 8),
                        Text(s.t('Sabihin ang OTP', 'Read out the OTP'),
                            style: _ts(15, w: FontWeight.w600, c: Colors.white)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  round('call:speaker', const Color(0x33FFFFFF), Icons.volume_up,
                      'Speaker', sim.callExtra, size: 54),
                  round('call:mute', const Color(0x33FFFFFF), Icons.mic_off,
                      'Mute', sim.callExtra, size: 54),
                  round('call:keys', const Color(0x33FFFFFF), Icons.dialpad,
                      'Keypad', sim.callExtra, size: 54),
                ],
              ),
              const SizedBox(height: 22),
              round('call:end', _callRed, Icons.call_end,
                  s.t('Tapusin', 'End'), sim.endCall),
            ],
            const SizedBox(height: 26),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── messages

class _MessagesApp extends StatelessWidget {
  final PhoneSim sim;
  const _MessagesApp({required this.sim});

  @override
  Widget build(BuildContext context) {
    final s = L.of(context);
    if (sim.pickingContact) return _pick(s);
    final open = sim.openConv == null ? null : sim.conv(sim.openConv!);
    if (open != null) return _Conversation(sim: sim, conv: open);
    return Stack(
      children: [
        Column(
          children: [
            const _AppHeader(
              title: 'Messages',
              actions: [Icon(Icons.search, color: _ink), SizedBox(width: 10)],
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 90),
                children: [
                  for (final c in sim.conversations) _row(s, c),
                ],
              ),
            ),
          ],
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: SimTarget(
            id: 'msg:new',
            radius: 18,
            onTap: sim.startChat,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFD3E3FD),
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [
                  BoxShadow(color: Color(0x22000000), blurRadius: 8, offset: Offset(0, 3)),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.chat_outlined, color: Color(0xFF0B3A82)),
                  const SizedBox(width: 8),
                  Text('Start chat',
                      style: _ts(15, w: FontWeight.w600, c: const Color(0xFF0B3A82))),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _row(L s, SimConversation c) {
    final last = c.messages.isEmpty ? null : c.messages.last;
    final snippet = last == null
        ? ''
        : '${last.fromMe ? s.t('Ikaw: ', 'You: ') : ''}${s.pick(last.text)}'
            '${last.link != null ? ' ${last.link}' : ''}';
    final name = s.pick(c.name);
    return SimTarget(
      id: 'msg:conv:${c.id}',
      radius: 14,
      onTap: () => sim.openConversation(c.id),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        child: Row(
          children: [
            _Avatar(
              label: name,
              color: contacts[c.id]?.color ?? 0xFF9AA0AA,
              unknown: c.unknownSender,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _ts(16, w: c.unread ? FontWeight.w800 : FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(snippet,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _ts(13.5,
                          c: c.unread ? _ink : _grey,
                          w: c.unread ? FontWeight.w600 : FontWeight.w400)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(c.unread ? s.t('Ngayon', 'Now') : s.t('Kahapon', 'Yesterday'),
                    style: _ts(11.5, c: _grey)),
                if (c.unread) ...[
                  const SizedBox(height: 6),
                  Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                        color: _blue, shape: BoxShape.circle),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _pick(L s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _AppHeader(
          title: s.t('Bagong usapan', 'New conversation'),
          onBack: sim.back,
          size: 20,
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 18),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFF0F2F5),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Text(s.t('Para kay: ', 'To: '), style: _ts(15, w: FontWeight.w600)),
              Flexible(
                child: Text(s.t('pangalan o numero', 'name or number'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _ts(15, c: _grey)),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
          child: Text(s.t('Mga contact', 'Contacts'),
              style: _ts(13, w: FontWeight.w600, c: _grey)),
        ),
        for (final id in ['liza', 'mia'])
          SimTarget(
            id: 'msg:contact:$id',
            radius: 14,
            onTap: () => sim.pickContact(id),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              child: Row(
                children: [
                  _Avatar(
                      label: s.pick(contacts[id]!.name),
                      color: contacts[id]!.color),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.pick(contacts[id]!.name),
                            style: _ts(16, w: FontWeight.w600)),
                        Text(PhoneSim.formatNumber(contacts[id]!.number),
                            style: _ts(13, c: _grey)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Conversation extends StatelessWidget {
  final PhoneSim sim;
  final SimConversation conv;
  const _Conversation({required this.sim, required this.conv});

  @override
  Widget build(BuildContext context) {
    final s = L.of(context);
    final name = s.pick(conv.name);
    final hasDraft = conv.draft.trim().isNotEmpty;
    final focused = sim.focus == 'compose';
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 6, 8, 6),
          child: Row(
            children: [
              IconButton(
                onPressed: sim.back,
                icon: const Icon(Icons.arrow_back, color: _ink),
              ),
              _Avatar(
                label: name,
                color: contacts[conv.id]?.color ?? 0xFF9AA0AA,
                unknown: conv.unknownSender,
                size: 36,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _ts(16, w: FontWeight.w700)),
                    Text(PhoneSim.formatNumber(conv.number),
                        style: _ts(12, c: _grey)),
                  ],
                ),
              ),
              SimTarget(
                id: 'msg:delete:${conv.id}',
                radius: 22,
                onTap: () => sim.deleteConversation(conv.id),
                child: Tooltip(
                  message: s.t('Burahin', 'Delete'),
                  child: const SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(Icons.delete_outline, color: _ink),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (conv.unknownSender)
          Container(
            margin: const EdgeInsets.fromLTRB(14, 0, 14, 6),
            padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF4D6),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded,
                    color: Color(0xFFB26A00), size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.t('Hindi naka-save ang numerong ito.',
                        'This number is not saved.'),
                    style: _ts(12.5, c: const Color(0xFF6B4A00)),
                  ),
                ),
                SimTarget(
                  id: 'msg:report:${conv.id}',
                  radius: 12,
                  onTap: () => sim.reportSpam(conv.id),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(s.t('Iulat bilang spam', 'Report spam'),
                        style: _ts(12.5, w: FontWeight.w700, c: const Color(0xFFB3261E))),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: ListView(
            reverse: true,
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
            children: [
              for (final m in conv.messages.reversed) _bubble(s, m),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
          child: Row(
            children: [
              Expanded(
                child: SimTarget(
                  id: 'msg:input',
                  radius: 24,
                  onTap: sim.focusCompose,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F2F5),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: focused ? _blue : Colors.transparent,
                        width: 1.5,
                      ),
                    ),
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(
                          text: conv.draft.isEmpty
                              ? (focused ? '' : 'Text message')
                              : conv.draft,
                          style: _ts(15, c: conv.draft.isEmpty ? _grey : _ink),
                        ),
                        if (focused)
                          TextSpan(text: '|', style: _ts(15, c: _blue, w: FontWeight.w300)),
                      ]),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SimTarget(
                id: 'msg:send',
                radius: 24,
                onTap: sim.sendMessage,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: hasDraft ? _blue : const Color(0xFFD5D9E0),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.send, color: Colors.white, size: 22),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _bubble(L s, SimMessage m) {
    final me = m.fromMe;
    return Align(
      alignment: me ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        constraints: const BoxConstraints(maxWidth: 250),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: me ? _blue : const Color(0xFFEEF0F4),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.pick(m.text),
                style: _ts(15, c: me ? Colors.white : _ink, h: 1.3)),
            if (m.link != null) ...[
              const SizedBox(height: 6),
              SimTarget(
                id: 'msg:link:${conv.id}',
                radius: 8,
                onTap: () => sim.tapLink(conv.id),
                child: Text(m.link!,
                    style: _ts(15, c: const Color(0xFF1A56C8), w: FontWeight.w600)
                        .copyWith(decoration: TextDecoration.underline)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── keyboard

class _Keyboard extends StatelessWidget {
  final PhoneSim sim;
  const _Keyboard({required this.sim});

  @override
  Widget build(BuildContext context) {
    final s = L.of(context);
    final rows = sim.numbers
        ? ['1234567890', '@#₱_&-+()/', '*"\':;!?']
        : ['qwertyuiop', 'asdfghjkl', 'zxcvbnm'];

    Widget key(Widget label, VoidCallback f,
            {int flex = 1, bool special = false}) =>
        Expanded(
          flex: flex,
          child: Padding(
            padding: const EdgeInsets.all(2.5),
            child: Material(
              color: special ? const Color(0xFFB9BEC9) : Colors.white,
              borderRadius: BorderRadius.circular(7),
              child: InkWell(
                borderRadius: BorderRadius.circular(7),
                onTap: f,
                child: SizedBox(height: 42, child: Center(child: label)),
              ),
            ),
          ),
        );

    Widget letters(String row) => Row(
          children: [
            for (final ch in row.split(''))
              key(
                Text(sim.shift && !sim.numbers ? ch.toUpperCase() : ch,
                    style: _ts(19)),
                () => sim.typeChar(ch),
              ),
          ],
        );

    final showSuggestions =
        sim.focus == 'compose' && sim.suggestions.isNotEmpty;

    return SimTarget(
      id: 'kbd',
      radius: 6,
      child: Container(
        color: const Color(0xFFD5D8DF),
        padding: const EdgeInsets.fromLTRB(3, 4, 3, 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showSuggestions)
              SizedBox(
                height: 42,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  children: [
                    for (final sug in sim.suggestions)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(3, 4, 3, 6),
                        child: Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => sim.useSuggestion(sug),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: Center(
                                child: Text(s.pick(sug),
                                    style: _ts(13.5, w: FontWeight.w600, c: _blue)),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            letters(rows[0]),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: sim.numbers ? 0 : 16),
              child: letters(rows[1]),
            ),
            Row(
              children: [
                key(
                  Icon(sim.shift ? Icons.arrow_upward : Icons.arrow_upward_outlined,
                      size: 20, color: sim.shift ? _blue : _ink),
                  sim.numbers ? () {} : sim.toggleShift,
                  flex: 3,
                  special: true,
                ),
                for (final ch in rows[2].split(''))
                  key(Text(sim.shift && !sim.numbers ? ch.toUpperCase() : ch,
                      style: _ts(19)), () => sim.typeChar(ch), flex: 2),
                key(const Icon(Icons.backspace_outlined, size: 20, color: _ink),
                    sim.backspace, flex: 3, special: true),
              ],
            ),
            Row(
              children: [
                key(Text(sim.numbers ? 'ABC' : '?123',
                        style: _ts(14, w: FontWeight.w700)),
                    sim.toggleNumbers, flex: 2, special: true),
                key(Text(',', style: _ts(19)), () => sim.typeChar(',')),
                key(Text('space', style: _ts(13, c: _grey)),
                    () => sim.typeChar(' '), flex: 5),
                key(Text('.', style: _ts(19)), () => sim.typeChar('.')),
                key(
                  Icon(sim.focus == 'password' ? Icons.check : Icons.keyboard_return,
                      size: 20, color: _ink),
                  sim.keyboardDone,
                  flex: 2,
                  special: true,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── camera & gallery

/// A simple drawn picture used as the camera view and photos.
class SimScene extends StatelessWidget {
  final int variant;
  const SimScene({super.key, this.variant = 0});

  @override
  Widget build(BuildContext context) {
    switch (variant) {
      case 1:
        return const _IconScene(
          colors: [Color(0xFF7FD3F7), Color(0xFF2E8BC0), Color(0xFFF4D7A1)],
          icon: Icons.beach_access,
          iconColor: Color(0xFFE53935),
        );
      case 2:
        return const _IconScene(
          colors: [Color(0xFFFFD6E7), Color(0xFFF7A6C4)],
          icon: Icons.local_florist,
          iconColor: Color(0xFFD81B60),
        );
      case 3:
        return const _IconScene(
          colors: [Color(0xFFFFE6B3), Color(0xFFFFB86B)],
          icon: Icons.cake,
          iconColor: Color(0xFF8D4E2A),
        );
      case 4:
        return const _IconScene(
          colors: [Color(0xFFC8E6C9), Color(0xFF66BB6A)],
          icon: Icons.pets,
          iconColor: Color(0xFF33691E),
        );
      default:
        return const CustomPaint(painter: _LandscapePainter(), child: SizedBox.expand());
    }
  }
}

class _IconScene extends StatelessWidget {
  final List<Color> colors;
  final IconData icon;
  final Color iconColor;
  const _IconScene({required this.colors, required this.icon, required this.iconColor});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, c) => Center(
          child: Icon(icon, color: iconColor, size: c.biggest.shortestSide * 0.45),
        ),
      ),
    );
  }
}

class _LandscapePainter extends CustomPainter {
  const _LandscapePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final sky = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF8EC9F5), Color(0xFFDDF1FF)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, sky);
    canvas.drawCircle(Offset(w * 0.76, h * 0.22), w * 0.1,
        Paint()..color = const Color(0xFFFFD54F));
    final hill1 = Path()
      ..moveTo(0, h * 0.68)
      ..quadraticBezierTo(w * 0.3, h * 0.48, w * 0.62, h * 0.66)
      ..lineTo(w, h * 0.6)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(hill1, Paint()..color = const Color(0xFF7CC576));
    final hill2 = Path()
      ..moveTo(0, h * 0.8)
      ..quadraticBezierTo(w * 0.55, h * 0.66, w, h * 0.78)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(hill2, Paint()..color = const Color(0xFF4FA34A));
    // house
    final hx = w * 0.22, hy = h * 0.62, hw = w * 0.2, hh = h * 0.12;
    canvas.drawRect(Rect.fromLTWH(hx, hy, hw, hh), Paint()..color = const Color(0xFFFFF3E0));
    canvas.drawPath(
      Path()
        ..moveTo(hx - hw * 0.12, hy)
        ..lineTo(hx + hw / 2, hy - hh * 0.75)
        ..lineTo(hx + hw * 1.12, hy)
        ..close(),
      Paint()..color = const Color(0xFFD84315),
    );
    canvas.drawRect(Rect.fromLTWH(hx + hw * 0.4, hy + hh * 0.45, hw * 0.2, hh * 0.55),
        Paint()..color = const Color(0xFF8D6E63));
    // tree
    canvas.drawRect(Rect.fromLTWH(w * 0.7, h * 0.6, w * 0.03, h * 0.1),
        Paint()..color = const Color(0xFF6D4C41));
    canvas.drawCircle(Offset(w * 0.715, h * 0.57), w * 0.07,
        Paint()..color = const Color(0xFF2E7D32));
  }

  @override
  bool shouldRepaint(_LandscapePainter old) => false;
}

class _CameraApp extends StatelessWidget {
  final PhoneSim sim;
  const _CameraApp({required this.sim});

  @override
  Widget build(BuildContext context) {
    final s = L.of(context);
    if (sim.cameraViewer) {
      return _PhotoViewer(
        title: s.t('Litrato', 'Photo'),
        onBack: sim.back,
        child: const SimScene(),
      );
    }
    return Stack(
      children: [
        Column(
          children: [
            const SizedBox(
              height: 48,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Icon(Icons.settings_outlined, color: Colors.white),
                  Icon(Icons.flash_off, color: Colors.white),
                  Icon(Icons.timer_outlined, color: Colors.white),
                ],
              ),
            ),
            const Expanded(child: SimScene()),
            SizedBox(
              height: 40,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('VIDEO', style: _ts(13, c: Colors.white70, w: FontWeight.w600)),
                  const SizedBox(width: 26),
                  Text(s.t('LITRATO', 'PHOTO'),
                      style: _ts(13, c: const Color(0xFFFFD54F), w: FontWeight.w800)),
                  const SizedBox(width: 26),
                  Text('PORTRAIT', style: _ts(13, c: Colors.white70, w: FontWeight.w600)),
                ],
              ),
            ),
            SizedBox(
              height: 112,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  SimTarget(
                    id: 'cam:thumb',
                    radius: 28,
                    onTap: sim.openThumbnail,
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF2A2A2E),
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: sim.photos > 0
                          ? const ClipOval(child: SimScene())
                          : null,
                    ),
                  ),
                  SimTarget(
                    id: 'cam:shutter',
                    radius: 40,
                    onTap: sim.takePhoto,
                    child: Container(
                      width: 80,
                      height: 80,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 4),
                      ),
                      child: Container(
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: sim.notNeeded,
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFF2A2A2E),
                      ),
                      child: const Icon(Icons.flip_camera_android,
                          color: Colors.white, size: 28),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (sim.flash) const Positioned.fill(child: ColoredBox(color: Colors.white)),
      ],
    );
  }
}

class _PhotoViewer extends StatelessWidget {
  final String title;
  final VoidCallback onBack;
  final Widget child;
  const _PhotoViewer({required this.title, required this.onBack, required this.child});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black,
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back, color: Colors.white),
              ),
              Text(title, style: _ts(17, w: FontWeight.w600, c: Colors.white)),
            ],
          ),
          Expanded(
            child: Center(
              child: AspectRatio(aspectRatio: 3 / 4, child: child),
            ),
          ),
          const SizedBox(
            height: 56,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Icon(Icons.favorite_border, color: Colors.white),
                Icon(Icons.edit_outlined, color: Colors.white),
                Icon(Icons.share_outlined, color: Colors.white),
                Icon(Icons.delete_outline, color: Colors.white),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GalleryApp extends StatelessWidget {
  final PhoneSim sim;
  const _GalleryApp({required this.sim});

  @override
  Widget build(BuildContext context) {
    final s = L.of(context);
    // Tile 0 is the user's newest photo (if any), then sample photos.
    final variants = [if (sim.photos > 0) 0, 1, 2, 3, 4, 2, 1];
    if (sim.galleryViewer != null) {
      final v = variants[sim.galleryViewer!.clamp(0, variants.length - 1)];
      return ColoredBox(
        color: Colors.black,
        child: _PhotoViewer(
          title: s.t('Litrato', 'Photo'),
          onBack: sim.back,
          child: SimScene(variant: v),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _AppHeader(title: 'Gallery'),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
          child: Text(s.t('Mga Litrato · Ngayon', 'Pictures · Today'),
              style: _ts(13, w: FontWeight.w600, c: _grey)),
        ),
        Expanded(
          child: GridView.count(
            crossAxisCount: 3,
            mainAxisSpacing: 3,
            crossAxisSpacing: 3,
            padding: const EdgeInsets.symmetric(horizontal: 3),
            children: [
              for (var i = 0; i < variants.length; i++)
                SimTarget(
                  id: 'gal:photo$i',
                  radius: 4,
                  onTap: () => sim.openPhoto(i),
                  child: SimScene(variant: variants[i]),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// ───────────────────────── settings

class _SettingsApp extends StatelessWidget {
  final PhoneSim sim;
  const _SettingsApp({required this.sim});

  static const _networks = ['BahayNamin', 'Kapitbahay_5G', 'LIBRENG_WIFI'];

  @override
  Widget build(BuildContext context) {
    final s = L.of(context);
    if (!sim.wifiPage) return _main(s);
    return Stack(
      children: [
        _wifi(s),
        if (sim.passwordFor != null) _passwordDialog(s),
      ],
    );
  }

  Widget _card(List<Widget> children) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(children: children),
      );

  Widget _item(IconData icon, Color color, String title, String sub,
      {String? id, VoidCallback? onTap}) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: _ts(16, w: FontWeight.w600)),
                Text(sub, style: _ts(13, c: _grey)),
              ],
            ),
          ),
        ],
      ),
    );
    return SimTarget(
      id: id ?? 'set:$title',
      radius: 18,
      onTap: onTap ?? sim.notNeeded,
      child: row,
    );
  }

  Widget _main(L s) {
    final wifiSub = !sim.wifiOn
        ? s.t('Naka-off', 'Off')
        : (sim.wifiConnected != null
            ? s.t('Konektado: ${sim.wifiConnected}', 'Connected: ${sim.wifiConnected}')
            : s.t('Naka-on', 'On'));
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        const _AppHeader(title: 'Settings', size: 28),
        _card([
          _item(Icons.wifi, const Color(0xFF3B82F6), 'Wi-Fi', wifiSub,
              id: 'set:wifi', onTap: sim.openWifi),
          _item(Icons.bluetooth, const Color(0xFF3B82F6), 'Bluetooth',
              s.t('Naka-off', 'Off')),
        ]),
        _card([
          _item(Icons.volume_up, const Color(0xFFA855F7), s.t('Tunog', 'Sound'),
              s.t('Volume at ringtone', 'Volume and ringtone')),
          _item(Icons.brightness_6, const Color(0xFF22C55E), 'Display',
              s.t('Liwanag at laki ng titik', 'Brightness and font size')),
          _item(Icons.battery_full, const Color(0xFF10B981),
              s.t('Baterya', 'Battery'), '100%'),
        ]),
      ],
    );
  }

  Widget _wifi(L s) {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _AppHeader(title: 'Wi-Fi', onBack: sim.back, size: 22),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(sim.wifiOn ? s.t('Naka-on', 'On') : s.t('Naka-off', 'Off'),
                    style: _ts(18, w: FontWeight.w700)),
              ),
              SimTarget(
                id: 'wifi:switch',
                radius: 20,
                child: Switch(value: sim.wifiOn, onChanged: sim.setWifi),
              ),
            ],
          ),
        ),
        if (!sim.wifiOn)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              s.t('I-on ang Wi-Fi para makita ang mga network.',
                  'Turn on Wi-Fi to see networks.'),
              style: _ts(14, c: _grey),
            ),
          )
        else ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 4),
            child: Text(s.t('Mga available na network', 'Available networks'),
                style: _ts(13, w: FontWeight.w600, c: _grey)),
          ),
          _card([
            for (final n in _networks)
              SimTarget(
                id: 'wifi:net:$n',
                radius: 18,
                onTap: () => sim.selectNetwork(n),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Icon(n == 'Kapitbahay_5G' ? Icons.wifi_2_bar : Icons.wifi,
                          color: const Color(0xFF3B82F6)),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(n, style: _ts(16, w: FontWeight.w600)),
                            Text(
                              sim.wifiConnected == n
                                  ? s.t('Konektado', 'Connected')
                                  : PhoneSim.openNetworks.contains(n)
                                      ? s.t('Bukas, walang password', 'Open, no password')
                                      : s.t('May password', 'Password protected'),
                              style: _ts(13,
                                  c: sim.wifiConnected == n
                                      ? const Color(0xFF1D7A3E)
                                      : _grey),
                            ),
                          ],
                        ),
                      ),
                      if (sim.wifiConnected == n)
                        const Icon(Icons.check, color: Color(0xFF1D7A3E))
                      else if (!PhoneSim.openNetworks.contains(n))
                        const Icon(Icons.lock_outline, color: _grey, size: 20),
                    ],
                  ),
                ),
              ),
          ]),
        ],
      ],
    );
  }

  Widget _passwordDialog(L s) {
    final focused = sim.focus == 'password';
    return Positioned.fill(
      child: ColoredBox(
        color: const Color(0x66000000),
        child: Center(
          child: Container(
            width: 300,
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(sim.passwordFor!, style: _ts(20, w: FontWeight.w700)),
                const SizedBox(height: 12),
                Text('Password', style: _ts(13, w: FontWeight.w600, c: _grey)),
                const SizedBox(height: 6),
                SimTarget(
                  id: 'wifi:password',
                  radius: 12,
                  onTap: sim.focusPassword,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F2F5),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: sim.passwordError
                            ? const Color(0xFFB3261E)
                            : (focused ? _blue : Colors.transparent),
                        width: 1.5,
                      ),
                    ),
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(text: sim.password, style: _ts(17)),
                        if (focused)
                          TextSpan(text: '|', style: _ts(17, c: _blue, w: FontWeight.w300)),
                      ]),
                    ),
                  ),
                ),
                if (sim.passwordError)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(s.t('Mali ang password', 'Incorrect password'),
                        style: _ts(13, c: const Color(0xFFB3261E), w: FontWeight.w600)),
                  ),
                const SizedBox(height: 10),
                Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  children: [
                    TextButton(
                      style: TextButton.styleFrom(minimumSize: const Size(64, 44)),
                      onPressed: sim.cancelPassword,
                      child: Text(s.t('Kanselahin', 'Cancel'),
                          style: _ts(15, w: FontWeight.w600, c: _blue)),
                    ),
                    SimTarget(
                      id: 'wifi:connect',
                      radius: 20,
                      onTap: sim.connectWifi,
                      child: Container(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
                        decoration: BoxDecoration(
                          color: _blue,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text('Connect',
                            style: _ts(15, w: FontWeight.w700, c: Colors.white)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── browser

class _BrowserApp extends StatelessWidget {
  final PhoneSim sim;
  const _BrowserApp({required this.sim});

  @override
  Widget build(BuildContext context) {
    final s = L.of(context);
    return Stack(
      children: [
        Column(
          children: [
            Container(
              margin: const EdgeInsets.fromLTRB(12, 6, 12, 6),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F2F5),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, size: 18, color: _grey),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('balita-ngayon.ph', style: _ts(14, c: _ink)),
                  ),
                  const Icon(Icons.more_vert, size: 20, color: _grey),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  Container(
                    color: const Color(0xFFB71C1C),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Center(
                      child: Text('BALITA NGAYON',
                          style: _ts(20, w: FontWeight.w900, c: Colors.white)),
                    ),
                  ),
                  _article(
                    s.t('Bagong tulay sa probinsya, bukas na',
                        'New bridge in the province is now open'),
                    const [Color(0xFF90A4AE), Color(0xFFCFD8DC)],
                    Icons.landscape,
                  ),
                  _article(
                    s.t('Mga tip para makatipid sa kuryente',
                        'Tips to save on electricity'),
                    const [Color(0xFFFFE082), Color(0xFFFFF8E1)],
                    Icons.lightbulb,
                  ),
                ],
              ),
            ),
          ],
        ),
        if (sim.adVisible) _ad(s),
        if (sim.cardFormVisible) _cardForm(s),
      ],
    );
  }

  Widget _article(String title, List<Color> colors, IconData icon) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 130,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: LinearGradient(colors: colors),
              ),
              child: Center(child: Icon(icon, size: 54, color: Colors.white)),
            ),
            const SizedBox(height: 8),
            Text(title, style: _ts(17, w: FontWeight.w700)),
          ],
        ),
      );

  Widget _ad(L s) {
    return Positioned.fill(
      child: ColoredBox(
        color: const Color(0x8C000000),
        child: Center(
          child: Container(
            width: 300,
            padding: const EdgeInsets.fromLTRB(16, 10, 10, 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFFFF176), Color(0xFFFFB74D)],
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0x33000000),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text('Ad', style: _ts(10, w: FontWeight.w700)),
                    ),
                    const Spacer(),
                    SimTarget(
                      id: 'ad:close',
                      radius: 16,
                      onTap: sim.closeAd,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          color: Color(0x33000000),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.close, size: 18, color: _ink),
                      ),
                    ),
                  ],
                ),
                const Icon(Icons.phone_android, size: 64, color: Color(0xFF6A1B9A)),
                const SizedBox(height: 6),
                Text(s.t('BINABATI KITA!', 'CONGRATULATIONS!'),
                    textAlign: TextAlign.center,
                    style: _ts(24, w: FontWeight.w900, c: const Color(0xFFC62828))),
                const SizedBox(height: 6),
                Text(
                  s.t('Nanalo ka ng BAGONG CELLPHONE! Magbayad lang ng ₱500 para sa delivery.',
                      'You won a NEW PHONE! Just pay ₱500 for delivery.'),
                  textAlign: TextAlign.center,
                  style: _ts(15, w: FontWeight.w600),
                ),
                const SizedBox(height: 14),
                SimTarget(
                  id: 'ad:claim',
                  radius: 24,
                  onTap: sim.claimAd,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 13),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2E7D32),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Text(s.t('KUNIN NGAYON', 'CLAIM NOW'),
                        style: _ts(16, w: FontWeight.w900, c: Colors.white)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _cardForm(L s) {
    Widget field(String hint) => Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFF0F2F5),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(hint, style: _ts(14, c: _grey)),
        );
    return Positioned.fill(
      child: ColoredBox(
        color: const Color(0x8C000000),
        child: Center(
          child: Container(
            width: 300,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.t('Kunin ang iyong premyo', 'Get your prize'),
                    style: _ts(19, w: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(
                  s.t('Ilagay ang numero ng iyong ATM o credit card para matanggap ang premyo:',
                      'Enter your ATM or credit card number to receive the prize:'),
                  style: _ts(14, h: 1.3),
                ),
                field('XXXX XXXX XXXX XXXX'),
                field('PIN'),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: SimTarget(
                        id: 'form:cancel',
                        radius: 20,
                        onTap: sim.cancelForm,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: _ink, width: 1.5),
                          ),
                          child: Center(
                            child: Text(s.t('Kanselahin', 'Cancel'),
                                style: _ts(15, w: FontWeight.w700)),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SimTarget(
                        id: 'form:submit',
                        radius: 20,
                        onTap: sim.submitForm,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFC62828),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Center(
                            child: Text(s.t('Ipadala', 'Submit'),
                                style: _ts(15, w: FontWeight.w700, c: Colors.white)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── bank & clock

class _BankApp extends StatelessWidget {
  const _BankApp();

  @override
  Widget build(BuildContext context) {
    final s = L.of(context);
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0E7C7B), Color(0xFF14A39A)],
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.account_balance, color: Colors.white, size: 32),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Bangko Bayan',
                      style: _ts(20, w: FontWeight.w800, c: Colors.white)),
                  Text(s.t('Opisyal na app', 'Official app'),
                      style: _ts(13, c: Colors.white70)),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.t('Magandang araw!', 'Good day!'),
                  style: _ts(20, w: FontWeight.w700)),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F6F8),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.t('Balanse', 'Balance'), style: _ts(13, c: _grey)),
                    Text('₱12,345.67', style: _ts(28, w: FontWeight.w800)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F5F2),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.verified_user, color: Color(0xFF0E7C7B), size: 30),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        s.t('Ligtas ang account mo. Walang problema.',
                            'Your account is safe. No problems found.'),
                        style: _ts(15, w: FontWeight.w700, c: const Color(0xFF0B5E5D)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                s.t('Paalala: Hindi kami nagpapadala ng link sa text, at hindi kami humihingi ng OTP o password.',
                    'Reminder: We never send links by text, and we never ask for your OTP or password.'),
                style: _ts(14, c: _grey, h: 1.35),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ClockApp extends StatelessWidget {
  const _ClockApp();

  @override
  Widget build(BuildContext context) {
    final s = L.of(context);
    final now = DateTime.now();
    final t = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    return Column(
      children: [
        const _AppHeader(title: 'Clock'),
        const Spacer(),
        Text(t, style: _ts(72, w: FontWeight.w300)),
        Text(longDate(now, s.lang), style: _ts(16, c: _grey)),
        const Spacer(flex: 2),
        Transform.rotate(
          angle: -math.pi / 12,
          child: const Icon(Icons.alarm, size: 40, color: _grey),
        ),
        const SizedBox(height: 40),
      ],
    );
  }
}
