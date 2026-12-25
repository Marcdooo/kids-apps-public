import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tinytransit/game/sim.dart';

/// A small board with stations at known places and nothing else.
Sim emptyBoard(List<(num, num, Shape)> places, {int seed = 1}) {
  final sim = Sim(random: Random(seed));
  sim.clearBoard();
  for (final p in places) {
    sim.addStationAt(p.$1.toDouble(), p.$2.toDouble(), p.$3);
  }
  return sim;
}

void run(Sim sim, double seconds) {
  var left = seconds;
  while (left > 0) {
    sim.step(0.1);
    left -= 0.1;
  }
}

void main() {
  group('start', () {
    test('three stations with three different shapes, no passengers', () {
      final sim = Sim(random: Random(3));
      expect(sim.stations.length, 3);
      expect(sim.stations.map((s) => s.shape).toSet().length, 3);
      expect(sim.stations.every((s) => s.waiting.isEmpty), isTrue);
      expect(sim.week, 1);
      expect(sim.delivered, 0);
      expect(sim.over, isFalse);
      expect(sim.lines, isEmpty);
    });

    test('stations are inside the frame and not on top of each other', () {
      for (var seed = 0; seed < 6; seed++) {
        final sim = Sim(random: Random(seed));
        // passengers are cleared away so the board never overflows
        for (var i = 0; i < 3600; i++) {
          sim.step(0.1);
          for (final s in sim.stations) {
            s.waiting.clear();
          }
          if (sim.waitingForUpgrade) {
            sim.chooseUpgrade(0);
          }
          if (sim.over) {
            break;
          }
        }
        expect(sim.stations.length, lessThanOrEqualTo(Rules.maxStations));
        for (final s in sim.stations) {
          expect(s.x, inInclusiveRange(World.marginX, World.width - World.marginX));
          expect(s.y,
              inInclusiveRange(World.marginTop, World.height - World.marginBottom));
        }
        for (var i = 0; i < sim.stations.length; i++) {
          for (var j = i + 1; j < sim.stations.length; j++) {
            final a = sim.stations[i];
            final b = sim.stations[j];
            final d = sqrt(pow(a.x - b.x, 2) + pow(a.y - b.y, 2));
            expect(d, greaterThanOrEqualTo(149), reason: 'seed $seed');
          }
        }
      }
    });

    test('the same seed gives the same game', () {
      List<String> snapshot(int seed) {
        final sim = Sim(random: Random(seed));
        run(sim, 30);
        return [
          for (final s in sim.stations)
            '${s.shape.name}@${s.x.toStringAsFixed(1)},${s.y.toStringAsFixed(1)}:${s.waiting.length}'
        ];
      }

      expect(snapshot(7), snapshot(7));
    });

    test('new shapes come with the weeks', () {
      final sim = Sim(random: Random(1));
      expect(sim.shapesInPlay.length, 3);
      sim.week = Rules.diamondFromWeek;
      expect(sim.shapesInPlay.length, 4);
      sim.week = Rules.starFromWeek;
      expect(sim.shapesInPlay.length, 5);
    });
  });

  group('lines', () {
    test('connecting two stations starts a line with one train', () {
      final sim = emptyBoard([
        (200, 400, Shape.circle),
        (600, 400, Shape.square),
        (1000, 400, Shape.triangle),
      ]);
      expect(sim.connect(0, 1), ConnectResult.ok);
      expect(sim.lines.length, 1);
      expect(sim.lines.first.stops, [0, 1]);
      expect(sim.lines.first.trains.length, 1);
      expect(sim.lines.first.slot, 0);
    });

    test('from the end of a line the line is extended, at either end', () {
      final sim = emptyBoard([
        (200, 400, Shape.circle),
        (600, 400, Shape.square),
        (1000, 400, Shape.triangle),
        (1400, 400, Shape.circle),
      ]);
      sim.connect(0, 1);
      expect(sim.connect(1, 2), ConnectResult.ok);
      expect(sim.lines.length, 1);
      expect(sim.lines.first.stops, [0, 1, 2]);
      final train = sim.lines.first.trains.first;
      final segBefore = train.seg;
      expect(sim.connect(0, 3), ConnectResult.ok);
      expect(sim.lines.first.stops, [3, 0, 1, 2]);
      expect(train.seg, segBefore + 1, reason: 'the train keeps its place');
    });

    test('a station already on the line is not added again; a new line starts instead', () {
      final sim = emptyBoard([
        (200, 400, Shape.circle),
        (600, 400, Shape.square),
        (1000, 400, Shape.triangle),
      ]);
      sim.connect(0, 1);
      sim.connect(1, 2);
      expect(sim.connect(2, 0), ConnectResult.ok);
      expect(sim.lines.length, 2);
      expect(sim.lines[0].stops, [0, 1, 2]);
      expect(sim.lines[1].stops, [2, 0]);
      expect(sim.lines[1].slot, 1);
    });

    test('same station, unknown station and no free colour', () {
      final sim = emptyBoard([
        (200, 200, Shape.circle),
        (600, 400, Shape.square),
        (1000, 200, Shape.triangle),
        (1400, 400, Shape.circle),
        (800, 700, Shape.square),
      ]);
      expect(sim.connect(0, 0), ConnectResult.same);
      expect(sim.connect(0, 99), ConnectResult.unknown);
      expect(sim.connect(0, 1), ConnectResult.ok);
      expect(sim.connect(2, 3), ConnectResult.ok);
      expect(sim.connect(4, 1), ConnectResult.ok);
      expect(sim.maxLines, Rules.startLines);
      expect(sim.connect(3, 4), ConnectResult.ok, reason: 'extends the line ending at 3');
      expect(sim.connect(3, 0), ConnectResult.noLine);
      expect(sim.freeLineSlots, 0);
    });

    test('removing a line frees its colour; its riders wait at a station', () {
      final sim = emptyBoard([
        (200, 400, Shape.circle),
        (600, 400, Shape.square),
      ]);
      sim.connect(0, 1);
      sim.lines.first.trains.first.riders.add(Passenger(Shape.square));
      sim.removeLine(0);
      expect(sim.lines, isEmpty);
      expect(sim.stations[0].waiting.length, 1);
      sim.connect(1, 0);
      expect(sim.lines.first.slot, 0);
    });

    test('lines side by side get different lanes', () {
      final sim = emptyBoard([
        (200, 400, Shape.circle),
        (600, 400, Shape.square),
        (1000, 400, Shape.triangle),
      ]);
      sim.connect(0, 1);
      sim.connect(0, 1);
      expect(sim.lines.length, 2);
      final a = sim.lane(sim.lines[0], 0, 1);
      final b = sim.lane(sim.lines[1], 0, 1);
      expect(a.count, 2);
      expect(b.count, 2);
      expect({a.index, b.index}, {0, 1});
      expect(sim.lane(sim.lines[0], 1, 2).count, 0);
    });
  });

  group('passengers', () {
    test('the way to a shape: direct, with a change, or none', () {
      final sim = emptyBoard([
        (200, 400, Shape.circle),
        (600, 400, Shape.triangle),
        (1000, 400, Shape.square),
      ]);
      expect(sim.nextHop(0, Shape.square), isNull);
      sim.connect(0, 1);
      expect(sim.nextHop(0, Shape.square), isNull);
      sim.connect(1, 2);
      expect(sim.nextHop(0, Shape.triangle), 1);
      expect(sim.nextHop(0, Shape.square), 1, reason: 'first stop of the way');
      expect(sim.nextHop(1, Shape.square), 2);
      expect(sim.nextHop(2, Shape.circle), 1);
    });

    test('a passenger is carried to the right shape and counted', () {
      final sim = emptyBoard([
        (200, 400, Shape.circle),
        (700, 400, Shape.square),
      ]);
      sim.connect(0, 1);
      sim.stations[0].waiting.add(Passenger(Shape.square));
      run(sim, 15);
      expect(sim.delivered, greaterThanOrEqualTo(1));
    });

    test('a passenger changes trains where two lines meet', () {
      final sim = emptyBoard([
        (200, 400, Shape.circle),
        (600, 400, Shape.triangle),
        (1000, 400, Shape.square),
      ]);
      sim.connect(0, 1);
      sim.connect(2, 1);
      expect(sim.lines.length, 2);
      sim.stations[0].waiting.add(Passenger(Shape.square));
      run(sim, 40);
      expect(sim.delivered, greaterThanOrEqualTo(1));
    });

    test('a train never carries more than the seats', () {
      final sim = emptyBoard([
        (200, 400, Shape.circle),
        (900, 400, Shape.square),
      ]);
      sim.connect(0, 1);
      for (var i = 0; i < 20; i++) {
        sim.stations[0].waiting.add(Passenger(Shape.square));
      }
      var most = 0;
      for (var i = 0; i < 100; i++) {
        sim.step(0.1);
        for (final tr in sim.lines.first.trains) {
          most = max(most, tr.riders.length);
        }
      }
      expect(most, lessThanOrEqualTo(sim.seats));
      expect(most, greaterThan(0));
    });

    test('trains stay on their line', () {
      final sim = emptyBoard([
        (200, 400, Shape.circle),
        (700, 200, Shape.square),
        (1200, 500, Shape.triangle),
      ]);
      sim.connect(0, 1);
      sim.connect(1, 2);
      sim.spareTrains = 2;
      sim.connect(2, 0);
      for (var i = 0; i < 600; i++) {
        sim.step(0.1);
        if (sim.waitingForUpgrade) {
          sim.chooseUpgrade(0);
        }
        for (final line in sim.lines) {
          for (final tr in line.trains) {
            expect(tr.t, inInclusiveRange(-1e-9, 1 + 1e-9));
            expect(tr.seg, inInclusiveRange(0, line.stops.length - 2));
          }
        }
      }
    });
  });

  group('trouble and upgrades', () {
    test('a crowded station ends the game after a while', () {
      final sim = emptyBoard([
        (200, 400, Shape.circle),
        (900, 400, Shape.square),
      ]);
      for (var i = 0; i < Rules.stationCapacity + 1; i++) {
        sim.stations[0].waiting.add(Passenger(Shape.square));
      }
      run(sim, Rules.overloadLimit - 3);
      expect(sim.over, isFalse);
      expect(sim.stations[0].overload, greaterThan(0));
      run(sim, 6);
      expect(sim.over, isTrue);
    });

    test('a station that clears down recovers', () {
      final sim = emptyBoard([
        (200, 400, Shape.circle),
        (900, 400, Shape.square),
      ]);
      for (var i = 0; i < Rules.stationCapacity + 1; i++) {
        sim.stations[0].waiting.add(Passenger(Shape.square));
      }
      run(sim, 5);
      expect(sim.stations[0].overload, greaterThan(4));
      sim.stations[0].waiting.clear();
      run(sim, 4);
      expect(sim.stations[0].overload, lessThan(1));
    });

    test('after a week two upgrades are offered and the game waits', () {
      final sim = emptyBoard([
        (200, 400, Shape.circle),
        (900, 400, Shape.square),
      ]);
      sim.connect(0, 1);
      run(sim, Rules.weekLength + 0.5);
      expect(sim.week, 2);
      expect(sim.waitingForUpgrade, isTrue);
      expect(sim.choices!.length, 2);
      expect(sim.choices![0], isNot(sim.choices![1]));
      final time = sim.time;
      sim.step(5);
      expect(sim.time, time, reason: 'paused until one is chosen');
      expect(sim.chooseUpgrade(5), isFalse);
      expect(sim.chooseUpgrade(0), isTrue);
      expect(sim.waitingForUpgrade, isFalse);
      sim.step(1);
      expect(sim.time, greaterThan(time));
    });

    test('each upgrade does what it says', () {
      final sim = emptyBoard([
        (200, 400, Shape.circle),
        (900, 400, Shape.square),
      ]);
      sim.connect(0, 1);

      sim.choices = [Upgrade.seats, Upgrade.line];
      sim.chooseUpgrade(0);
      expect(sim.seats, Rules.startSeats + Rules.seatsPerUpgrade);

      sim.choices = [Upgrade.seats, Upgrade.line];
      sim.chooseUpgrade(1);
      expect(sim.maxLines, Rules.startLines + 1);

      sim.choices = [Upgrade.train, Upgrade.seats];
      sim.chooseUpgrade(0);
      expect(sim.lines.first.trains.length, 2);
      expect(sim.spareTrains, 0);
    });

    test('a spare train waits for a line', () {
      final sim = emptyBoard([
        (200, 400, Shape.circle),
        (900, 400, Shape.square),
      ]);
      sim.choices = [Upgrade.train, Upgrade.seats];
      sim.chooseUpgrade(0);
      expect(sim.spareTrains, 1);
      sim.connect(0, 1);
      expect(sim.spareTrains, 0);
      expect(sim.lines.first.trains.length, 2);
    });

    test('the offers never include a sixth-plus line when the limit is reached', () {
      final sim = emptyBoard([(200, 400, Shape.circle), (900, 400, Shape.square)]);
      sim.maxLines = Rules.maxLinesLimit;
      for (var i = 0; i < 30; i++) {
        sim.choices = null;
        sim.week = 1;
        sim.weekClock = Rules.weekLength - 0.01;
        sim.step(0.1);
        expect(sim.choices, isNotNull);
        expect(sim.choices!.contains(Upgrade.line), isFalse);
      }
    });
  });

  group('pointing', () {
    test('the nearest station at a place, within a reach', () {
      final sim = emptyBoard([
        (200, 400, Shape.circle),
        (600, 400, Shape.square),
      ]);
      expect(sim.stationAt(210, 410)!.id, 0);
      expect(sim.stationAt(590, 380)!.id, 1);
      expect(sim.stationAt(400, 400), isNull);
    });

    test('the arrow keys pick the next station in that direction', () {
      final sim = emptyBoard([
        (800, 450, Shape.circle),
        (1200, 450, Shape.square),
        (400, 450, Shape.triangle),
        (800, 150, Shape.square),
        (800, 800, Shape.triangle),
      ]);
      final c = sim.stations[0];
      expect(sim.nearestInDirection(c, 1, 0)!.id, 1);
      expect(sim.nearestInDirection(c, -1, 0)!.id, 2);
      expect(sim.nearestInDirection(c, 0, -1)!.id, 3);
      expect(sim.nearestInDirection(c, 0, 1)!.id, 4);
      expect(sim.nearestInDirection(sim.stations[1], 1, 0), isNull);
    });
  });
}
