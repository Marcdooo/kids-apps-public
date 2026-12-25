import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinytransit/core/app_config.dart';
import 'package:tinytransit/core/app_controller.dart';
import 'package:tinytransit/core/settings_store.dart';
import 'package:tinytransit/core/strings.dart';
import 'package:tinytransit/game/demo.dart';
import 'package:tinytransit/game/sim.dart';
import 'package:tinytransit/ui/game_screen.dart';
import 'package:tinytransit/ui/home_screen.dart';

/// Renders the real screens of the app (with real fonts) to store/raw/<lang>/*.png, for the
/// store screenshots. Only runs when RENDER_SHOTS is set, so normal builds skip it:
///   RENDER_SHOTS=1 flutter test test/screenshots_test.dart
/// The fonts come from tools/fonts and the Flutter SDK (Material icons). They are only
/// loaded here, the app does not use them.
void main() {
  final enabled = Platform.environment.containsKey('RENDER_SHOTS');

  Future<void> loadFont(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      final file = File(f);
      if (!file.existsSync()) throw StateError('font file missing: $f');
      loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    }
    await loader.load();
  }

  Future<void> loadFonts() async {
    const dir = 'tools/fonts';
    await loadFont('Inter', [
      for (final w in ['Regular', 'SemiBold', 'Bold', 'ExtraBold', 'Black'])
        '$dir/Inter-$w.otf',
    ]);
    await loadFont('NotoJP', ['$dir/NotoSansJP-Regular.otf', '$dir/NotoSansJP-Bold.otf']);
    final root = Platform.environment['FLUTTER_ROOT'] ?? '';
    final candidates = [
      '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.ttf',
    ];
    final icons = candidates.where((p) => File(p).existsSync()).toList();
    if (icons.isEmpty) {
      throw StateError('Material icons font not found under $root');
    }
    await loadFont('MaterialIcons', [icons.first]);
  }

  testWidgets('render store pictures', (tester) async {
    // the test binding turns shadows off, which draws hard outlines instead
    debugDisableShadows = false;
    await tester.runAsync(loadFonts);

    try {
      for (final lang in AppConfig.languages.keys) {
        final controller = (await tester.runAsync(() async {
          final c = AppController(
              store: SettingsStore.memory(), strings: await Strings.load(lang));
          await c.finishGame(138);
          return c;
        }))!;

        Widget app(Widget home) => MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: ThemeData(
                useMaterial3: true,
                colorSchemeSeed: AppConfig.seedColor,
                fontFamily: lang == 'ja' ? 'NotoJP' : 'Inter',
              ),
              home: home,
            );

        Directory('store/raw/$lang').createSync(recursive: true);

        for (final size in const [Size(1920, 1200), Size(1920, 1080)]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          Future<void> shot(GlobalKey key, String name) async {
            await tester.pump(const Duration(milliseconds: 100));
            await tester.runAsync(() async {
              final boundary =
                  key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
              final image = await boundary.toImage();
              final data = await image.toByteData(format: ui.ImageByteFormat.png);
              File('store/raw/$lang/$name-${size.width.toInt()}x${size.height.toInt()}.png')
                  .writeAsBytesSync(data!.buffer.asUint8List());
            });
            expect(tester.takeException(), isNull, reason: '$lang $name $size');
          }

          // A frozen game on a ready-made board.
          Future<void> game(String name, Sim sim, {bool paused = false}) async {
            final key = GlobalKey();
            await tester.pumpWidget(RepaintBoundary(
                key: key,
                child: app(GameScreen(
                  key: ValueKey('$lang-$name-${size.height}'),
                  controller: controller,
                  sim: sim,
                  frozen: true,
                  startPaused: paused,
                ))));
            await tester.pump();
            await shot(key, name);
          }

          await game('game1', demoSim(1));

          final homeKey = GlobalKey();
          await tester.pumpWidget(RepaintBoundary(
              key: homeKey,
              child: app(HomeScreen(
                  key: ValueKey('$lang-home-${size.height}'), controller: controller))));
          await tester.pump();
          await shot(homeKey, 'home');

          await game('game2', demoSim(2));
          await game('game3', demoSim(3));

          final upgrade = demoSim(1)
            ..choices = [Upgrade.train, Upgrade.seats];
          await game('game4', upgrade);

          await game('pause', demoSim(1), paused: true);

          final over = demoSim(2)
            ..over = true
            ..delivered = 161;
          await game('game5', over);
        }
        await tester.pumpWidget(const SizedBox());
      }
    } finally {
      debugDisableShadows = true;
    }
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }, skip: !enabled);
}
