import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:crazyeights/core/app_controller.dart';
import 'package:crazyeights/core/settings_store.dart';
import 'package:crazyeights/core/strings.dart';
import 'package:crazyeights/game/crazy.dart';
import 'package:crazyeights/ui/board_view.dart';
import 'package:crazyeights/ui/game_screen.dart';
import 'package:crazyeights/ui/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The card of [suit] (0 spades, 1 hearts, 2 diamonds, 3 clubs) and [rank] (1 ace .. 13 king).
int c(int suit, int rank) => suit * 13 + rank - 1;

/// A game in a known state. The stock is made of every card that is not used elsewhere.
Crazy table({
  required List<int> mine,
  required List<int> theirs,
  required int up,
  int? suit,
  int turn = 0,
  Rules rules = Rules.classic,
  List<int> scores = const [0, 0],
  int handNo = 0,
  int stockSize = 100,
  int passes = 0,
}) {
  final used = {...mine, ...theirs, up};
  final rest = [for (var i = 0; i < 52; i++) if (!used.contains(i)) i];
  return Crazy.custom(
    rules: rules,
    hands: [mine, theirs],
    stock: rest.sublist(0, min(stockSize, rest.length)),
    discards: [up],
    suit: suit,
    scores: scores,
    handNo: handNo,
    turn: turn,
    passes: passes,
  );
}

/// Plays a whole hand with the computer on both seats.
int playHand(Crazy g) {
  var n = 0;
  while (!g.handOver && n < 1000) {
    final what = g.aiStep(g.turn);
    expect(what, isNotEmpty, reason: 'the computer made no move');
    n++;
  }
  return n;
}

int totalCards(Crazy g) =>
    g.stock.length + g.discards.length + g.hands.fold(0, (a, h) => a + h.length);

