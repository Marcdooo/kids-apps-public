import 'dart:math';

import 'package:flutter/material.dart';

import '../core/app_config.dart';
import '../game/sim.dart';

/// Maps the 1600 x 900 world onto a screen of any size (centered, never stretched).
class BoardView {
  BoardView(Size size)
      : scale = min(size.width / World.width, size.height / World.height),
        offset = Offset(
          (size.width - World.width * min(size.width / World.width, size.height / World.height)) / 2,
          (size.height - World.height * min(size.width / World.width, size.height / World.height)) / 2,
        );

  final double scale;
  final Offset offset;

  Offset toWorld(Offset screen) => Offset(
        (screen.dx - offset.dx) / scale,
        (screen.dy - offset.dy) / scale,
      );

  Offset toScreen(double x, double y) =>
      Offset(offset.dx + x * scale, offset.dy + y * scale);
}

/// The outline of a station or passenger shape, [r] being its size.
Path shapePath(Shape shape, Offset c, double r) {
  final path = Path();
  switch (shape) {
    case Shape.circle:
      path.addOval(Rect.fromCircle(center: c, radius: r));
    case Shape.square:
      path.addRRect(RRect.fromRectAndRadius(
        Rect.fromCenter(center: c, width: r * 1.8, height: r * 1.8),
        Radius.circular(r * 0.18),
      ));
    case Shape.triangle:
      path
        ..moveTo(c.dx, c.dy - r * 1.1)
        ..lineTo(c.dx + r * 1.05, c.dy + r * 0.8)
        ..lineTo(c.dx - r * 1.05, c.dy + r * 0.8)
        ..close();
    case Shape.diamond:
      path
        ..moveTo(c.dx, c.dy - r * 1.25)
        ..lineTo(c.dx + r * 1.0, c.dy)
        ..lineTo(c.dx, c.dy + r * 1.25)
        ..lineTo(c.dx - r * 1.0, c.dy)
        ..close();
    case Shape.star:
      for (var i = 0; i < 10; i++) {
        final radius = i.isEven ? r * 1.2 : r * 0.52;
        final angle = -pi / 2 + i * pi / 5;
        final p = Offset(c.dx + cos(angle) * radius, c.dy + sin(angle) * radius);
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      path.close();
  }
  return path;
}

/// Draws the map: lines, stations, waiting passengers and trains.
class BoardPainter extends CustomPainter {
  BoardPainter({
    required this.sim,
    required Listenable repaint,
    this.cursor,
    this.selected,
    this.dragFrom,
    this.pointer,
    this.hover,
  }) : super(repaint: repaint);

  final Sim sim;

  /// Station the remote's cursor is on.
  final int? cursor;

  /// Station picked as the start of a new link.
  final int? selected;

  /// Station a finger is dragging from, and where the finger is (world units).
  final int? dragFrom;
  final Offset? pointer;
  final int? hover;

  static const double stationRadius = 26;
  static const double lineWidth = 11;
  static const double laneGap = 15;

  @override
  void paint(Canvas canvas, Size size) {
    final view = BoardView(size);
    canvas.save();
    canvas.translate(view.offset.dx, view.offset.dy);
    canvas.scale(view.scale);

    _grid(canvas);
    _lines(canvas);
    _preview(canvas);
    _stations(canvas);
    _trains(canvas);
    canvas.restore();
  }

  void _grid(Canvas canvas) {
    final paint = Paint()
      ..color = const Color(0x12FFFFFF)
      ..strokeWidth = 2;
    for (var x = 0.0; x <= World.width; x += 100) {
      canvas.drawLine(Offset(x, 0), Offset(x, World.height), paint);
    }
    for (var y = 0.0; y <= World.height; y += 100) {
      canvas.drawLine(Offset(0, y), Offset(World.width, y), paint);
    }
  }

  /// A point of line [line] between stations [a] and [b], pushed sideways to its lane.
  Offset _lanePoint(Line line, Station a, Station b, Station at) {
    final lane = sim.lane(line, a.id, b.id);
    final dx = b.x - a.x;
    final dy = b.y - a.y;
    final len = max(1.0, sqrt(dx * dx + dy * dy));
    final side = (lane.index - (lane.count - 1) / 2) * laneGap;
    return Offset(at.x - dy / len * side, at.y + dx / len * side);
  }

  void _lines(Canvas canvas) {
    for (final line in sim.lines) {
      final paint = Paint()
        ..color = AppConfig.lineColors[line.slot % AppConfig.lineColors.length]
        ..strokeWidth = lineWidth
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      for (var i = 0; i + 1 < line.stops.length; i++) {
        final a = sim.stationById(line.stops[i]);
        final b = sim.stationById(line.stops[i + 1]);
        if (a == null || b == null) continue;
        canvas.drawLine(_lanePoint(line, a, b, a), _lanePoint(line, a, b, b), paint);
      }
    }
  }

  void _preview(Canvas canvas) {
    final from = dragFrom == null ? null : sim.stationById(dragFrom!);
    final p = pointer;
    if (from == null || p == null) return;
    final paint = Paint()
      ..color = const Color(0xAAFFFFFF)
      ..strokeWidth = lineWidth * 0.7
      ..strokeCap = StrokeCap.round;
    final target = hover == null ? null : sim.stationById(hover!);
    final end = target == null ? p : Offset(target.x, target.y);
    canvas.drawLine(Offset(from.x, from.y), end, paint);
  }

  void _stations(Canvas canvas) {
    final fill = Paint()..color = const Color(0xFFF7FAFC);
    final edge = Paint()
      ..color = const Color(0xFF0B2533)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeJoin = StrokeJoin.round;
    for (final s in sim.stations) {
      final c = Offset(s.x, s.y);

      if (s.overload > 0) {
        final ring = Paint()
          ..color = const Color(0xFFFF5252)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round;
        final sweep = 2 * pi * min(1.0, s.overload / Rules.overloadLimit);
        canvas.drawArc(Rect.fromCircle(center: c, radius: stationRadius + 20),
            -pi / 2, max(0.15, sweep), false, ring);
      }

      final path = shapePath(s.shape, c, stationRadius);
      canvas.drawPath(path, fill);
      canvas.drawPath(path, edge);

      if (s.id == selected || s.id == dragFrom) {
        canvas.drawCircle(
            c,
            stationRadius + 14,
            Paint()
              ..color = AppConfig.accent
              ..style = PaintingStyle.stroke
              ..strokeWidth = 6);
      } else if (s.id == hover) {
        canvas.drawCircle(
            c,
            stationRadius + 14,
            Paint()
              ..color = Colors.white
              ..style = PaintingStyle.stroke
              ..strokeWidth = 5);
      }
      if (s.id == cursor) {
        final box = Rect.fromCenter(
            center: c, width: stationRadius * 3.2, height: stationRadius * 3.2);
        canvas.drawRRect(
            RRect.fromRectAndRadius(box, const Radius.circular(14)),
            Paint()
              ..color = Colors.white
              ..style = PaintingStyle.stroke
              ..strokeWidth = 5);
      }

      // waiting passengers, in rows above the station
      final dot = Paint()..color = AppConfig.accent;
      for (var i = 0; i < s.waiting.length; i++) {
        final row = i ~/ 6;
        final col = i % 6;
        final inRow = min(6, s.waiting.length - row * 6);
        final x = s.x + (col - (inRow - 1) / 2) * 21;
        final y = s.y - stationRadius - 26 - row * 21;
        canvas.drawPath(shapePath(s.waiting[i].wants, Offset(x, y), 8), dot);
      }
    }
  }

  void _trains(Canvas canvas) {
    for (final line in sim.lines) {
      final color = AppConfig.lineColors[line.slot % AppConfig.lineColors.length];
      for (final tr in line.trains) {
        if (tr.seg + 1 >= line.stops.length) continue;
        final a = sim.stationById(line.stops[tr.seg]);
        final b = sim.stationById(line.stops[tr.seg + 1]);
        if (a == null || b == null) continue;
        final pa = _lanePoint(line, a, b, a);
        final pb = _lanePoint(line, a, b, b);
        final pos = Offset(pa.dx + (pb.dx - pa.dx) * tr.t, pa.dy + (pb.dy - pa.dy) * tr.t);
        final angle = atan2(pb.dy - pa.dy, pb.dx - pa.dx);

        canvas.save();
        canvas.translate(pos.dx, pos.dy);
        canvas.rotate(angle);
        final body = RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: 58, height: 32),
            const Radius.circular(9));
        canvas.drawRRect(body, Paint()..color = color);
        canvas.drawRRect(
            body,
            Paint()
              ..color = Colors.white
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4);
        // riders sit in two rows inside the train
        final seat = Paint()..color = Colors.white;
        final n = min(6, tr.riders.length);
        for (var i = 0; i < n; i++) {
          final col = i % 3;
          final row = i ~/ 3;
          final p = Offset((col - 1) * 15.0, (row - 0.5) * 14.0);
          canvas.drawPath(shapePath(tr.riders[i].wants, p, 5.2), seat);
        }
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant BoardPainter old) =>
      old.cursor != cursor ||
      old.selected != selected ||
      old.dragFrom != dragFrom ||
      old.pointer != pointer ||
      old.hover != hover ||
      old.sim != sim;
}
