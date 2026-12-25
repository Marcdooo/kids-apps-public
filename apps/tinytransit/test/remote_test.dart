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

/// Every panel must work with only a remote control, and a move that cannot be made must say why.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> open(WidgetTester tester, Sim sim) async {
    await tester.pumpWidget(MaterialApp(
      home: GameScreen(
        controller: AppController(store: SettingsStore.memory(), strings: Strings.empty()),
        sim: sim,
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('the weekly reward that pops up during play can be taken with Select', (tester) async {
    final sim = demoSim(1);
    await open(tester, sim);
    sim.choices = [Upgrade.train, Upgrade.seats];
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byKey(const ValueKey('panel-upgrade')), findsOneWidget);
    await press(tester, LogicalKeyboardKey.select);
    expect(sim.choices, isNull);
    // and the board listens to the arrows again
    await press(tester, LogicalKeyboardKey.arrowRight);
    await press(tester, LogicalKeyboardKey.contextMenu);
    expect(find.byKey(const ValueKey('panel-pause')), findsOneWidget);
  });

  testWidgets('the second reward can be reached with the arrows', (tester) async {
    final sim = demoSim(1);
    await open(tester, sim);
    sim.choices = [Upgrade.train, Upgrade.seats];
    final seats = sim.seats;
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    await press(tester, LogicalKeyboardKey.arrowRight);
    await press(tester, LogicalKeyboardKey.select);
    expect(sim.choices, isNull);
    expect(sim.seats, greaterThan(seats));
  });

  testWidgets('the pause menu opened with Menu closes with Select', (tester) async {
    await open(tester, demoSim(1));
    await press(tester, LogicalKeyboardKey.contextMenu);
    expect(find.byKey(const ValueKey('panel-pause')), findsOneWidget);
    await press(tester, LogicalKeyboardKey.select);
    expect(find.byKey(const ValueKey('panel-pause')), findsNothing);
  });

  testWidgets('after a game over Select starts a new map', (tester) async {
    final sim = demoSim(2);
    await open(tester, sim);
    sim.over = true;
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byKey(const ValueKey('panel-over')), findsOneWidget);
    await press(tester, LogicalKeyboardKey.select);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(find.byKey(const ValueKey('panel-over')), findsNothing);
  });

  testWidgets('with every line in use the game says what to do', (tester) async {
    final sim = Sim(random: Random(1))..clearBoard();
    final a = sim.addStationAt(400, 300, Shape.circle);
    final b = sim.addStationAt(1200, 300, Shape.square);
    final c = sim.addStationAt(800, 700, Shape.triangle);
    sim.maxLines = 1;
    await open(tester, sim);
    final view = BoardView(tester.getSize(find.byKey(const ValueKey('board'))));
    Future<void> drag(Station from, Station to) async {
      final p = view.toScreen(from.x, from.y);
      await tester.dragFrom(p, view.toScreen(to.x, to.y) - p);
      await tester.pump(const Duration(milliseconds: 50));
    }

    await drag(a, b);
    expect(find.byKey(const ValueKey('hint')), findsNothing);
    await drag(b, a);
    expect(find.text('hint_no_line'), findsOneWidget);
    await drag(b, c);
    expect(sim.lines.single.stops, hasLength(3));
    expect(find.text('hint_no_line'), findsNothing);
  });

  testWidgets('small phone and tablet screens show every panel without errors', (tester) async {
    for (final size in const [Size(640, 360), Size(960, 540), Size(1280, 800), Size(800, 1280)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final sim = demoSim(1);
      await tester.pumpWidget(const SizedBox());
      await open(tester, sim);
      await press(tester, LogicalKeyboardKey.contextMenu);
      expect(tester.takeException(), isNull, reason: '$size');
    }
  });

  testWidgets('a random player never gets stuck or crashes the map', (tester) async {
    final random = Random(4);
    final sim = Sim(random: Random(9));
    await open(tester, sim);
    for (var i = 0; i < 1500 && !sim.over; i++) {
      final board = find.byKey(const ValueKey('board'));
      final view = BoardView(tester.getSize(board));
      final a = sim.stations[random.nextInt(sim.stations.length)];
      final b = sim.stations[random.nextInt(sim.stations.length)];
      final from = view.toScreen(a.x, a.y);
      await tester.dragFrom(from, view.toScreen(b.x, b.y) - from);
      if (sim.waitingForUpgrade) sim.chooseUpgrade(0);
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
    }
    expect(sim.time, greaterThan(30));
  });
}