void main() {
  group('cards', () {
    test('suit, rank and points', () {
      expect(suitOf(c(2, 5)), 2);
      expect(rankOf(c(2, 5)), 5);
      expect(isEight(c(3, 8)), isTrue);
      expect(isEight(c(3, 9)), isFalse);
      expect(valueOf(c(0, 8)), 50);
      expect(valueOf(c(1, 1)), 1);
      expect(valueOf(c(1, 7)), 7);
      expect(valueOf(c(1, 10)), 10);
      expect(valueOf(c(1, 11)), 10);
      expect(valueOf(c(1, 13)), 10);
    });

    test('the game lengths', () {
      expect(Rules.quick.limit, 50);
      expect(Rules.classic.limit, 100);
      expect(Rules.long.limit, 150);
    });
  });

  group('dealing', () {
    test('seven cards each, one on the pile, never an eight first', () {
      for (var seed = 0; seed < 60; seed++) {
        final g = Crazy.start(Rules.classic, Random(seed));
        expect(g.hands[0].length, 7);
        expect(g.hands[1].length, 7);
        expect(g.discards.length, 1);
        expect(isEight(g.top), isFalse, reason: 'seed $seed');
        expect(g.suit, suitOf(g.top));
        expect(totalCards(g), 52);
        expect({...g.hands[0], ...g.hands[1], ...g.stock, ...g.discards}.length, 52);
        expect(g.turn, 0);
        expect(g.phase, Phase.play);
      }
    });

    test('the other player starts the odd hands', () {
      expect(Crazy.start(Rules.quick, Random(1), handNo: 1).turn, 1);
      expect(Crazy.start(Rules.quick, Random(1), handNo: 2).turn, 0);
    });
  });

  group('playing', () {
    test('a card must match the suit or the number, an eight always fits', () {
      final g = table(
          mine: [c(0, 5), c(1, 6), c(2, 9), c(3, 8), c(3, 2)],
          theirs: [c(1, 1)],
          up: c(0, 9),
          suit: 0);
      expect(g.canPlay(c(0, 5)), isTrue); // same suit
      expect(g.canPlay(c(2, 9)), isTrue); // same number
      expect(g.canPlay(c(3, 8)), isTrue); // eight
      expect(g.canPlay(c(1, 6)), isFalse);
      expect(g.canPlay(c(3, 2)), isFalse);
      expect(g.playable(0).toSet(), {c(0, 5), c(2, 9), c(3, 8)});
    });

    test('playing a card puts it on the pile and passes the turn', () {
      final g = table(mine: [c(0, 5), c(1, 6)], theirs: [c(1, 1), c(2, 2)], up: c(0, 9));
      expect(g.play(0, c(0, 5)), isTrue);
      expect(g.top, c(0, 5));
      expect(g.hands[0], [c(1, 6)]);
      expect(g.turn, 1);
      expect(g.suit, 0);
    });

    test('a card that does not fit, a card you do not hold and the wrong turn are refused', () {
      final g = table(mine: [c(1, 6), c(0, 2)], theirs: [c(1, 1), c(2, 2)], up: c(0, 9));
      expect(g.play(0, c(1, 6)), isFalse);
      expect(g.play(0, c(0, 3)), isFalse);
      expect(g.play(1, c(2, 2)), isFalse);
      expect(g.top, c(0, 9));
      expect(g.turn, 0);
    });

    test('an eight names the next suit', () {
      final g = table(mine: [c(3, 8), c(1, 6)], theirs: [c(2, 1), c(1, 2)], up: c(0, 9));
      expect(g.play(0, c(3, 8), nameSuit: 2), isTrue);
      expect(g.suit, 2);
      expect(g.canPlay(c(2, 12)), isTrue);
      expect(g.canPlay(c(0, 12)), isFalse);
      expect(g.canPlay(c(1, 8)), isTrue);
    });

    test('an eight without a named suit takes the best suit of the rest of the hand', () {
      final g = table(
          mine: [c(3, 8), c(1, 6), c(1, 3), c(2, 4)], theirs: [c(2, 1), c(1, 2)], up: c(0, 9));
      g.play(0, c(3, 8));
      expect(g.suit, 1);
    });

    test('the number of the top card counts, not the named suit', () {
      final g = table(mine: [c(3, 8), c(1, 6)], theirs: [c(0, 6), c(1, 2)], up: c(0, 9));
      g.play(0, c(3, 8), nameSuit: 2);
      // seat 1 holds a six of spades: the suit is diamonds and the top card is an eight
      expect(g.canPlay(c(0, 6)), isFalse);
      expect(g.canPlay(c(2, 6)), isTrue);
      expect(g.canPlay(c(1, 8)), isTrue);
    });
  });

  group('drawing and passing', () {
    test('you may only draw when nothing can be played', () {
      final g = table(mine: [c(0, 5), c(1, 6)], theirs: [c(1, 1), c(2, 2)], up: c(0, 9));
      expect(g.mustDraw(0), isFalse);
      expect(g.draw(0), isFalse);
      expect(g.hands[0].length, 2);
    });

    test('you draw one card at a time until you can play', () {
      final g = table(
          mine: [c(1, 6), c(1, 4)],
          theirs: [c(1, 1), c(2, 2)],
          up: c(0, 9),
          stockSize: 0);
      g.stock.addAll([c(0, 3), c(1, 12), c(2, 13)]); // the last card is drawn first
      expect(g.mustDraw(0), isTrue);
      expect(g.draw(0), isTrue);
      expect(g.hands[0], contains(c(2, 13)));
      expect(g.lastDrawn, c(2, 13));
      expect(g.turn, 0);
      expect(g.mustDraw(0), isTrue);
      expect(g.draw(0), isTrue);
      expect(g.mustDraw(0), isTrue);
      expect(g.draw(0), isTrue);
      expect(g.hands[0].length, 5);
      expect(g.mustDraw(0), isFalse);
      expect(g.playable(0), [c(0, 3)]);
      expect(g.turn, 0);
    });

    test('the discard pile is shuffled back when the stock runs out', () {
      final g = Crazy.custom(
        rules: Rules.classic,
        hands: [
          [c(1, 6)],
          [c(1, 1), c(2, 2)]
        ],
        stock: [],
        discards: [c(0, 2), c(0, 3), c(0, 4), c(0, 9)],
        random: Random(1),
      );
      expect(g.canDraw, isTrue);
      expect(g.mustDraw(0), isTrue);
      expect(g.draw(0), isTrue);
      expect(g.discards, [c(0, 9)]);
      expect(g.stock.length, 2);
      expect(g.hands[0].length, 2);
      expect(totalCards(g), 7);
    });

    test('passing is only allowed with an empty stock and nothing to play', () {
      final g = Crazy.custom(
        rules: Rules.classic,
        hands: [
          [c(1, 6)],
          [c(1, 1), c(2, 2)]
        ],
        stock: [],
        discards: [c(0, 9)],
      );
      expect(g.canDraw, isFalse);
      expect(g.mustDraw(0), isFalse);
      expect(g.mustPass(0), isTrue);
      expect(g.draw(0), isFalse);
      expect(g.pass(0), isTrue);
      expect(g.turn, 1);
      expect(g.passes, 1);
      final h = table(mine: [c(0, 5)], theirs: [c(1, 1)], up: c(0, 9));
      expect(h.pass(0), isFalse);
    });

    test('a card played clears the passes', () {
      final g = Crazy.custom(
        rules: Rules.classic,
        hands: [
          [c(1, 6), c(0, 5)],
          [c(1, 1), c(2, 2)]
        ],
        stock: [],
        discards: [c(0, 9)],
        turn: 1,
      );
      expect(g.pass(1), isTrue);
      expect(g.passes, 1);
      expect(g.play(0, c(0, 5)), isTrue);
      expect(g.passes, 0);
    });
  });

  group('the end of a hand', () {
    test('the first player with no cards wins the points of the other hand', () {
      final g = table(
          mine: [c(0, 5)],
          theirs: [c(3, 8), c(1, 13), c(2, 1), c(2, 4)],
          up: c(0, 9),
          scores: [7, 3]);
      expect(g.play(0, c(0, 5)), isTrue);
      expect(g.phase, Phase.handEnd);
      expect(g.handOver, isTrue);
      expect(g.result!.winner, 0);
      expect(g.result!.points, 50 + 10 + 1 + 4);
      expect(g.result!.left[1], 65);
      expect(g.scores, [72, 3]);
      expect(g.turn, 0);
    });

    test('the computer wins a hand too', () {
      final g = table(
          mine: [c(3, 13), c(2, 2)], theirs: [c(0, 5)], up: c(0, 9), turn: 1, scores: [0, 90]);
      expect(g.play(1, c(0, 5)), isTrue);
      expect(g.result!.winner, 1);
      expect(g.result!.points, 12);
      expect(g.scores, [0, 102]);
      expect(g.phase, Phase.gameEnd);
    });

    test('reaching the limit ends the game, falling short goes on', () {
      for (final mode in Rules.plain) {
        final a = table(
            mine: [c(0, 5)], theirs: [c(1, 13)], up: c(0, 9), rules: mode, scores: [mode.limit - 10, 0]);
        a.play(0, c(0, 5));
        expect(a.phase, Phase.gameEnd, reason: mode.id);
        final b = table(
            mine: [c(0, 5)], theirs: [c(1, 13)], up: c(0, 9), rules: mode, scores: [mode.limit - 11, 0]);
        b.play(0, c(0, 5));
        expect(b.phase, Phase.handEnd, reason: mode.id);
      }
    });

    test('nothing can be played after the hand is over', () {
      final g = table(mine: [c(0, 5)], theirs: [c(1, 13), c(2, 6)], up: c(0, 9));
      g.play(0, c(0, 5));
      expect(g.play(1, c(2, 6)), isFalse);
      expect(g.draw(1), isFalse);
      expect(g.pass(1), isFalse);
      expect(g.aiStep(1), '');
    });

    test('two passes in a row block the hand and the lower hand wins the difference', () {
      final g = Crazy.custom(
        rules: Rules.classic,
        hands: [
          [c(1, 6), c(1, 2)],
          [c(1, 1), c(2, 11), c(2, 2)]
        ],
        stock: [],
        discards: [c(0, 9)],
      );
      expect(g.pass(0), isTrue);
      expect(g.phase, Phase.play);
      expect(g.pass(1), isTrue);
      expect(g.phase, Phase.handEnd);
      expect(g.result!.blocked, isTrue);
      expect(g.result!.winner, 0);
      expect(g.result!.left[0], 8);
      expect(g.result!.left[1], 13);
      expect(g.result!.points, 5);
      expect(g.scores, [5, 0]);
    });

    test('a blocked hand with equal hands is a draw', () {
      final g = Crazy.custom(
        rules: Rules.classic,
        hands: [
          [c(1, 6)],
          [c(2, 6)]
        ],
        stock: [],
        discards: [c(0, 9)],
      );
      g.pass(0);
      g.pass(1);
      expect(g.result!.draw, isTrue);
      expect(g.scores, [0, 0]);
      expect(g.phase, Phase.handEnd);
      expect(g.nextHand(), isTrue);
    });

    test('the next hand is dealt after a hand', () {
      final g = Crazy.start(Rules.long, Random(4));
      expect(g.nextHand(), isFalse);
      g.hands[0].clear();
      g.hands[0].add(c(0, 5));
      g.discards
        ..clear()
        ..add(c(0, 9));
      g.suit = 0;
      g.stock.removeWhere((x) => x == c(0, 5) || x == c(0, 9));
      g.hands[1].removeWhere((x) => x == c(0, 5) || x == c(0, 9));
      g.hands[1].add(c(1, 13));
      expect(g.play(0, c(0, 5)), isTrue);
      expect(g.nextHand(), isTrue);
      expect(g.handNo, 1);
      expect(g.phase, Phase.play);
      expect(g.hands[0].length, 7);
      expect(g.hands[1].length, 7);
      expect(g.turn, 1);
      expect(g.result, isNull);
      expect(g.scores[0] > 0, isTrue);
    });
  });

  group('the computer', () {
    test('it plays the card with most points it can get rid of, keeping eights back', () {
      final g = table(
          mine: [c(1, 5)],
          theirs: [c(3, 8), c(0, 2), c(0, 13), c(1, 3)],
          up: c(0, 9),
          turn: 1);
      expect(g.aiStep(1), 'play');
      expect(g.top, c(0, 13));
      expect(isEight(g.top), isFalse);
    });

    test('it plays an eight when nothing else fits and names a suit it holds', () {
      final g = table(
          mine: [c(1, 5)],
          theirs: [c(3, 8), c(2, 2), c(2, 7), c(1, 3)],
          up: c(0, 9),
          turn: 1);
      expect(g.aiStep(1), 'play');
      expect(g.top, c(3, 8));
      expect(g.suit, 2);
    });

    test('it plays its last card at once', () {
      final g = table(mine: [c(1, 5), c(1, 6)], theirs: [c(3, 8)], up: c(0, 9), turn: 1);
      expect(g.aiStep(1), 'play');
      expect(g.phase, Phase.handEnd);
      expect(g.result!.winner, 1);
    });

    test('it draws when nothing fits and passes when it cannot draw', () {
      final g = table(
          mine: [c(1, 5), c(1, 6)], theirs: [c(1, 1), c(2, 2)], up: c(0, 9), turn: 1);
      g.stock
        ..clear()
        ..add(c(3, 4));
      expect(g.aiStep(1), 'draw');
      expect(g.hands[1].length, 3);
      expect(g.turn, 1);
      expect(g.aiStep(1), 'pass');
      expect(g.turn, 0);
      expect(g.aiStep(1), '');
    });

    test('it only makes legal moves and every hand ends', () {
      for (var seed = 0; seed < 25; seed++) {
        final g = Crazy.start(Rules.classic, Random(seed));
        var hands = 0;
        while (g.phase != Phase.gameEnd && hands < 60) {
          final n = playHand(g);
          expect(n < 1000, isTrue, reason: 'seed $seed never ended');
          expect(totalCards(g), 52, reason: 'seed $seed');
          if (g.phase == Phase.handEnd) g.nextHand();
          hands++;
        }
        expect(g.phase, Phase.gameEnd, reason: 'seed $seed');
        expect(g.scores.any((s) => s >= 100), isTrue);
      }
    });

    test('hints name a legal move', () {
      for (var seed = 0; seed < 20; seed++) {
        final g = Crazy.start(Rules.quick, Random(seed));
        final h = g.hint()!;
        if (h.kind == 'card') {
          expect(g.canPlay(h.card!), isTrue);
          expect(g.hands[0], contains(h.card));
          expect(h.suit != null, isEight(h.card!));
        } else {
          expect(h.kind, 'stock');
          expect(g.mustDraw(0), isTrue);
        }
      }
      final g = Crazy.start(Rules.quick, Random(1));
      g.turn = 1;
      expect(g.hint(), isNull);
    });
  });

  group('saving', () {
    test('a game in progress comes back as it was', () {
      final g = Crazy.start(Rules.long, Random(7), handNo: 2, scores: [40, 61]);
      g.aiStep(0);
      g.aiStep(1);
      final text = g.encode();
      final h = Crazy.decode(text)!;
      expect(h.rules.encode(), Rules.long.encode());
      expect(h.handNo, 2);
      expect(h.scores, [40, 61]);
      expect(h.phase, Phase.play);
      expect(h.turn, g.turn);
      expect(h.suit, g.suit);
      expect(h.hands[0].toSet(), g.hands[0].toSet());
      expect(h.hands[1].toSet(), g.hands[1].toSet());
      expect(h.stock, g.stock);
      expect(h.discards, g.discards);
      expect(h.encode().split(';').length, 13);
    });

    test('a named suit is remembered', () {
      final g = table(mine: [c(3, 8), c(1, 6)], theirs: [c(2, 1), c(1, 2)], up: c(0, 9));
      g.play(0, c(3, 8), nameSuit: 2);
      expect(Crazy.decode(g.encode())!.suit, 2);
    });

    test('a finished hand goes on with the next one', () {
      final g = table(mine: [c(0, 5)], theirs: [c(1, 13), c(2, 6)], up: c(0, 9), scores: [5, 6]);
      g.play(0, c(0, 5));
      final h = Crazy.decode(g.encode())!;
      expect(h.phase, Phase.play);
      expect(h.handNo, g.handNo + 1);
      expect(h.scores, g.scores);
      expect(h.hands[0].length, 7);
    });

    test('bad text is refused', () {
      expect(Crazy.decode(null), isNull);
      expect(Crazy.decode(''), isNull);
      expect(Crazy.decode('nonsense'), isNull);
      final good = Crazy.start(Rules.classic, Random(2)).encode();
      expect(Crazy.decode(good), isNotNull);
      expect(Crazy.decode(good.replaceFirst('classic,100', 'classic,x')), isNull);
      expect(Crazy.decode(good.substring(0, good.length - 5)), isNull);
      final parts = good.split(';');
      parts[5] = '9';
      expect(Crazy.decode(parts.join(';')), isNull);
      final dup = good.split(';');
      dup[8] = '${dup[8]},${dup[9]}';
      expect(Crazy.decode(dup.join(';')), isNull);
    });

    test('a finished game is not restored', () {
      final g = Crazy.start(Rules.quick, Random(5));
      final parts = g.encode().split(';');
      parts[2] = 'gameEnd';
      expect(Crazy.decode(parts.join(';')), isNull);
    });
  });

  group('table layout', () {
    test('everything fits on the table at different sizes', () {
      for (final size in const [Size(700, 420), Size(1000, 560), Size(1280, 720), Size(1920, 1080)]) {
        for (final seed in [1, 2, 3, 4, 5]) {
          final g = Crazy.start(Rules.classic, Random(seed));
          for (var i = 0; i < 6; i++) {
            g.hands[0].add(g.stock.removeLast()); // a long hand
          }
          final lay = BoardLayout(size, g);
          final all = Offset.zero & size;
          for (var i = 0; i < g.hands[0].length; i++) {
            final r = lay.handRect(i);
            expect(all.contains(r.topLeft) && all.contains(r.bottomRight), isTrue,
                reason: '$size seed $seed hand $i');
          }
          for (final r in [lay.stockRect, lay.discardRect, lay.label(1)]) {
            expect(r.left >= 0 && r.right <= size.width && r.top >= 0 && r.bottom <= size.height,
                isTrue, reason: '$size seed $seed $r');
          }
          for (final r in lay.oppRects(1, false) + lay.oppRects(1, true)) {
            expect(r.left >= 0 && r.right <= size.width, isTrue, reason: '$size seed $seed opp $r');
          }
          // each card of your hand can be tapped, and so can the stock
          for (var i = 0; i < g.hands[0].length; i++) {
            final r = lay.handRect(i);
            expect(lay.spotAt(Offset(r.left + lay.cw * 0.1, r.center.dy)), Spot('hand', i),
                reason: '$size seed $seed tap $i');
          }
          expect(lay.spotAt(lay.stockRect.center), const Spot('stock'));
          expect(lay.spotAt(const Offset(2, 2)), isNull);
        }
      }
    });
  });

  group('screens', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    Future<AppController> makeController(WidgetTester tester) async {
      final strings = (await tester.runAsync(() => Strings.load('en')))!;
      return AppController(store: SettingsStore.memory(), strings: strings);
    }

    void bigSize(WidgetTester tester) {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    }

    Finder paintFinder() =>
        find.byWidgetPredicate((w) => w is CustomPaint && w.painter is BoardPainter);

    BoardPainter painterOf(WidgetTester tester) =>
        tester.widget<CustomPaint>(paintFinder()).painter! as BoardPainter;

    Widget game(AppController ctl, Crazy g, {bool autoPlay = true}) => MaterialApp(
        home: GameScreen(
            key: UniqueKey(), controller: ctl, rules: g.rules, game: g, autoPlay: autoPlay));

    /// A point on card number [i] of the hand, in screen coordinates.
    Offset onCard(WidgetTester tester, Crazy g, int i) {
      final box = tester.getRect(paintFinder());
      final lay = BoardLayout(box.size, g);
      final r = lay.handRect(i);
      return box.topLeft + Offset(r.left + lay.cw * 0.2, r.center.dy);
    }

    Offset onStock(WidgetTester tester, Crazy g) {
      final box = tester.getRect(paintFinder());
      final lay = BoardLayout(box.size, g);
      return box.topLeft + lay.stockRect.center;
    }

    Future<void> wait(WidgetTester tester, int ms) async {
      await tester.pump(Duration(milliseconds: ms));
    }

    /// Seat 0 holds a five of spades (plays), a six of hearts (does not), an eight of clubs.
    Crazy playTable({int turn = 0, List<int> scores = const [0, 0], Rules rules = Rules.classic}) =>
        table(
            mine: [c(0, 5), c(1, 6), c(3, 8)],
            theirs: [c(1, 1), c(2, 2), c(2, 3)],
            up: c(0, 9),
            turn: turn,
            scores: scores,
            rules: rules);

    testWidgets('the start screen offers the tour and a free table', (tester) async {
      bigSize(tester);
      final controller = await makeController(tester);
      await tester.pumpWidget(MaterialApp(home: HomeScreen(controller: controller)));
      await wait(tester, 100);
      expect(find.text('Tour'), findsOneWidget);
      expect(find.text('0 of 24 tables · 0 stars'), findsOneWidget);
      expect(find.text('Your table'), findsOneWidget);
      expect(find.text('Continue'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a saved game can be continued', (tester) async {
      bigSize(tester);
      final controller = await makeController(tester);
      final g = Crazy.start(Rules.long, Random(3), handNo: 2, scores: [30, 41]);
      await controller.saveGame(g.encode());
      await tester.pumpWidget(MaterialApp(home: HomeScreen(controller: controller)));
      await wait(tester, 100);
      expect(find.text('Continue'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('tapping a card that fits plays it', (tester) async {
      bigSize(tester);
      final controller = await makeController(tester);
      final g = playTable();
      await tester.pumpWidget(game(controller, g, autoPlay: false));
      await wait(tester, 100);
      expect(find.text('Play a card that matches the suit or the number.'), findsOneWidget);
      final i = g.hands[0].indexOf(c(0, 5));
      await tester.tapAt(onCard(tester, g, i));
      await wait(tester, 100);
      expect(g.top, c(0, 5));
      expect(g.hands[0].length, 2);
      expect(g.turn, 1);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('tapping a card that does not fit does nothing', (tester) async {
      bigSize(tester);
      final controller = await makeController(tester);
      final g = playTable();
      await tester.pumpWidget(game(controller, g, autoPlay: false));
      await wait(tester, 100);
      final i = g.hands[0].indexOf(c(1, 6));
      await tester.tapAt(onCard(tester, g, i));
      await wait(tester, 100);
      expect(g.hands[0].length, 3);
      expect(g.turn, 0);
      expect(find.text('That card does not match the suit or the number.'), findsOneWidget);
      await wait(tester, 3000);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('an eight opens the suit chooser', (tester) async {
      bigSize(tester);
      final controller = await makeController(tester);
      final g = playTable();
      await tester.pumpWidget(game(controller, g, autoPlay: false));
      await wait(tester, 100);
      final i = g.hands[0].indexOf(c(3, 8));
      await tester.tapAt(onCard(tester, g, i));
      await wait(tester, 100);
      expect(find.text('Choose the next suit'), findsOneWidget);
      expect(g.hands[0].length, 3);
      await tester.tap(find.byKey(const ValueKey('suit-2')));
      await wait(tester, 100);
      expect(find.text('Choose the next suit'), findsNothing);
      expect(g.top, c(3, 8));
      expect(g.suit, 2);
      expect(g.turn, 1);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the suit chooser can be cancelled', (tester) async {
      bigSize(tester);
      final controller = await makeController(tester);
      final g = playTable();
      await tester.pumpWidget(game(controller, g, autoPlay: false));
      await wait(tester, 100);
      await tester.tapAt(onCard(tester, g, g.hands[0].indexOf(c(3, 8))));
      await wait(tester, 100);
      await tester.tap(find.byKey(const ValueKey('suit-cancel')));
      await wait(tester, 100);
      expect(find.text('Choose the next suit'), findsNothing);
      expect(g.hands[0].length, 3);
      expect(g.turn, 0);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('tapping the stock draws when nothing fits', (tester) async {
      bigSize(tester);
      final controller = await makeController(tester);
      final g = table(
          mine: [c(1, 6), c(1, 4)], theirs: [c(1, 1), c(2, 2)], up: c(0, 9), stockSize: 0);
      g.stock.addAll([c(1, 12), c(2, 13)]);
      await tester.pumpWidget(game(controller, g, autoPlay: false));
      await wait(tester, 100);
      expect(find.text('You cannot play. Tap the stock to draw a card.'), findsOneWidget);
      await tester.tapAt(onStock(tester, g));
      await wait(tester, 100);
      expect(g.hands[0].length, 3);
      expect(g.hands[0], contains(c(2, 13)));
      expect(g.turn, 0);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('tapping the stock does nothing while a card fits', (tester) async {
      bigSize(tester);
      final controller = await makeController(tester);
      final g = playTable();
      await tester.pumpWidget(game(controller, g, autoPlay: false));
      await wait(tester, 100);
      await tester.tapAt(onStock(tester, g));
      await wait(tester, 100);
      expect(g.hands[0].length, 3);
      expect(find.text('You can play a card, so you cannot draw.'), findsOneWidget);
      await wait(tester, 3000);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('with nothing to play and an empty stock you pass by yourself', (tester) async {
      bigSize(tester);
      final controller = await makeController(tester);
      final g = table(
          mine: [c(1, 6)], theirs: [c(1, 1), c(2, 2)], up: c(0, 9), stockSize: 0);
      await tester.pumpWidget(game(controller, g));
      await wait(tester, 100);
      expect(find.text('Nothing to play and the stock is empty: you pass.'), findsOneWidget);
      await wait(tester, 1300);
      expect(g.turn, 1);
      expect(g.passes, 1);
      await wait(tester, 1000);
      // the computer cannot play either: the hand is blocked
      expect(g.handOver, isTrue);
      await wait(tester, 1500);
      await wait(tester, 400);
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.text('Next hand'));
      await wait(tester, 400);
      expect(g.handNo, 1);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the hint points at a card to play', (tester) async {
      bigSize(tester);
      final controller = await makeController(tester);
      final g = playTable();
      await tester.pumpWidget(game(controller, g, autoPlay: false));
      await wait(tester, 100);
      expect(painterOf(tester).hint, isNull);
      await tester.tap(find.text('Hint'));
      await wait(tester, 100);
      final h = painterOf(tester).hint!;
      expect(h.kind, 'card');
      expect(g.canPlay(h.card!), isTrue);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the computer plays its turn by itself', (tester) async {
      bigSize(tester);
      final controller = await makeController(tester);
      final g = table(
          mine: [c(0, 5), c(1, 6), c(3, 8)],
          theirs: [c(0, 2), c(2, 2), c(2, 3)],
          up: c(0, 9),
          turn: 1);
      await tester.pumpWidget(game(controller, g));
      await wait(tester, 100);
      expect(find.text('Bruno is thinking…'), findsOneWidget);
      expect(g.turn, 1);
      await wait(tester, 1000);
      expect(g.top, c(0, 2));
      expect(g.turn, 0);
      expect(find.text('Bruno plays a card.\nPlay a card that matches the suit or the number.'),
          findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the remote control: cursor, select and hint key', (tester) async {
      bigSize(tester);
      final controller = await makeController(tester);
      final g = playTable();
      await tester.pumpWidget(game(controller, g, autoPlay: false));
      await wait(tester, 100);
      expect(painterOf(tester).cursor, isNull);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await wait(tester, 50);
      final start = painterOf(tester).cursor!;
      expect(start.zone, 'hand');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await wait(tester, 50);
      expect(painterOf(tester).cursor, const Spot('stock'));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await wait(tester, 50);
      expect(painterOf(tester).cursor!.zone, 'hand');
      await tester.sendKeyEvent(LogicalKeyboardKey.keyH);
      await wait(tester, 50);
      expect(painterOf(tester).hint, isNotNull);
      // move to the five of spades and play it
      final target = g.hands[0].indexOf(c(0, 5));
      while (painterOf(tester).cursor!.index < target) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await wait(tester, 50);
      }
      while (painterOf(tester).cursor!.index > target) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await wait(tester, 50);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await wait(tester, 50);
      expect(g.top, c(0, 5));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the end of a game: a win is counted', (tester) async {
      bigSize(tester);
      final controller = await makeController(tester);
      final g = table(
        mine: [c(0, 5)],
        theirs: [c(1, 13), c(2, 12)],
        up: c(0, 9),
        rules: Rules.quick,
        scores: [45, 10],
      );
      await tester.pumpWidget(game(controller, g));
      await wait(tester, 100);
      await tester.tapAt(onCard(tester, g, 0));
      await wait(tester, 100);
      await wait(tester, 1500);
      await wait(tester, 400);
      expect(g.phase, Phase.gameEnd);
      expect(find.text('You win!'), findsOneWidget);
      expect(controller.wins('quick'), 1);
      expect(controller.savedGame, isNull);
      await tester.tap(find.text('Play again'));
      await wait(tester, 400);
      expect(painterOf(tester).game.phase, Phase.play);
      expect(painterOf(tester).game.scores, [0, 0]);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the end of a hand: the next hand goes on', (tester) async {
      bigSize(tester);
      final controller = await makeController(tester);
      final g = table(
        mine: [c(0, 5)],
        theirs: [c(1, 13), c(2, 12)],
        up: c(0, 9),
        scores: [5, 10],
      );
      await tester.pumpWidget(game(controller, g));
      await wait(tester, 100);
      await tester.tapAt(onCard(tester, g, 0));
      await wait(tester, 100);
      await wait(tester, 1500);
      await wait(tester, 400);
      expect(g.phase, Phase.handEnd);
      expect(find.text('Hand 1 finished'), findsOneWidget);
      await tester.tap(find.text('Next hand'));
      await wait(tester, 400);
      expect(painterOf(tester).game.handNo, 1);
      expect(painterOf(tester).game.hands[0].length, 7);
      expect(controller.wins('classic'), 0);
      await wait(tester, 4000);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the end of a game: a loss is not counted', (tester) async {
      bigSize(tester);
      final controller = await makeController(tester);
      // the computer plays its last card while it leads by a lot
      final g = table(
        mine: [c(3, 13), c(2, 12)],
        theirs: [c(0, 5)],
        up: c(0, 9),
        turn: 1,
        rules: Rules.quick,
        scores: [10, 40],
      );
      await tester.pumpWidget(game(controller, g));
      await wait(tester, 100);
      await wait(tester, 1000);
      await wait(tester, 1500);
      await wait(tester, 400);
      expect(g.phase, Phase.gameEnd);
      expect(find.text('Game over'), findsOneWidget);
      expect(controller.wins('quick'), 0);
      await tester.pumpWidget(const SizedBox());
    });
  });
}
