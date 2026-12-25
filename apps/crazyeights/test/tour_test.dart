import 'dart:math';

import 'package:crazyeights/core/app_controller.dart';
import 'package:crazyeights/core/settings_store.dart';
import 'package:crazyeights/core/strings.dart';
import 'package:crazyeights/game/crazy.dart';
import 'package:crazyeights/ui/board_view.dart';
import 'package:crazyeights/ui/game_screen.dart';
import 'package:crazyeights/ui/home_screen.dart';
import 'package:crazyeights/ui/setup_screen.dart';
import 'package:crazyeights/ui/tour_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

int c(int suit, int rank) => suit * 13 + rank - 1;

const all4 = Rules(
    id: 'free', limit: 100, rivals: [0, 1, 2], twos: true, queens: true, aces: true, sevens: true);
const all2 =
    Rules(id: 'free', limit: 100, rivals: [1], twos: true, queens: true, aces: true, sevens: true);

/// Nine of spades on the pile; every other card is in the stock.
Crazy table(Rules rules, List<List<int>> hands, {int turn = 0, int pending = 0, int? up}) {
  final top = up ?? c(0, 9);
  final used = {for (final h in hands) ...h, top};
  return Crazy.custom(
    rules: rules,
    hands: hands,
    stock: [for (var i = 0; i < 52; i++) if (!used.contains(i)) i],
    discards: [top],
    turn: turn,
    pending: pending,
  );
}

int cards(Crazy g) => g.stock.length + g.discards.length + g.hands.fold(0, (a, h) => a + h.length);

