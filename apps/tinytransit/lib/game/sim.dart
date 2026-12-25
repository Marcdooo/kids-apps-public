import 'dart:math';

/// The shapes of stations and of the passengers that want to go to them.
enum Shape { circle, triangle, square, diamond, star }

/// The board is always 1600 x 900 "world" units; the screen scales it.
class World {
  World._();
  static const double width = 1600;
  static const double height = 900;

  /// Stations stay inside this frame so the buttons at the edges never cover them.
  static const double marginX = 120;
  static const double marginTop = 150;
  static const double marginBottom = 90;
}

/// Tuning numbers of the game, all in one place.
class Rules {
  Rules._();
  static const int startStations = 3;
  static const int maxStations = 14;
  static const double newStationEvery = 24; // seconds
  static const double weekLength = 40; // seconds
  static const int startLines = 3;
  static const int maxLinesLimit = 6;
  static const int maxTrainsPerLine = 3;
  static const int startSeats = 6;
  static const int seatsPerUpgrade = 2;
  static const int stationCapacity = 6; // waiting passengers before it starts to overload
  static const double overloadLimit = 22; // seconds over capacity before the game ends
  static const double trainSpeed = 130; // world units per second
  static const double dwell = 0.45; // seconds at a station
  static const double minStationDistance = 210;
  static const double firstSpawn = 2.5;
  static const double spawnStart = 3.4; // seconds between new passengers at the start
  static const double spawnEnd = 1.3; // ... and after a long game
  static const double spawnRamp = 420; // seconds until spawnEnd is reached
  static const int diamondFromWeek = 3;
  static const int starFromWeek = 6;
}

class Passenger {
  Passenger(this.wants);
  final Shape wants;
}

class Station {
  Station(this.id, this.x, this.y, this.shape);
  final int id;
  final double x;
  final double y;
  final Shape shape;
  final List<Passenger> waiting = [];

  /// Seconds spent over capacity (0 when not crowded).
  double overload = 0;
}

class Train {
  Train(this.seg, this.t, this.dir);

  /// The train is on the segment from stops[seg] to stops[seg + 1], t along it (0..1).
  int seg;
  double t;

  /// +1 towards the end of the line, -1 towards its start.
  int dir;
  double dwell = 0;

  /// A new train first loads and unloads at the station where it was put.
  bool fresh = true;
  final List<Passenger> riders = [];
}

class Line {
  Line(this.slot, this.stops);

  /// 0-based colour/slot number.
  final int slot;
  final List<int> stops;
  final List<Train> trains = [];
}

enum Upgrade { train, line, seats }

enum ConnectResult { ok, same, noLine, unknown }

/// The whole game, without any drawing, so it can be tested without a screen.
/// Time only moves in [step]; every random choice comes from [random].
class Sim {
  Sim({Random? random}) : random = random ?? Random() {
    for (var i = 0; i < Rules.startStations; i++) {
      _addStation(Shape.values[i]);
    }
    _spawnClock = Rules.firstSpawn;
    _stationClock = Rules.newStationEvery;
  }

  final Random random;
  final List<Station> stations = [];
  final List<Line> lines = [];

  int delivered = 0;
  double time = 0;
  int week = 1;
  double weekClock = 0;
  bool over = false;
  int maxLines = Rules.startLines;
  int seats = Rules.startSeats;
  int spareTrains = 0;

  /// Two upgrades to choose from; the game waits while this is not null.
  List<Upgrade>? choices;

  double _spawnClock = 0;
  double _stationClock = 0;
  int _nextId = 0;

  bool get waitingForUpgrade => choices != null;

  /// Shapes that can appear at this point of the game.
  List<Shape> get shapesInPlay {
    final n = week >= Rules.starFromWeek
        ? 5
        : week >= Rules.diamondFromWeek
            ? 4
            : 3;
    return Shape.values.sublist(0, n);
  }

