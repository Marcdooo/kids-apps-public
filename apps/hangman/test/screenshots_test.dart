import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:hangman/core/app_config.dart';
import 'package:hangman/core/app_controller.dart';
import 'package:hangman/core/settings_store.dart';
import 'package:hangman/core/strings.dart';
import 'package:hangman/game/word_bank.dart';
import 'package:hangman/ui/game_screen.dart';
import 'package:hangman/ui/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Renders the real screens of the app (with real fonts) to store/raw/<lang>/*.png, for the
/// store screenshots. Only runs when RENDER_SHOTS is set, so normal builds skip it:
///   RENDER_SHOTS=1 flutter test test/screenshots_test.dart
/// The scenes below play the game with taps, so the pictures show real states of the screens.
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
      for (final w in ['Regular', 'SemiBold', 'Bold', 'ExtraBold', 'Black']) '$dir/Inter-$w.otf',
    ]);
    await loadFont('NotoJP', ['$dir/NotoSansJP-Regular.otf', '$dir/NotoSansJP-Bold.otf']);
    final root = Platform.environment['FLUTTER_ROOT'] ?? '';
    final candidates = [
      '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.ttf',
    ];
    final icons = candidates.where((p) => File(p).existsSync()).toList();
    if (icons.isEmpty) throw StateError('Material icons font not found under $root');
    await loadFont('MaterialIcons', [icons.first]);
  }

  WordBank bankFor(String lang) =>
      WordBank.fromJson(jsonDecode(File('assets/words/$lang.json').readAsStringSync()) as Map<String, dynamic>);

  /// A topic word with 6 to 8 letters (the longest one if there is none).
  String wordOf(WordBank bank, String topic) {
    final words = bank.topics[topic]!;
    return words.firstWhere((w) => w.length >= 6 && w.length <= 8, orElse: () => words.reduce((a, b) => a.length >= b.length ? a : b));
  }

  /// Letters of the keyboard that are not in [word], from the end of the alphabet.
  List<String> wrongLetters(WordBank bank, String word, int n) =>
      bank.alphabet.split('').reversed.where((l) => !word.contains(l)).take(n).toList();

  Future<void> tapKeys(WidgetTester tester, Iterable<String> ids) async {
    for (final id in ids) {
      await tester.tap(find.byKey(ValueKey('key-$id')));
      await tester.pump(const Duration(milliseconds: 40));
    }
    await tester.pump(const Duration(milliseconds: 700));
  }

  const scenes = ['home', 'playing', 'almost', 'win', 'lose', 'duel'];

  testWidgets('render store pictures', (tester) async {
    // the test binding turns shadows off, which draws hard outlines instead
    debugDisableShadows = false;
    await tester.runAsync(loadFonts);

    try {
      for (final lang in AppConfig.languages.keys) {
        Directory('store/raw/$lang').createSync(recursive: true);
        final bank = bankFor(lang);
        final animal = wordOf(bank, 'animals');
        final food = wordOf(bank, 'food');
        for (final size in const [Size(1920, 1200), Size(1920, 1080)]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          for (final name in scenes) {
            SharedPreferences.setMockInitialValues({});
            late Strings strings;
            final controller = (await tester.runAsync(() async {
              strings = await Strings.load(lang);
              return AppController(store: SettingsStore.memory(), strings: strings, bank: bank, random: Random(5));
            }))!;
            controller.setCategory('animals');
            for (var i = 0; i < 4; i++) {
              controller.recordResult(won: true);
            }
            final key = GlobalKey();
            final mode = name == 'duel' ? PlayMode.duel : PlayMode.solo;
            final Widget home = name == 'home'
                ? HomeScreen(controller: controller)
                : GameScreen(controller: controller, mode: mode, word: mode == PlayMode.solo ? animal : null, random: Random(2));
            await tester.pumpWidget(RepaintBoundary(
              key: key,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: ThemeData(
                  useMaterial3: true,
                  colorSchemeSeed: AppConfig.seedColor,
                  fontFamily: lang == 'ja' ? 'NotoJP' : 'Inter',
                ),
                home: home,
              ),
            ));
            await tester.pump(const Duration(milliseconds: 100));
            final letters = animal.split('');
            switch (name) {
              case 'playing':
                await tapKeys(tester, [letters[0], letters[2], ...wrongLetters(bank, animal, 2)]);
              case 'almost':
                await tapKeys(tester, [letters[0], letters[1], letters[3], ...wrongLetters(bank, animal, 5)]);
              case 'win':
                await tapKeys(tester, [...wrongLetters(bank, animal, 1), ...letters.toSet()]);
              case 'lose':
                await tapKeys(tester, [letters[1], ...wrongLetters(bank, animal, 7)]);
              case 'duel':
                await tapKeys(tester, food.split('').take(6));
              default:
                break;
            }
            await tester.pump(const Duration(milliseconds: 100));
            await tester.runAsync(() async {
              final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
              final image = await boundary.toImage();
              final data = await image.toByteData(format: ui.ImageByteFormat.png);
              File('store/raw/$lang/$name-${size.width.toInt()}x${size.height.toInt()}.png')
                  .writeAsBytesSync(data!.buffer.asUint8List());
            });
            expect(tester.takeException(), isNull, reason: '$lang $name $size');
            await tester.pumpWidget(const SizedBox());
          }
        }
      }
    } finally {
      debugDisableShadows = true;
    }
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }, skip: !enabled, timeout: const Timeout(Duration(minutes: 10)));
}