void main() {
  group('power cards', () {
    test('twos add up and the player without a two takes them all and loses the turn', () {
      final g = table(all4, [
        [c(0, 2), c(1, 5)],
        [c(1, 2), c(1, 6), c(2, 8)],
        [c(3, 4), c(3, 5), c(3, 8)],
        [c(2, 4), c(2, 5)],
      ]);
      expect(g.play(0, c(0, 2)), isTrue);
      expect(g.pending, 2);
      expect(g.power!.kind, 'draw');
      expect(g.playable(1), [c(1, 2)]); // not even an eight
      expect(g.aiStep(1), 'play');
      expect(g.pending, 4);
      expect(g.turn, 2);
      expect(g.playable(2), isEmpty);
      expect(g.mustPass(2), isFalse);
      expect(g.aiStep(2), 'take');
      expect(g.hands[2].length, 7);
      expect(g.pending, 0);
      expect(g.turn, 3);
      expect(cards(g), 52);
    });

    test('you may take the cards instead of adding a two', () {
      final g = table(all2, [
        [c(1, 2), c(1, 5)],
        [c(1, 6)],
      ], pending: 2, up: c(0, 2));
      expect(g.mustDraw(0), isFalse);
      expect(g.draw(0), isTrue);
      expect(g.hands[0].length, 4);
      expect(g.turn, 1);
    });

    test('taking stops when no cards are left', () {
      final g = Crazy.custom(
          rules: all2,
          hands: [
            [c(1, 5)],
            [c(1, 6)]
          ],
          stock: [c(3, 3)],
          discards: [c(0, 2)],
          pending: 4);
      expect(g.take(0), isTrue);
      expect(g.hands[0].length, 2);
      expect(g.turn, 1);
      expect(g.take(1), isFalse);
    });

    test('a queen skips the next player', () {
      final g = table(all4, [
        [c(0, 12), c(1, 5)],
        [c(1, 6)],
        [c(3, 4)],
        [c(2, 4)],
      ]);
      g.play(0, c(0, 12));
      expect(g.power!.target, 1);
      expect(g.turn, 2);
      final two = table(all2, [
        [c(0, 12), c(1, 5)],
        [c(1, 6)],
      ]);
      two.play(0, c(0, 12));
      expect(two.turn, 0);
    });

    test('an ace turns the direction around, for two players it is a skip', () {
      final g = table(all4, [
        [c(0, 1), c(1, 5)],
        [c(1, 6)],
        [c(3, 4)],
        [c(0, 4), c(2, 4)],
      ]);
      g.play(0, c(0, 1));
      expect(g.turn, 3);
      expect(g.direction, -1);
      g.play(3, c(0, 4));
      expect(g.turn, 2);
      final two = table(all2, [
        [c(0, 1), c(1, 5)],
        [c(1, 6)],
      ]);
      two.play(0, c(0, 1));
      expect(two.turn, 0);
      expect(two.direction, 1);
    });

    test('a seven swaps hands with the shortest opponent', () {
      final g = table(all4, [
        [c(0, 7), c(1, 5), c(1, 10), c(1, 11)],
        [c(1, 6), c(1, 9), c(3, 9)],
        [c(3, 4)],
        [c(2, 4), c(2, 5)],
      ]);
      g.play(0, c(0, 7));
      expect(g.hands[0], [c(3, 4)]);
      expect(g.hands[2], [c(1, 5), c(1, 10), c(1, 11)]);
      expect(g.power!.target, 2);
      expect(g.turn, 1);
    });

    test('a last card wins at once, also when it has a power', () {
      final g = table(all4, [
        [c(0, 7)],
        [c(1, 6)],
        [c(3, 4)],
        [c(2, 4)],
      ]);
      g.play(0, c(0, 7));
      expect(g.phase, Phase.handEnd);
      expect(g.result!.points, 14);
      expect(g.scores, [14, 0, 0, 0]);
    });

    test('without the rule the cards do nothing', () {
      final g = table(Rules.classic, [
        [c(0, 2), c(0, 7), c(0, 12), c(0, 1), c(0, 4)],
        [c(0, 3), c(0, 5), c(0, 6), c(0, 10), c(0, 11)],
      ]);
      for (final rank in [2, 7, 12, 1]) {
        expect(g.play(0, c(0, rank)), isTrue);
        expect(g.turn, 1);
        expect(g.pending, 0);
        expect(g.power, isNull);
        g.play(1, g.hands[1].first);
      }
    });

    test('everybody has to pass before a hand is blocked', () {
      final g = Crazy.custom(rules: all4, hands: [
        [c(1, 6)],
        [c(1, 3)],
        [c(2, 3), c(2, 1)],
        [c(2, 5)],
      ], stock: [], discards: [c(0, 9)]);
      for (var p = 0; p < 4; p++) {
        expect(g.handOver, isFalse);
        expect(g.pass(p), isTrue);
      }
      expect(g.result!.winner, 1);
      expect(g.result!.points, 3 + 1 + 2);
    });
  });

  test('the pile is shuffled back twice, then a hand comes to an end', () {
    // this deal went around for ever before there was a limit
    final g = Crazy.decode(
        't10,80,0.3.1,5,0100;1;play;0;0;1;0,0,0,74;26,30,32,49|40,41,44,47,48,51|'
        '0,1,3,4,6,9,10,11,12,13,15,17,18,23,24,25,27,28,29,31,34,35,36,37,38|'
        '2,5,8,14,16,19,21,22,39,42,43,45,50;;7,46,20,33;1;0;0')!;
    var n = 0;
    while (!g.handOver && n < 1000) {
      expect(g.aiStep(g.turn), isNotEmpty);
      n++;
    }
    expect(g.handOver, isTrue);
    expect(g.refills, kRefills);
  });

  group('the tour', () {
    test('24 tables, each a little different, and new powers stop by stop', () {
      expect(kTour.length, kStops * kTablesPerStop);
      for (var i = 0; i < kTour.length; i++) {
        expect(kTour[i].table, i + 1);
        expect(kTour[i].rivals.toSet().length, kTour[i].rivals.length);
      }
      final looks = {for (final r in kTour) r.encode().split(',').sublist(1).join(',')};
      expect(looks.length, kTour.length);
      expect(kTour.take(6).any((r) => r.queens || r.aces || r.sevens), isFalse);
      expect(kTour.take(12).any((r) => r.aces || r.sevens), isFalse);
      expect(kTour.take(18).any((r) => r.sevens), isFalse);
    });

    test('a full game ends at every table and no card is lost, also when it is saved', () {
      for (final rules in kTour) {
        for (var seed = 0; seed < 40; seed++) {
          var g = Crazy.start(rules, Random(seed));
          var hands = 0;
          while (g.phase != Phase.gameEnd) {
            var n = 0;
            while (!g.handOver) {
              expect(g.aiStep(g.turn), isNotEmpty);
              expect(cards(g), 52);
              expect(++n < 2000, isTrue, reason: '${rules.id} seed $seed never ended');
              if (n % 9 == 0 && !g.handOver) {
                final h = Crazy.decode(g.encode(), random: Random(n))!;
                expect(h.encode(), g.encode());
                g = h;
              }
            }
            expect(++hands < 200, isTrue);
            g.nextHand();
          }
        }
      }
    });

    test('stars', () {
      const four = Rules(id: 't10', limit: 80, rivals: [0, 1, 2]);
      expect(starsFor(four, [85, 39, 10, 0]), 3);
      expect(starsFor(four, [85, 40, 10, 0]), 2);
      expect(starsFor(four, [50, 81, 10, 0]), 1);
      expect(starsFor(four, [50, 81, 60, 0]), 0);
      const two = Rules(id: 't1', limit: 40);
      expect(starsFor(two, [39, 41]), 0);
    });

    test('tables open one after the other and the best stars stay', () async {
      SharedPreferences.setMockInitialValues({});
      final store = await SettingsStore.load();
      final ctl = AppController(store: store, strings: Strings.empty());
      expect(ctl.isOpen(1), isTrue);
      expect(ctl.isOpen(2), isFalse);
      await ctl.addStars(1, 0);
      expect(ctl.isOpen(2), isFalse);
      await ctl.addStars(1, 2);
      await ctl.addStars(1, 1);
      expect(ctl.isOpen(2), isTrue);
      await ctl.setFreeTable(all4);
      final again = AppController(store: await SettingsStore.load(), strings: Strings.empty());
      expect(again.stars(1), 2);
      expect(again.freeTable.encode(), all4.encode());
    });
  });

  test('four players fit on the table', () {
    for (final size in const [Size(700, 420), Size(1000, 560), Size(1280, 720), Size(1920, 1080)]) {
      final g = Crazy.start(all4, Random(3));
      for (var i = 0; i < 18; i++) {
        g.hands[1 + i % 3].add(g.stock.removeLast());
      }
      final lay = BoardLayout(size, g);
      for (var p = 1; p < 4; p++) {
        for (final r in [
          lay.face(p),
          lay.label(p),
          ...lay.oppRects(p, false),
          ...lay.oppRects(p, true)
        ]) {
          expect(lay.seat(p).inflate(1).contains(r.topLeft), isTrue, reason: '$size $p $r');
          expect(lay.seat(p).inflate(1).contains(r.bottomRight), isTrue, reason: '$size $p $r');
        }
      }
      expect(lay.stockRect.top > lay.label(1).bottom, isTrue, reason: '$size');
      expect(lay.suitRect.right < size.width, isTrue);
    }
  });

  group('screens', () {
    Future<AppController> makeController(WidgetTester tester) async {
      final strings = (await tester.runAsync(() => Strings.load('en')))!;
      return AppController(store: SettingsStore.memory(), strings: strings);
    }

    void size(WidgetTester tester) {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    }

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> key(WidgetTester tester, LogicalKeyboardKey k) async {
      await tester.sendKeyEvent(k);
      await settle(tester);
    }

    Widget game(AppController ctl, Crazy g, {bool autoPlay = false}) => MaterialApp(
        home: GameScreen(controller: ctl, rules: g.rules, game: g, autoPlay: autoPlay));

    testWidgets('the remote alone opens the tour, a table and the game', (tester) async {
      size(tester);
      final ctl = await makeController(tester);
      await tester.pumpWidget(MaterialApp(home: HomeScreen(controller: ctl)));
      await settle(tester);
      await key(tester, LogicalKeyboardKey.select);
      expect(find.byType(TourScreen), findsOneWidget);
      await key(tester, LogicalKeyboardKey.select);
      expect(find.text('Harbor · Table 1'), findsOneWidget);
      await key(tester, LogicalKeyboardKey.select);
      expect(find.byType(GameScreen), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    });

    testWidgets('the remote alone names a suit after an eight', (tester) async {
      size(tester);
      final ctl = await makeController(tester);
      final g = table(Rules.classic, [
        [c(3, 8), c(1, 6), c(1, 4)],
        [c(1, 1), c(2, 2)],
      ]);
      await tester.pumpWidget(game(ctl, g));
      await settle(tester);
      await key(tester, LogicalKeyboardKey.arrowRight); // shows the cursor
      while (g.hands[0][tester
              .widgetList<CustomPaint>(find.byType(CustomPaint))
              .map((w) => w.painter)
              .whereType<BoardPainter>()
              .first
              .cursor!
              .index] !=
          c(3, 8)) {
        await key(tester, LogicalKeyboardKey.arrowRight);
      }
      await key(tester, LogicalKeyboardKey.select);
      expect(find.text('Choose the next suit'), findsOneWidget);
      // the focus starts on hearts, the best suit; one step to the right is diamonds
      await key(tester, LogicalKeyboardKey.arrowRight);
      await key(tester, LogicalKeyboardKey.select);
      expect(find.text('Choose the next suit'), findsNothing);
      expect(g.top, c(3, 8));
      expect(g.suit, 2);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a locked table does not open', (tester) async {
      size(tester);
      final ctl = await makeController(tester);
      await tester.pumpWidget(MaterialApp(home: TourScreen(controller: ctl)));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('table-5')));
      await settle(tester);
      expect(find.text('Finish the table before this one first.'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('winning a table gives stars and leads to the next one', (tester) async {
      size(tester);
      final ctl = await makeController(tester);
      final g = Crazy.custom(
        rules: kTour[2],
        hands: [
          [c(0, 5)],
          [c(1, 13), c(2, 12)]
        ],
        stock: [c(3, 3)],
        discards: [c(0, 9)],
        scores: [45, 10],
      );
      await tester.pumpWidget(game(ctl, g, autoPlay: true));
      await settle(tester);
      await key(tester, LogicalKeyboardKey.select);
      await key(tester, LogicalKeyboardKey.select);
      expect(g.phase, Phase.gameEnd);
      await tester.pump(const Duration(milliseconds: 1500));
      await settle(tester);
      expect(find.text('You win!'), findsOneWidget);
      expect(ctl.stars(3), 3);
      await key(tester, LogicalKeyboardKey.select);
      expect(find.text('Harbor · Table 4'), findsOneWidget);
      await key(tester, LogicalKeyboardKey.select);
      expect(tester.widget<GameScreen>(find.byType(GameScreen)).rules.id, 't3');
      expect(find.text('Harbor · Table 4'), findsOneWidget); // now in the panel
      expect(find.byType(AlertDialog), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('twos: tapping the stock takes the cards', (tester) async {
      size(tester);
      final ctl = await makeController(tester);
      final g = table(all4, [
        [c(1, 6), c(1, 4)],
        [c(1, 1), c(2, 3)],
        [c(1, 3), c(2, 4)],
        [c(1, 5), c(2, 5)],
      ], pending: 4, up: c(0, 2));
      await tester.pumpWidget(game(ctl, g));
      await settle(tester);
      expect(find.text('Tap the stock to take 4 cards.'), findsOneWidget);
      await key(tester, LogicalKeyboardKey.select);
      await key(tester, LogicalKeyboardKey.select);
      expect(g.hands[0].length, 6);
      expect(g.turn, 1);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a table of your own', (tester) async {
      size(tester);
      final ctl = await makeController(tester);
      await tester.pumpWidget(MaterialApp(home: SetupScreen(controller: ctl)));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('players-4')));
      await tester.tap(find.byKey(const ValueKey('points-150')));
      await tester.tap(find.byKey(const ValueKey('cards-5')));
      await tester.tap(find.byKey(const ValueKey('power-7')));
      await tester.tap(find.byKey(const ValueKey('power-12')));
      await tester.tap(find.byKey(const ValueKey('setup-play')));
      await settle(tester);
      expect(find.text('4 players · 5 cards each · to 150 points'), findsOneWidget);
      final r = ctl.freeTable;
      expect([r.twos, r.queens, r.aces, r.sevens], [true, false, false, true]);
      await tester.tap(find.byKey(const ValueKey('table-play')));
      await settle(tester);
      expect(find.byType(GameScreen), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('every screen fits in every language on small and wide screens', (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.devicePixelRatio = 1.0;
      for (final lang in ['en', 'fr', 'de', 'es', 'it', 'pt', 'ja']) {
        final strings = (await tester.runAsync(() => Strings.load(lang)))!;
        final ctl = AppController(store: SettingsStore.memory(), strings: strings);
        for (final s in const [Size(1024, 552), Size(960, 540), Size(1280, 800)]) {
          tester.view.physicalSize = s;
          for (final w in [
            HomeScreen(controller: ctl),
            TourScreen(controller: ctl),
            SetupScreen(controller: ctl),
            GameScreen(
                controller: ctl,
                rules: kTour.last,
                game: Crazy.start(kTour.last, Random(1)),
                autoPlay: false),
          ]) {
            await tester.pumpWidget(MaterialApp(home: w));
            await tester.pump(const Duration(milliseconds: 100));
            expect(tester.takeException(), isNull, reason: '$lang $s ${w.runtimeType}');
          }
        }
      }
      await tester.pumpWidget(const SizedBox());
    });
  });
}
