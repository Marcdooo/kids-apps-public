import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tinytransit/core/app_controller.dart';
import 'package:tinytransit/core/settings_store.dart';
import 'package:tinytransit/core/strings.dart';
import 'package:tinytransit/game/demo.dart';
import 'package:tinytransit/game/sim.dart';
import 'package:tinytransit/ui/board_painter.dart';
import 'package:tinytransit/ui/game_screen.dart';
import 'package:tinytransit/ui/home_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  AppController controller() =>
      AppController(store: SettingsStore.memory(), strings: Strings.empty());

  Widget app(Widget home) => MaterialApp(home: home);

  /// Two stations far apart on an otherwise empty map.
  Sim twoStations() {
    final sim = Sim(random: Random(1));
    sim.clearBoard();
    sim.addStationAt(400, 450, Shape.circle);
    sim.addStationAt(1200, 450, Shape.square);
    return sim;
  }

  Offset screenOf(WidgetTester tester, Station s) {
    final board = find.byKey(const ValueKey('board'));
    final view = BoardView(tester.getSize(board));
    return tester.getTopLeft(board) + view.toScreen(s.x, s.y);
  }

  group('home', () {
    testWidgets('shows the title, the play button and the best score', (tester) async {
      final c = controller();
      await c.finishGame(12);
      await tester.pumpWidget(app(HomeScreen(controller: c)));
      await tester.pump();
      expect(find.text('app_title'), findsOneWidget);
      expect(find.byKey(const ValueKey('card-play')), findsOneWidget);
      expect(find.text('best_score'), findsOneWidget);
      expect(find.byKey(const ValueKey('btn-settings')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('play opens a game with an empty map hint', (tester) async {
      await tester.pumpWidget(app(HomeScreen(controller: controller())));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('card-play')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const ValueKey('board')), findsOneWidget);
      expect(find.byKey(const ValueKey('hint')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('game', () {
    Future<void> open(WidgetTester tester, Sim sim, {bool paused = false}) async {
      await tester.pumpWidget(app(GameScreen(
        controller: controller(),
        sim: sim,
        startPaused: paused,
      )));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
    }

    testWidgets('dragging from one station to another draws a line', (tester) async {
      final sim = twoStations();
      await open(tester, sim);
      final a = screenOf(tester, sim.stations[0]);
      final b = screenOf(tester, sim.stations[1]);
      await tester.dragFrom(a, b - a);
      await tester.pump(const Duration(milliseconds: 50));
      expect(sim.lines, hasLength(1));
      expect(sim.lines.first.stops, [sim.stations[0].id, sim.stations[1].id]);
      expect(find.byKey(const ValueKey('hint')), findsNothing);
    });

    testWidgets('tapping two stations draws a line too', (tester) async {
      final sim = twoStations();
      await open(tester, sim);
      await tester.tapAt(screenOf(tester, sim.stations[0]));
      await tester.pump(const Duration(milliseconds: 50));
      expect(sim.lines, isEmpty);
      await tester.tapAt(screenOf(tester, sim.stations[1]));
      await tester.pump(const Duration(milliseconds: 50));
      expect(sim.lines, hasLength(1));
    });

    testWidgets('a tap on empty ground does nothing', (tester) async {
      final sim = twoStations();
      await open(tester, sim);
      await tester.tapAt(screenOf(tester, sim.stations[0]) + const Offset(0, 150));
      await tester.pump(const Duration(milliseconds: 50));
      expect(sim.lines, isEmpty);
    });

    testWidgets('the remote can pick two stations with the arrows and Select', (tester) async {
      final sim = twoStations();
      await open(tester, sim);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await tester.pump(const Duration(milliseconds: 50));
      expect(sim.lines, hasLength(1));
      expect(sim.lines.first.stops, hasLength(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('pause opens a menu and resume closes it', (tester) async {
      await open(tester, twoStations());
      expect(find.byKey(const ValueKey('panel-pause')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('btn-pause')));
      await tester.pump();
      expect(find.byKey(const ValueKey('panel-pause')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('btn-resume')));
      await tester.pump();
      expect(find.byKey(const ValueKey('panel-pause')), findsNothing);
    });

    testWidgets('the Menu key pauses', (tester) async {
      await open(tester, twoStations());
      await tester.sendKeyEvent(LogicalKeyboardKey.contextMenu);
      await tester.pump();
      expect(find.byKey(const ValueKey('panel-pause')), findsOneWidget);
    });

    testWidgets('time stands still while paused', (tester) async {
      final sim = demoSim(3);
      await open(tester, sim, paused: true);
      final before = sim.time;
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(sim.time, before);
    });

    testWidgets('the pause menu can remove a line', (tester) async {
      final sim = demoSim(0);
      await open(tester, sim, paused: true);
      final before = sim.lines.length;
      expect(before, greaterThan(0));
      await tester.tap(find.byKey(const ValueKey('btn-remove-0')));
      await tester.pump();
      expect(sim.lines.length, before - 1);
    });

    testWidgets('the weekly reward is chosen from two cards', (tester) async {
      final sim = demoSim(1)..choices = [Upgrade.train, Upgrade.seats];
      await open(tester, sim);
      expect(find.byKey(const ValueKey('panel-upgrade')), findsOneWidget);
      final seatsBefore = sim.seats;
      await tester.tap(find.byKey(const ValueKey('upgrade-1')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(sim.choices, isNull);
      expect(sim.seats, greaterThan(seatsBefore));
      expect(find.byKey(const ValueKey('panel-upgrade')), findsNothing);
    });

    testWidgets('game over shows the score and Play again starts a new map', (tester) async {
      final c = controller();
      final sim = demoSim(2)
        ..over = true
        ..delivered = 5;
      await tester.pumpWidget(app(GameScreen(controller: c, sim: sim)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byKey(const ValueKey('panel-over')), findsOneWidget);
      expect(c.best, 5);
      expect(c.games, 1);
      expect(find.text('new_best'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('btn-again')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const ValueKey('panel-over')), findsNothing);
      expect(find.byKey(const ValueKey('board')), findsOneWidget);
      expect(c.games, 1);
    });

    testWidgets('a game left to run for a while stays healthy', (tester) async {
      final sim = Sim(random: Random(5));
      await open(tester, sim);
      // one frame moves the game by at most 0.1 s, however long it took
      for (var i = 0; i < 100; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.takeException(), isNull);
      expect(sim.time, greaterThan(8));
    });
  });
}
