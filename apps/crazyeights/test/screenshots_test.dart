import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:crazyeights/core/app_config.dart';
import 'package:crazyeights/core/app_controller.dart';
import 'package:crazyeights/core/settings_store.dart';
import 'package:crazyeights/core/strings.dart';
import 'package:crazyeights/game/crazy.dart';
import 'package:crazyeights/ui/game_screen.dart';
import 'package:crazyeights/ui/board_view.dart';
import 'package:crazyeights/ui/home_screen.dart';
import 'package:crazyeights/ui/setup_screen.dart';
import 'package:crazyeights/ui/card_art.dart';
import 'package:crazyeights/ui/tour_art.dart';
import 'package:crazyeights/ui/tour_screen.dart';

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

  /// A hand that everybody has played (with the opponents' brain) for [steps] moves, stopping
  /// when it is the player's turn and [when] is true.
  Crazy played(int table, int seed, int steps,
      {int handNo = 0, List<int>? scores, bool Function(Crazy)? when}) {
    final g = Crazy.start(kTour[table - 1], Random(seed), handNo: handNo, scores: scores);
    var n = 0;
    while (!g.handOver && n < 300) {
      if (n >= steps && g.turn == 0 && (when == null || when(g))) break;
      g.aiStep(g.turn);
      n++;
    }
    return g;
  }

  testWidgets('render store pictures', (tester) async {
    // the test binding turns shadows off, which draws hard outlines instead
    debugDisableShadows = false;
    await tester.runAsync(loadFonts);

    try {
      final only = Platform.environment['SHOTS_LANG'];
      for (final lang in AppConfig.languages.keys) {
        if (only != null && only != lang) continue;
        final homeGame = played(15, 5, 6, handNo: 2, scores: [38, 52]);
        SharedPreferences.setMockInitialValues({
          for (var t = 1; t <= 14; t++) 'stars_$t': const [3, 2, 3, 1, 2][t % 5],
          'wins_free': 7,
          'save': homeGame.encode(),
        });
        final controller = (await tester.runAsync(() async {
          final store = await SettingsStore.load();
          return AppController(store: store, strings: await Strings.load(lang));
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

        final names = ['game1', 'tour', 'home', 'game4', 'game5', 'setup', 'game7'];
        Widget? current;

        Widget show(Crazy g, {Spot? cursor, bool hint = false}) => GameScreen(
            controller: controller,
            rules: g.rules,
            game: g,
            autoPlay: false,
            cursor: cursor,
            hint: hint ? g.hint() : null);

        bool roomy(Crazy g) => g.hands[0].length > 4 && g.playable(0).length > 1;

        void prepare(String name) {
          current = switch (name) {
            'game1' => show(played(24, 12, 9, handNo: 1, scores: [44, 38, 61, 20], when: roomy),
                hint: true),
            'tour' => TourScreen(controller: controller),
            'home' => HomeScreen(controller: controller),
            // cards to take because of twos
            'game4' => show(
                played(18, 4, 6, handNo: 2, scores: [33, 49, 12, 27], when: (g) => g.pending > 0),
                cursor: const Spot('stock')),
            'game5' => show(played(5, 9, 5, handNo: 1, scores: [24, 38, 11], when: roomy)),
            'setup' => SetupScreen(controller: controller),
            _ => show(played(12, 30, 8, handNo: 3, scores: [62, 35, 51, 40], when: roomy),
                hint: true),
          };
        }

        for (final size in const [Size(1920, 1200), Size(1920, 1080)]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          for (final name in names) {
            // the four-color deck on two of the pictures
            await controller.setFourColor(name == 'game5');
            if (name == 'home') {
              // leaving a game screen saves that game: put the right one back
              await tester.pumpWidget(const SizedBox());
              await controller.saveGame(homeGame.encode());
            }
            prepare(name);
            final key = GlobalKey();
            await tester.pumpWidget(RepaintBoundary(key: key, child: app(current!)));
            await tester.pump(const Duration(milliseconds: 100));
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
        }
        await tester.pumpWidget(const SizedBox());
      }
    } finally {
      debugDisableShadows = true;
    }
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }, skip: !enabled);

  /// The icon and the backgrounds of the store pictures (make_store_assets.py builds on them).
  testWidgets('render store art', (tester) async {
    await tester.runAsync(loadFonts);
    Directory('store/art').createSync(recursive: true);
    Future<void> render(String name, Size size, void Function(Canvas, Size) draw) async {
      await tester.runAsync(() async {
        final rec = ui.PictureRecorder();
        draw(Canvas(rec), size);
        final image =
            await rec.endRecording().toImage(size.width.toInt(), size.height.toInt());
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        File('store/art/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
      });
    }

    await render('icon', const Size(1024, 1024), (canvas, size) {
      const SceneryPainter(2).paint(canvas, size);
      // three rivals look over a fan of power cards with an eight in front
      drawRival(canvas, const Rect.fromLTWH(40, 150, 360, 360), 7);
      drawRival(canvas, const Rect.fromLTWH(624, 150, 360, 360), 2);
      drawRival(canvas, const Rect.fromLTWH(272, 30, 480, 480), 5);
      const cards = [1, 11 + 26, 6 + 39, 7 + 13];
      const spots = [(250.0, -0.36), (770.0, 0.36), (640.0, 0.14), (440.0, -0.1)];
      for (final (i, (x, angle)) in spots.indexed) {
        canvas.save();
        canvas.translate(x, 745 + 60 * angle.abs());
        canvas.rotate(angle);
        drawCard(canvas, Rect.fromCenter(center: Offset.zero, width: 370, height: 518), cards[i],
            rules: kTour.last);
        canvas.restore();
      }
    });
    for (final (stop, name) in ['harbor', 'forest', 'desert', 'city'].indexed) {
      await render(name, const Size(1920, 1080), SceneryPainter(stop).paint);
    }
  }, skip: !enabled);
}
