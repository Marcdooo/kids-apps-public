import 'dart:math';

import 'sim.dart';

/// Ready-made boards for the start screen and the store pictures.
///
/// [scene] 0 is a small map, 1 a busy city, 2 a city in trouble, 3 the first minutes.
Sim demoSim(int scene) {
  final sim = Sim(random: Random(scene + 11));
  sim.clearBoard();

  Station st(double x, double y, Shape shape) => sim.addStationAt(x, y, shape);

  void line(int slot, List<int> stops, List<(int, double, int)> trains) {
    final l = Line(slot, stops);
    for (final t in trains) {
      l.trains.add(Train(t.$1, t.$2, t.$3)..fresh = false);
    }
    sim.lines.add(l);
  }

  void wait(int station, List<Shape> shapes) {
    for (final s in shapes) {
      sim.stations[station].waiting.add(Passenger(s));
    }
  }

  void ride(int slot, int train, List<Shape> shapes) {
    final l = sim.lineInSlot(slot)!;
    for (final s in shapes) {
      l.trains[train].riders.add(Passenger(s));
    }
  }

  switch (scene) {
    case 0:
      st(260, 520, Shape.circle);
      st(600, 280, Shape.square);
      st(900, 560, Shape.triangle);
      st(1250, 300, Shape.circle);
      st(1330, 700, Shape.square);
      line(0, [0, 1, 3], [(0, 0.55, 1)]);
      line(1, [1, 2, 4], [(1, 0.3, 1)]);
      line(2, [0, 2, 3], [(1, 0.7, -1)]);
      wait(2, [Shape.circle, Shape.square]);
      ride(0, 0, [Shape.circle, Shape.triangle]);
    case 1:
      sim.week = 6;
      sim.maxLines = 5;
      sim.seats = 8;
      sim.delivered = 138;
      sim.time = 255;
      st(230, 360, Shape.circle); // 0
      st(560, 230, Shape.square); // 1
      st(520, 580, Shape.triangle); // 2
      st(900, 380, Shape.circle); // 3
      st(830, 740, Shape.diamond); // 4
      st(1170, 230, Shape.square); // 5
      st(1230, 560, Shape.triangle); // 6
      st(1420, 760, Shape.star); // 7
      st(1430, 360, Shape.diamond); // 8
      st(250, 720, Shape.star); // 9
      line(0, [0, 1, 3, 5, 8], [(1, 0.4, 1), (3, 0.6, -1)]);
      line(1, [9, 2, 3, 6, 7], [(0, 0.7, 1), (2, 0.25, 1)]);
      line(2, [2, 4, 6], [(0, 0.5, 1)]);
      line(3, [1, 5], [(0, 0.8, -1)]);
      wait(0, [Shape.square, Shape.triangle]);
      wait(2, [Shape.circle, Shape.diamond, Shape.square]);
      wait(3, [Shape.star, Shape.triangle, Shape.square, Shape.diamond]);
      wait(6, [Shape.circle]);
      wait(8, [Shape.circle, Shape.square, Shape.triangle]);
      ride(0, 0, [Shape.diamond, Shape.circle, Shape.square]);
      ride(1, 0, [Shape.star, Shape.triangle]);
      ride(1, 1, [Shape.circle, Shape.diamond, Shape.square, Shape.star]);
      ride(2, 0, [Shape.triangle]);
    case 2:
      sim.week = 4;
      sim.maxLines = 4;
      sim.delivered = 87;
      sim.time = 170;
      st(240, 380, Shape.circle); // 0
      st(600, 260, Shape.square); // 1
      st(560, 620, Shape.triangle); // 2
      st(940, 420, Shape.circle); // 3
      st(1000, 750, Shape.diamond); // 4
      st(1300, 250, Shape.square); // 5
      st(1360, 600, Shape.triangle); // 6
      line(0, [0, 1, 3, 5], [(1, 0.5, 1)]);
      line(1, [2, 3, 6], [(0, 0.4, 1)]);
      wait(3, [
        Shape.square,
        Shape.triangle,
        Shape.diamond,
        Shape.square,
        Shape.triangle,
        Shape.diamond,
        Shape.square,
        Shape.triangle,
      ]);
      sim.stations[3].overload = 13;
      wait(2, [Shape.circle, Shape.square, Shape.diamond]);
      wait(6, [Shape.circle, Shape.diamond]);
      ride(0, 0, [Shape.square, Shape.diamond, Shape.triangle]);
    case 3:
      sim.delivered = 6;
      sim.time = 50;
      st(300, 500, Shape.circle); // 0
      st(760, 300, Shape.square); // 1
      st(900, 650, Shape.triangle); // 2
      st(1300, 420, Shape.circle); // 3
      line(0, [0, 1], [(0, 0.5, 1)]);
      wait(0, [Shape.square]);
      wait(1, [Shape.circle, Shape.triangle]);
      wait(2, [Shape.square]);
      ride(0, 0, [Shape.square]);
    default:
      break;
  }
  return sim;
}
