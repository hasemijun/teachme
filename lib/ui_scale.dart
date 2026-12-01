import 'package:flutter/widgets.dart';

/// The chosen UI scale: `null` means automatic (picked from the screen size),
/// otherwise a fixed factor such as 0.75 or 1.0.
class ScaleController extends ValueNotifier<double?> {
  ScaleController(super.value);
}

/// Smallest and largest scales offered in the settings, and the step size.
const double kMinScale = 0.6;
const double kMaxScale = 1.3;
const double kScaleStep = 0.05;

/// Never make the layout narrower than this many logical pixels, so large
/// scales cannot squeeze the screens on small phones.
const double _minLayoutWidth = 320;

/// Scale used when the setting is "Automatic". It depends on the screen's
/// size in density-independent pixels (dp), which is the resolution divided
/// by the pixel density:
///
/// * phones (shortest side under 600 dp): 75%
/// * small tablets (600 to 839 dp): 90%
/// * large tablets (840 dp and up): 100%
double autoScaleFor(Size screen) {
  final shortest = screen.shortestSide;
  if (shortest >= 840) return 1.0;
  if (shortest >= 600) return 0.9;
  return 0.75;
}

/// Largest scale that still leaves at least [_minLayoutWidth] dp of layout.
double maxScaleFor(Size screen) {
  final fit = screen.shortestSide / _minLayoutWidth;
  return _snap(fit.clamp(kMinScale, kMaxScale), down: true);
}

double _snap(double v, {bool down = false}) {
  final steps = v / kScaleStep;
  return (down ? (steps + 1e-6).floor() : steps.round()) * kScaleStep;
}

/// What the settings screen needs to know about scaling.
class UiScale extends InheritedWidget {
  final ScaleController controller;

  /// The scale in use right now.
  final double effective;

  /// What "Automatic" picks on this screen.
  final double auto;

  /// The largest scale allowed on this screen.
  final double max;

  const UiScale({
    super.key,
    required this.controller,
    required this.effective,
    required this.auto,
    required this.max,
    required super.child,
  });

  static UiScale of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<UiScale>()!;

  bool get isAuto => controller.value == null;

  /// Sets a fixed scale (rounded to the step and kept within limits).
  void set(double scale) =>
      controller.value = _snap(scale.clamp(kMinScale, max).toDouble());

  void useAuto() => controller.value = null;

  @override
  bool updateShouldNotify(UiScale old) =>
      effective != old.effective || auto != old.auto || max != old.max ||
      controller != old.controller;
}

/// Scales the whole app (text, icons, spacing and touch areas together),
/// like Android's "Display size" setting. Put it in `MaterialApp.builder` so
/// dialogs and every page are scaled too.
///
/// At 75%, everything is drawn at three quarters of its size and the app gets
/// a third more room on screen.
class UiScaler extends StatelessWidget {
  final ScaleController controller;
  final Widget child;
  const UiScaler({super.key, required this.controller, required this.child});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double?>(
      valueListenable: controller,
      builder: (context, chosen, _) {
        final mq = MediaQuery.of(context);
        final auto = autoScaleFor(mq.size);
        final max = maxScaleFor(mq.size);
        final scale = (chosen ?? auto).clamp(kMinScale, max).toDouble();
        final size = mq.size / scale;
        final scaled = mq.copyWith(
          size: size,
          devicePixelRatio: mq.devicePixelRatio * scale,
          padding: mq.padding / scale,
          viewPadding: mq.viewPadding / scale,
          viewInsets: mq.viewInsets / scale,
          systemGestureInsets: mq.systemGestureInsets / scale,
        );
        // The widget structure stays the same at every scale (even 100%),
        // so changing the scale never resets the pages underneath.
        return UiScale(
          controller: controller,
          effective: scale,
          auto: auto,
          max: max,
          child: FittedBox(
            fit: BoxFit.fill,
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: size.width,
              height: size.height,
              child: MediaQuery(data: scaled, child: child),
            ),
          ),
        );
      },
    );
  }
}