  Station? stationById(int id) {
    for (final s in stations) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// The station within [radius] world units of the point, or null (the nearest one wins).
  Station? stationAt(double x, double y, {double radius = 70}) {
    Station? best;
    var bestD = radius * radius;
    for (final s in stations) {
      final dx = s.x - x;
      final dy = s.y - y;
      final d = dx * dx + dy * dy;
      if (d <= bestD) {
        bestD = d;
        best = s;
      }
    }
    return best;
  }

  Line? lineInSlot(int slot) {
    for (final l in lines) {
      if (l.slot == slot) return l;
    }
    return null;
  }

  int get freeLineSlots => maxLines - lines.length;

  // ---------------------------------------------------------------- building

  Station? _addStation(Shape shape) {
    Station? placed;
    for (var attempt = 0; attempt < 60 && placed == null; attempt++) {
      final x = World.marginX +
          random.nextDouble() * (World.width - 2 * World.marginX);
      final y = World.marginTop +
          random.nextDouble() *
              (World.height - World.marginTop - World.marginBottom);
      var ok = true;
      for (final s in stations) {
        final dx = s.x - x;
        final dy = s.y - y;
        // the first attempts keep a wide gap, later ones accept a smaller one
        final gap = attempt < 40 ? Rules.minStationDistance : 150.0;
        if (dx * dx + dy * dy < gap * gap) {
          ok = false;
          break;
        }
      }
      if (ok) placed = Station(_nextId, x, y, shape);
    }
    if (placed == null) return null;
    _nextId++;
    stations.add(placed);
    return placed;
  }

  /// Starts again with an empty board (tests and the store pictures).
  void clearBoard() {
    stations.clear();
    lines.clear();
    _nextId = 0;
  }

  /// Adds a station at a fixed place (tests and the store pictures).
  Station addStationAt(double x, double y, Shape shape) {
    final s = Station(_nextId++, x, y, shape);
    stations.add(s);
    return s;
  }

  /// Joins two stations. When [fromId] is an end of a line that does not yet
  /// reach [toId], that line is extended; otherwise a new line is started if a
  /// colour is free.
  ConnectResult connect(int fromId, int toId) {
    if (over || waitingForUpgrade) return ConnectResult.unknown;
    if (fromId == toId) return ConnectResult.same;
    if (stationById(fromId) == null || stationById(toId) == null) {
      return ConnectResult.unknown;
    }
    for (final line in lines) {
      if (line.stops.contains(toId)) continue;
      if (line.stops.last == fromId) {
        line.stops.add(toId);
        return ConnectResult.ok;
      }
      if (line.stops.first == fromId) {
        line.stops.insert(0, toId);
        // every position on the line moved one step along
        for (final tr in line.trains) {
          tr.seg += 1;
        }
        return ConnectResult.ok;
      }
    }
    if (lines.length >= maxLines) return ConnectResult.noLine;
    var slot = 0;
    while (lineInSlot(slot) != null) {
      slot++;
    }
    final line = Line(slot, [fromId, toId]);
    lines.add(line);
    lines.sort((a, b) => a.slot.compareTo(b.slot));
    line.trains.add(Train(0, 0, 1));
    _placeSpareTrains();
    return ConnectResult.ok;
  }

  /// Removes a line; passengers on its trains wait at the station they were heading from.
  void removeLine(int slot) {
    final line = lineInSlot(slot);
    if (line == null) return;
    for (final tr in line.trains) {
      final at = tr.seg < line.stops.length ? tr.seg : line.stops.length - 1;
      final stop = stationById(line.stops[at]);
      if (stop != null) stop.waiting.addAll(tr.riders);
    }
    lines.remove(line);
  }

  void _placeSpareTrains() {
    while (spareTrains > 0 && lines.isNotEmpty) {
      Line? best;
      for (final l in lines) {
        if (l.trains.length >= Rules.maxTrainsPerLine) continue;
        if (best == null || _load(l) > _load(best)) best = l;
      }
      if (best == null) return;
      spareTrains--;
      final n = best.stops.length - 1;
      // put it at the other end so the trains are spread out
      final last = best.trains.isEmpty ? null : best.trains.last;
      final seg = last == null || last.dir > 0 ? n - 1 : 0;
      final t = last == null || last.dir > 0 ? 1.0 : 0.0;
      best.trains.add(Train(seg, t, last == null || last.dir > 0 ? -1 : 1));
    }
  }

  int _load(Line l) {
    var sum = 0;
    for (final id in l.stops) {
      sum += stationById(id)?.waiting.length ?? 0;
    }
    return sum;
  }

  // ---------------------------------------------------------------- upgrades

  void _offerUpgrades() {
    final all = [Upgrade.train, Upgrade.line, Upgrade.seats];
    all.removeWhere((u) => u == Upgrade.line && maxLines >= Rules.maxLinesLimit);
    all.shuffle(random);
    choices = all.sublist(0, 2);
  }

  /// Takes one of the two offered upgrades; the game goes on.
  bool chooseUpgrade(int index) {
    final c = choices;
    if (c == null || index < 0 || index >= c.length) return false;
    switch (c[index]) {
      case Upgrade.train:
        spareTrains++;
        _placeSpareTrains();
      case Upgrade.line:
        maxLines++;
      case Upgrade.seats:
        seats += Rules.seatsPerUpgrade;
    }
    choices = null;
    return true;
  }

  // ------------------------------------------------------------------ moving

  /// Moves the game on by [dt] seconds (any size; it is done in small steps).
  void step(double dt) {
    var left = dt;
    while (left > 0 && !over && !waitingForUpgrade) {
      final d = left > 0.05 ? 0.05 : left;
      left -= d;
      _tick(d);
    }
  }

  void _tick(double dt) {
    time += dt;
    weekClock += dt;
    if (weekClock >= Rules.weekLength) {
      weekClock -= Rules.weekLength;
      week++;
      _offerUpgrades();
    }

    _stationClock -= dt;
    if (_stationClock <= 0) {
      _stationClock += Rules.newStationEvery;
      if (stations.length < Rules.maxStations) {
        final shapes = shapesInPlay;
        _addStation(shapes[random.nextInt(shapes.length)]);
      }
    }

    _spawnClock -= dt;
    if (_spawnClock <= 0) {
      _spawnClock += spawnGap;
      _spawnPassenger();
    }

    for (final line in lines) {
      for (final train in line.trains) {
        _moveTrain(line, train, dt);
      }
    }

    for (final s in stations) {
      if (s.waiting.length > Rules.stationCapacity) {
        s.overload += dt;
        if (s.overload >= Rules.overloadLimit) over = true;
      } else if (s.overload > 0) {
        s.overload = max(0, s.overload - dt * 2);
      }
    }
  }

  /// Seconds between new passengers now.
  double get spawnGap {
    final f = min(1.0, time / Rules.spawnRamp);
    return Rules.spawnStart + (Rules.spawnEnd - Rules.spawnStart) * f;
  }

  void _spawnPassenger() {
    final s = stations[random.nextInt(stations.length)];
    final present = <Shape>{for (final st in stations) st.shape}..remove(s.shape);
    if (present.isEmpty) return;
    final options = present.toList()..sort((a, b) => a.index - b.index);
    s.waiting.add(Passenger(options[random.nextInt(options.length)]));
  }

  void _moveTrain(Line line, Train tr, double dt) {
    if (line.stops.length < 2) return;
    var left = dt;
    var guard = 0;
    if (tr.fresh) {
      tr.fresh = false;
      _arrive(line, tr, tr.dir > 0 ? tr.seg : tr.seg + 1);
    }
    while (left > 1e-9 && guard++ < 20) {
      if (tr.dwell > 0) {
        final d = min(tr.dwell, left);
        tr.dwell -= d;
        left -= d;
        continue;
      }
      final a = stationById(line.stops[tr.seg]);
      final b = stationById(line.stops[tr.seg + 1]);
      if (a == null || b == null) return;
      final len = max(1.0, sqrt(pow(b.x - a.x, 2) + pow(b.y - a.y, 2)).toDouble());
      final toEnd = (tr.dir > 0 ? 1 - tr.t : tr.t) * len;
      final reach = Rules.trainSpeed * left;
      if (reach < toEnd) {
        tr.t += tr.dir * reach / len;
        return;
      }
      left -= toEnd / Rules.trainSpeed;
      final stopIndex = tr.dir > 0 ? tr.seg + 1 : tr.seg;
      _arrive(line, tr, stopIndex);
    }
  }

  void _arrive(Line line, Train tr, int stopIndex) {
    final last = line.stops.length - 1;
    // turn round at the ends, then work out where the train goes next
    if (stopIndex == last && tr.dir > 0) tr.dir = -1;
    if (stopIndex == 0 && tr.dir < 0) tr.dir = 1;
    if (tr.dir > 0) {
      tr.seg = stopIndex;
      tr.t = 0;
    } else {
      tr.seg = stopIndex - 1;
      tr.t = 1;
    }
    final here = stationById(line.stops[stopIndex]);
    if (here == null) return;
    final nextId = line.stops[stopIndex + tr.dir];

    var moved = 0;
    // passengers get off at their shape, or where they must change
    for (final p in List<Passenger>.of(tr.riders)) {
      if (p.wants == here.shape) {
        tr.riders.remove(p);
        delivered++;
        moved++;
      } else {
        final hop = nextHop(here.id, p.wants);
        if (hop != nextId) {
          tr.riders.remove(p);
          here.waiting.add(p);
          moved++;
        }
      }
    }
    // passengers whose way leads along this train get on
    for (final p in List<Passenger>.of(here.waiting)) {
      if (tr.riders.length >= seats) break;
      if (nextHop(here.id, p.wants) == nextId) {
        here.waiting.remove(p);
        tr.riders.add(p);
        moved++;
      }
    }
    tr.dwell = Rules.dwell + 0.08 * min(moved, 6);
  }

  // ----------------------------------------------------------------- routing

  /// The next station on the shortest way from [fromId] to any station with
  /// the shape [wants], or null when there is no way yet.
  int? nextHop(int fromId, Shape wants) {
    final parent = <int, int>{fromId: fromId};
    final queue = <int>[fromId];
    var head = 0;
    while (head < queue.length) {
      final cur = queue[head++];
      final here = stationById(cur);
      if (here != null && cur != fromId && here.shape == wants) {
        var step = cur;
        while (parent[step] != fromId) {
          step = parent[step]!;
        }
        return step;
      }
      for (final n in neighbours(cur)) {
        if (!parent.containsKey(n)) {
          parent[n] = cur;
          queue.add(n);
        }
      }
    }
    return null;
  }

  /// Stations next to [id] along any line, in line order.
  List<int> neighbours(int id) {
    final out = <int>[];
    for (final line in lines) {
      final i = line.stops.indexOf(id);
      if (i < 0) continue;
      if (i > 0) out.add(line.stops[i - 1]);
      if (i < line.stops.length - 1) out.add(line.stops[i + 1]);
    }
    return out;
  }

  /// World position of a train.
  Point<double> trainPosition(Line line, Train tr) {
    final a = stationById(line.stops[tr.seg])!;
    final b = stationById(line.stops[tr.seg + 1])!;
    return Point(a.x + (b.x - a.x) * tr.t, a.y + (b.y - a.y) * tr.t);
  }

  /// How many lines run along the same two stations before this one
  /// (and in total), so they can be drawn side by side.
  ({int index, int count}) lane(Line line, int a, int b) {
    var index = 0;
    var count = 0;
    for (final l in lines) {
      var shares = false;
      for (var i = 0; i + 1 < l.stops.length; i++) {
        final p = l.stops[i];
        final q = l.stops[i + 1];
        if ((p == a && q == b) || (p == b && q == a)) {
          shares = true;
          break;
        }
      }
      if (!shares) continue;
      if (identical(l, line)) index = count;
      count++;
    }
    return (index: index, count: count);
  }

  /// Station nearest to [from] in the direction (dx, dy), for the remote's arrows.
  Station? nearestInDirection(Station from, double dx, double dy) {
    Station? best;
    var bestScore = double.infinity;
    for (final s in stations) {
      if (s.id == from.id) continue;
      final vx = s.x - from.x;
      final vy = s.y - from.y;
      final dist = sqrt(vx * vx + vy * vy);
      if (dist < 1) continue;
      final along = (vx * dx + vy * dy) / dist; // cosine of the angle
      if (along < 0.35) continue; // must roughly lie in that direction
      final score = dist * (2.2 - along);
      if (score < bestScore) {
        bestScore = score;
        best = s;
      }
    }
    return best;
  }
}
