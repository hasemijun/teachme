// UI scaling: automatic 75% on phones, limits, settings control, saving.
// Run with: flutter test

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path/path.dart' as p;
import 'package:teachme/db.dart';
import 'package:teachme/i18n.dart';
import 'package:teachme/theme.dart';
import 'package:teachme/ui.dart';
import 'package:teachme/ui_scale.dart';

double onScreenWidth(WidgetTester t) {
  final f = find.byKey(const Key('box'));
  return t.getBottomRight(f).dx - t.getTopLeft(f).dx;
}

void main() {
  test('auto scale and limits', () {
    expect(autoScaleFor(const Size(360, 800)), 0.75);
    expect(autoScaleFor(const Size(411, 914)), 0.75);
    expect(autoScaleFor(const Size(800, 1280)), 0.9);   // 7-8 inch tablet
    expect(autoScaleFor(const Size(1280, 900)), 1.0);   // large tablet, landscape
    expect(maxScaleFor(const Size(360, 800)), closeTo(1.10, 1e-9));
    expect(maxScaleFor(const Size(411, 914)), closeTo(1.25, 1e-9));
    expect(maxScaleFor(const Size(800, 1280)), closeTo(1.3, 1e-9));
  });

  testWidgets('scales the whole UI and keeps pages when changed', (t) async {
    t.view.physicalSize = const Size(390 * 3, 844 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final ctl = ScaleController(null);
    Size? inner;
    await t.pumpWidget(LangScope(
      controller: LangController(AppLang.en),
      child: MaterialApp(
        theme: buildTheme(),
        builder: (c, child) => UiScaler(controller: ctl, child: child!),
        home: Builder(builder: (c) {
          inner = MediaQuery.sizeOf(c);
          return Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => Navigator.of(c).push(MaterialPageRoute(
                  builder: (_) => const Scaffold(
                    body: Center(child: SizedBox(key: Key('box'), width: 100, height: 100)),
                  ),
                )),
                child: const Text('open'),
              ),
            ),
          );
        }),
      ),
    ));
    // Automatic on a 390 dp phone = 75%: the app lays out in 520 dp.
    expect(inner!.width, closeTo(520, 0.01));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(onScreenWidth(t), closeTo(75, 0.01));

    ctl.value = 1.0;
    await t.pumpAndSettle();
    // Same page still open, now at full size.
    expect(find.byKey(const Key('box')), findsOneWidget);
    expect(onScreenWidth(t), closeTo(100, 0.01));

    ctl.value = 2.0; // above the limit for this phone -> clamped to 1.2
    await t.pumpAndSettle();
    expect(onScreenWidth(t), closeTo(120, 0.01));
  });

  testWidgets('display size control steps and auto switch', (t) async {
    t.view.physicalSize = const Size(390 * 3, 844 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final ctl = ScaleController(null);
    await t.pumpWidget(LangScope(
      controller: LangController(AppLang.en),
      child: MaterialApp(
        theme: buildTheme(),
        builder: (c, child) => UiScaler(controller: ctl, child: child!),
        home: const Scaffold(body: SingleChildScrollView(child: DisplaySizeControl())),
      ),
    ));
    expect(find.text('75%'), findsOneWidget);
    expect(find.text('Based on screen size: 75%'), findsOneWidget);
    await t.tap(find.byTooltip('Larger'));
    await t.pumpAndSettle();
    expect(ctl.value, closeTo(0.8, 1e-9));
    expect(find.text('80%'), findsOneWidget);
    expect(find.text('Your choice'), findsOneWidget);
    for (var i = 0; i < 10; i++) {
      await t.tap(find.byTooltip('Smaller'));
      await t.pumpAndSettle();
    }
    expect(ctl.value, closeTo(0.6, 1e-9)); // stops at the minimum
    await t.tap(find.byType(Switch));
    await t.pumpAndSettle();
    expect(ctl.value, isNull);
    expect(find.text('75%'), findsOneWidget);
  });

  test('setting is saved', () async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await deleteDatabase(p.join(await getDatabasesPath(), 'teachme.db'));
    final db = AppDb.instance;
    expect(await db.loadUiScale(), isNull);
    await db.saveUiScale(0.85);
    expect(await db.loadUiScale(), closeTo(0.85, 1e-9));
    await db.saveUiScale(null);
    expect(await db.loadUiScale(), isNull);
  });
}
