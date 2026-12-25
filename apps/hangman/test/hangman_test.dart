import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:hangman/core/app_config.dart';
import 'package:hangman/core/app_controller.dart';
import 'package:hangman/core/settings_store.dart';
import 'package:hangman/core/strings.dart';
import 'package:hangman/game/hangman_logic.dart';
import 'package:hangman/game/word_bank.dart';
import 'package:hangman/ui/balloon_paint.dart';
import 'package:hangman/ui/game_screen.dart';
import 'package:hangman/ui/home_screen.dart';
import 'package:hangman/ui/keyboard_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

WordBank bankFor(String lang) =>
    WordBank.fromJson(jsonDecode(File('assets/words/$lang.json').readAsStringSync()) as Map<String, dynamic>);

WordBank smallBank({String alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'}) => WordBank(
      alphabet: alphabet,
      topics: {
        'animals': ['CAT', 'DOG', 'HORSE'],
        'food': ['CAKE', 'PIZZA', 'SOUP'],
      },
      everyday: ['WATER', 'HOUSE', 'LIGHT'],
    );

AppController makeController({WordBank? bank, SettingsStore? store, int seed = 1}) => AppController(
      store: store ?? SettingsStore.memory(),
      strings: Strings.empty(),
      bank: bank ?? smallBank(),
      random: Random(seed),
    );

BalloonPainter painterOf(WidgetTester tester) {
  final scene = find.byKey(const ValueKey('scene'));
  final paints = find.descendant(of: scene, matching: find.byType(CustomPaint)).evaluate().map((e) => e.widget);
  return paints.whereType<CustomPaint>().map((w) => w.painter).whereType<BalloonPainter>().single;
}

Finder slotText(int i, String letter) =>
    find.descendant(of: find.byKey(ValueKey('slot-$i')), matching: find.text(letter));

Future<void> setView(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> pumpGame(WidgetTester tester, AppController c, PlayMode mode, {String? word, Size size = const Size(1000, 600)}) async {
  SharedPreferences.setMockInitialValues({});
  await setView(tester, size);
  await tester.pumpWidget(MaterialApp(
    home: GameScreen(controller: c, mode: mode, word: word, random: Random(3)),
  ));
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> tapKey(WidgetTester tester, String id) async {
  await tester.tap(find.byKey(ValueKey('key-$id')));
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  group('the game rules', () {
    test('right and wrong letters', () {
      final g = HangmanGame('CAT');
      expect(g.livesLeft, maxLives);
      expect(g.guess('C'), Guess.hit);
      expect(g.guess('C'), Guess.ignored);
      expect(g.guess('Z'), Guess.miss);
      expect(g.livesLeft, maxLives - 1);
      expect(g.misses, ['Z']);
      expect(g.shown(0), 'C');
      expect(g.shown(1), isNull);
      expect(g.won, isFalse);
      g.guess('A');
      g.guess('T');
      expect(g.won, isTrue);
      expect(g.lost, isFalse);
      expect(g.guess('Q'), Guess.ignored, reason: 'nothing counts after the end');
    });

    test('seven wrong letters lose, a repeated letter costs nothing', () {
      final g = HangmanGame('CAT');
      for (final l in 'ZXQJVKW'.split('')) {
        expect(g.over, isFalse);
        expect(g.guess(l), Guess.miss);
        expect(g.guess(l), Guess.ignored);
      }
      expect(g.livesLeft, 0);
      expect(g.lost, isTrue);
      expect(g.won, isFalse);
    });

    test('a word with the same letter twice shows both', () {
      final g = HangmanGame('BALLOON');
      g.guess('L');
      g.guess('O');
      expect([for (var i = 0; i < 7; i++) g.shown(i)], [null, null, 'L', 'L', 'O', 'O', null]);
      expect(g.hiddenCount, 3);
    });

    test('a hint shows a hidden letter and costs a balloon, never the last one', () {
      final g = HangmanGame('CAT');
      final rnd = Random(5);
      final letter = g.hint(rnd);
      expect(letter, isNotNull);
      expect('CAT'.contains(letter!), isTrue);
      expect(g.livesLeft, maxLives - 1);
      expect(g.misses, isEmpty);
      for (var i = 0; i < 5; i++) {
        g.guess('ZXQJVK'[i]);
      }
      expect(g.livesLeft, 1);
      expect(g.canHint, isFalse);
      expect(g.hint(rnd), isNull);
      expect(g.livesLeft, 1);
    });

    test('hints that find the last letters win the game', () {
      final g = HangmanGame('AB');
      final rnd = Random(2);
      g.hint(rnd);
      g.hint(rnd);
      expect(g.won, isTrue);
      expect(g.livesLeft, maxLives - 2);
    });
  });

  group('the words', () {
    for (final lang in AppConfig.languages.keys) {
      test('$lang: every word can be typed on the keyboard', () {
        final bank = bankFor(lang);
        expect(bank.alphabet.length, greaterThan(20));
        for (final cat in WordBank.categories) {
          final pool = bank.pool(cat);
          expect(pool.length, greaterThanOrEqualTo(20), reason: '$lang $cat');
          for (final w in pool) {
            expect(w.length, inInclusiveRange(3, maxSecret), reason: w);
            expect(w.split('').every(bank.isLetter), isTrue, reason: '$lang $w');
          }
        }
        expect(bank.pool('mix').length, bank.topics.values.fold<int>(0, (a, b) => a + b.length) + bank.everyday.length);
      });
    }

    test('pick avoids the recent words', () {
      final bank = smallBank();
      final rnd = Random(9);
      final recent = ['CAT', 'DOG'];
      for (var i = 0; i < 40; i++) {
        expect(bank.pick('animals', rnd, recent), 'HORSE');
      }
      // when everything is recent a word is still found
      expect(bank.pick('animals', rnd, ['CAT', 'DOG', 'HORSE']), isNotEmpty);
    });

    test('the controller does not repeat a word at once', () {
      final c = makeController(bank: bankFor('en'));
      c.setCategory('animals');
      final seen = <String>[];
      for (var i = 0; i < 12; i++) {
        seen.add(c.nextWord());
      }
      expect(seen.toSet().length, seen.length);
    });
  });

  group('the controller', () {
    test('statistics and the streak are saved', () {
      final store = SettingsStore.memory();
      final c = makeController(store: store);
      c.recordResult(won: true);
      c.recordResult(won: true);
      c.recordResult(won: false);
      c.recordResult(won: true);
      expect([c.wins, c.losses, c.streak, c.bestStreak], [3, 1, 1, 2]);
      final again = makeController(store: store);
      expect([again.wins, again.losses, again.streak, again.bestStreak], [3, 1, 1, 2]);
    });

    test('the topic is saved and reset brings everything back', () async {
      final store = SettingsStore.memory();
      final c = makeController(store: store);
      c.setCategory('travel');
      c.setCategory('nonsense');
      expect(c.category, 'travel');
      expect(makeController(store: store).category, 'travel');
      c.recordResult(won: true);
      await c.resetAll();
      expect(c.category, 'animals');
      expect(c.wins, 0);
      expect(makeController(store: store).wins, 0);
    });

    test('cleanWord keeps only letters of the keyboard', () {
      final c = makeController();
      expect(c.cleanWord('a-b c1d'), 'ABCD');
    });
  });

  group('the pictures', () {
    test('every balloon is inside the picture', () {
      for (final size in const [Size(330, 330), Size(300, 420), Size(500, 300), Size(340, 200), Size(900, 700)]) {
        final r = BalloonPainter.balloonRadius(size);
        for (var i = 0; i < maxLives; i++) {
          final c = BalloonPainter.balloonCenter(i, maxLives, size);
          expect(c.dx - r, greaterThanOrEqualTo(0), reason: '$size $i');
          expect(c.dx + r, lessThanOrEqualTo(size.width), reason: '$size $i');
          expect(c.dy - r, greaterThanOrEqualTo(0), reason: '$size $i');
        }
      }
    });

    test('the keyboard picks columns that make the keys big', () {
      expect(KeyboardView.bestColumns(26, 800, 300), 9);
      final cols = KeyboardView.bestColumns(77, 500, 300);
      expect(cols * ((77 + cols - 1) ~/ cols), greaterThanOrEqualTo(77));
      expect(KeyboardView.bestColumns(1, 100, 100), 1);
    });
  });

  group('one player', () {
    testWidgets('right letters fill the boxes, wrong ones pop balloons', (tester) async {
      final c = makeController();
      await pumpGame(tester, c, PlayMode.solo, word: 'CAT');
      expect(painterOf(tester).left, maxLives);
      await tapKey(tester, 'A');
      expect(slotText(1, 'A'), findsOneWidget);
      expect(painterOf(tester).left, maxLives);
      await tapKey(tester, 'Z');
      expect(painterOf(tester).left, maxLives - 1);
      expect(painterOf(tester).popIndex, maxLives - 1);
      // the same wrong letter again costs nothing
      await tapKey(tester, 'Z');
      expect(painterOf(tester).left, maxLives - 1);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('finding the word shows the result and counts a win', (tester) async {
      final c = makeController();
      await pumpGame(tester, c, PlayMode.solo, word: 'CAT');
      await tapKey(tester, 'C');
      await tapKey(tester, 'A');
      expect(find.byKey(const ValueKey('next')), findsNothing);
      await tapKey(tester, 'T');
      expect(find.text('win'), findsOneWidget);
      expect(find.byKey(const ValueKey('next')), findsOneWidget);
      expect(painterOf(tester).mood, Mood.win);
      expect(c.wins, 1);
      expect(c.streak, 1);
      await tester.tap(find.byKey(const ValueKey('next')));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const ValueKey('next')), findsNothing);
      expect(painterOf(tester).left, maxLives);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('seven wrong letters lose and show the word', (tester) async {
      final c = makeController();
      await pumpGame(tester, c, PlayMode.solo, word: 'CAT');
      for (final l in 'ZXQJVKW'.split('')) {
        await tapKey(tester, l);
      }
      expect(find.text('lose'), findsOneWidget);
      expect(find.text('word_was'), findsOneWidget);
      expect(painterOf(tester).mood, Mood.lose);
      expect(painterOf(tester).left, 0);
      expect(slotText(0, 'C'), findsOneWidget, reason: 'the word is shown at the end');
      expect(c.losses, 1);
      expect(c.streak, 0);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the hint shows a letter and pops a balloon', (tester) async {
      final c = makeController();
      await pumpGame(tester, c, PlayMode.solo, word: 'CAT');
      await tester.tap(find.byKey(const ValueKey('hint')));
      await tester.pump(const Duration(milliseconds: 600));
      expect(painterOf(tester).left, maxLives - 1);
      final shown = [0, 1, 2].where((i) => slotText(i, 'CAT'[i]).evaluate().isNotEmpty);
      expect(shown.length, 1);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the letters of a physical keyboard work too', (tester) async {
      final c = makeController();
      await pumpGame(tester, c, PlayMode.solo, word: 'CAT');
      await tester.sendKeyEvent(LogicalKeyboardKey.keyA, character: 'a');
      await tester.pump(const Duration(milliseconds: 100));
      expect(slotText(1, 'A'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('two players', () {
    testWidgets('type a secret word, pass it on, guess it, swap roles', (tester) async {
      final c = makeController();
      await pumpGame(tester, c, PlayMode.duel);
      expect(find.byKey(const ValueKey('prompt')), findsOneWidget);
      expect(find.byKey(const ValueKey('hint')), findsNothing);
      await tapKey(tester, 'D');
      await tapKey(tester, 'O');
      expect(slotText(0, 'D'), findsOneWidget);
      // too short
      await tapKey(tester, 'ok');
      expect(find.byKey(const ValueKey('start')), findsNothing);
      await tapKey(tester, 'G');
      await tapKey(tester, 'delete');
      expect(slotText(2, 'G'), findsNothing);
      await tapKey(tester, 'G');
      await tapKey(tester, 'ok');
      expect(find.byKey(const ValueKey('start')), findsOneWidget);
      expect(find.text('D'), findsNothing, reason: 'the word is hidden while the device is passed on');
      await tester.tap(find.byKey(const ValueKey('start')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const ValueKey('hint')), findsOneWidget);
      await tapKey(tester, 'D');
      await tapKey(tester, 'O');
      await tapKey(tester, 'G');
      expect(find.text('win'), findsOneWidget);
      expect(find.byKey(const ValueKey('next_round')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('next_round')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const ValueKey('prompt')), findsOneWidget);
      expect(find.byKey(const ValueKey('key-ok')), findsOneWidget);
      expect(c.wins, 0, reason: 'only the one-player game counts in the statistics');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a lost round gives the point to the one who typed the word', (tester) async {
      final c = makeController();
      await pumpGame(tester, c, PlayMode.duel);
      for (final l in 'CAT'.split('')) {
        await tapKey(tester, l);
      }
      await tapKey(tester, 'ok');
      await tester.tap(find.byKey(const ValueKey('start')));
      await tester.pump(const Duration(milliseconds: 100));
      for (final l in 'ZXQJVKW'.split('')) {
        await tapKey(tester, l);
      }
      expect(find.text('lose'), findsOneWidget);
      expect(find.text('word_was'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('the screens', () {
    testWidgets('choose a topic and start a game from the home screen', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await setView(tester, const Size(1000, 600));
      final c = makeController();
      await tester.pumpWidget(MaterialApp(home: HomeScreen(controller: c)));
      await tester.pump(const Duration(milliseconds: 100));
      for (final cat in WordBank.categories) {
        expect(find.byKey(ValueKey('cat-$cat')), findsOneWidget);
      }
      await tester.tap(find.byKey(const ValueKey('cat-food')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(c.category, 'food');
      await tester.tap(find.byKey(const ValueKey('solo')));
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byKey(const ValueKey('key-A')), findsOneWidget);
      expect(find.byKey(const ValueKey('scene')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the two-player button and the settings open', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await setView(tester, const Size(1000, 600));
      final c = makeController();
      await tester.pumpWidget(MaterialApp(home: HomeScreen(controller: c)));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byKey(const ValueKey('duel')));
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byKey(const ValueKey('prompt')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('back')));
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byKey(const ValueKey('settings')));
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('how_title'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the game fits many screen sizes with every alphabet', (tester) async {
      SharedPreferences.setMockInitialValues({});
      const sizes = [
        Size(800, 480),
        Size(1280, 720),
        Size(1920, 1080),
        Size(1920, 1200),
        Size(600, 900),
        Size(360, 640),
      ];
      for (final lang in AppConfig.languages.keys) {
        final bank = bankFor(lang);
        final c = makeController(bank: bank);
        for (final size in sizes) {
          for (final mode in PlayMode.values) {
            await setView(tester, size);
            await tester.pumpWidget(MaterialApp(
              key: UniqueKey(),
              home: GameScreen(controller: c, mode: mode, random: Random(4)),
            ));
            await tester.pump(const Duration(milliseconds: 100));
            expect(tester.takeException(), isNull, reason: '$lang $mode $size');
            expect(find.byKey(ValueKey('key-${bank.alphabet[0]}')), findsOneWidget);
            // a long word in the boxes
            if (mode == PlayMode.duel) {
              for (var i = 0; i < maxSecret; i++) {
                await tester.tap(find.byKey(ValueKey('key-${bank.alphabet[i % bank.alphabet.length]}')));
                await tester.pump(const Duration(milliseconds: 20));
              }
              expect(tester.takeException(), isNull, reason: '$lang $size long word');
            }
            await tester.pumpWidget(const SizedBox());
          }
        }
      }
    });

    testWidgets('the home screen fits too', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final c = makeController();
      c.recordResult(won: true);
      for (final size in const [Size(800, 480), Size(1920, 1080), Size(360, 640), Size(600, 900)]) {
        await setView(tester, size);
        await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: HomeScreen(controller: c)));
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull, reason: '$size');
        expect(find.byKey(const ValueKey('solo')), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      }
    });
  });
}
