import 'dart:math';

import 'package:flutter/material.dart';

import '../core/app_config.dart';

/// Pictures of the tour, all drawn in code: the faces of the opponents, the signs of the power
/// cards and the scenery of the four stops.

/// The color of the power sign of a card of [rank].
Color powerColor(int rank) => switch (rank) {
      2 => const Color(0xFFE64A19),
      12 => const Color(0xFF8E24AA),
      1 => const Color(0xFF00897B),
      _ => const Color(0xFF3949AB),
    };

/// Draws the round sign of a power card: +2, missed turn, other direction or swapped hands.
void drawPower(Canvas canvas, Offset c, double r, int rank) {
  canvas.drawCircle(c, r, Paint()..color = Colors.white);
  canvas.drawCircle(c, r * 0.9, Paint()..color = powerColor(rank));
  final line = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = r * 0.2
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = Colors.white;
  void tip(Offset at, double angle) {
    final a = r * 0.34;
    canvas.drawPath(
        Path()
          ..moveTo(at.dx + a * cos(angle + 2.5), at.dy + a * sin(angle + 2.5))
          ..lineTo(at.dx, at.dy)
          ..lineTo(at.dx + a * cos(angle - 2.5), at.dy + a * sin(angle - 2.5)),
        line);
  }

  switch (rank) {
    case 2:
      // "+2" in strokes, so the sign looks the same with every font
      canvas.drawLine(c + Offset(-r * 0.62, 0), c + Offset(-r * 0.12, 0), line);
      canvas.drawLine(c + Offset(-r * 0.37, -r * 0.25), c + Offset(-r * 0.37, r * 0.25), line);
      canvas.drawPath(
          Path()
            ..moveTo(c.dx + r * 0.14, c.dy - r * 0.22)
            ..arcToPoint(c + Offset(r * 0.54, -r * 0.06), radius: Radius.circular(r * 0.21))
            ..lineTo(c.dx + r * 0.14, c.dy + r * 0.42)
            ..lineTo(c.dx + r * 0.58, c.dy + r * 0.42),
          line);
    case 12:
      canvas.drawCircle(c, r * 0.5, line);
      canvas.drawLine(c + Offset(-r * 0.35, r * 0.35), c + Offset(r * 0.35, -r * 0.35), line);
    case 1:
      canvas.drawArc(Rect.fromCircle(center: c, radius: r * 0.48), -2.4, 4.6, false, line);
      tip(c + Offset(r * 0.48 * cos(2.2), r * 0.48 * sin(2.2)), 2.2 + pi / 2);
    default:
      final up = c + Offset(0, -r * 0.24);
      final down = c + Offset(0, r * 0.24);
      canvas.drawLine(up + Offset(-r * 0.48, 0), up + Offset(r * 0.48, 0), line);
      canvas.drawLine(down + Offset(-r * 0.48, 0), down + Offset(r * 0.48, 0), line);
      tip(up + Offset(r * 0.52, 0), 0);
      tip(down + Offset(-r * 0.52, 0), pi);
  }
}

class PowerPainter extends CustomPainter {
  const PowerPainter(this.rank, {this.off = false});

  final int rank;
  final bool off;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    drawPower(canvas, c, r, rank);
    if (off) canvas.drawCircle(c, r, Paint()..color = const Color(0xB0504A60));
  }

  @override
  bool shouldRepaint(PowerPainter old) => old.rank != rank || old.off != off;
}

class _Face {
  const _Face(this.back, this.fur, this.ear, this.muzzle, this.kind);

  final Color back;
  final Color fur;
  final Color ear;
  final Color muzzle;

  /// 'chick', 'round' (bear), 'owl', 'floppy' (dog), 'point' (cat), 'fox', 'long' (rabbit),
  /// 'panda'.
  final String kind;
}

const _faces = [
  _Face(Color(0xFF4FC3F7), Color(0xFFFFD740), Color(0xFFFFB300), Color(0xFFFB8C00), 'chick'),
  _Face(Color(0xFFFFCC80), Color(0xFF8D6E63), Color(0xFF6D4C41), Color(0xFFD7B8A5), 'round'),
  _Face(Color(0xFFFFE082), Color(0xFF7E57C2), Color(0xFF5E35B1), Color(0xFFFFB300), 'owl'),
  _Face(Color(0xFFA5D6A7), Color(0xFFD7A86E), Color(0xFF8D5B2F), Color(0xFFFFF3E0), 'floppy'),
  _Face(Color(0xFFF8BBD0), Color(0xFF90A4AE), Color(0xFF607D8B), Color(0xFFECEFF1), 'point'),
  _Face(Color(0xFF80CBC4), Color(0xFFF4803A), Color(0xFFBF4F14), Color(0xFFFFF8E1), 'fox'),
  _Face(Color(0xFFCE93D8), Color(0xFFF5EDE6), Color(0xFFF2A7B8), Color(0xFFFFFFFF), 'long'),
  _Face(Color(0xFFEF9A9A), Color(0xFFFAFAFA), Color(0xFF37323E), Color(0xFFFAFAFA), 'panda'),
];

/// Draws the face of opponent number [who] (see kRivals) in a circle.
void drawRival(Canvas canvas, Rect box, int who) {
  final f = _faces[who % _faces.length];
  final c = box.center;
  final r = box.shortestSide / 2;
  Offset at(double x, double y) => c + Offset(x * r, y * r);
  Paint fill(Color color) => Paint()..color = color;

  canvas.drawCircle(c, r, fill(f.back));
  canvas.save();
  canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: r)));

  void pair(void Function(double side) draw) {
    draw(-1);
    draw(1);
  }

  // ears, behind the head
  switch (f.kind) {
    case 'round':
    case 'panda':
      pair((s) => canvas.drawCircle(at(s * 0.5, -0.42), r * 0.24, fill(f.ear)));
    case 'point':
    case 'fox':
    case 'owl':
      pair((s) {
        canvas.drawPath(
            Path()
              ..moveTo(at(s * 0.68, -0.8).dx, at(s * 0.68, -0.8).dy)
              ..lineTo(at(s * 0.66, -0.05).dx, at(s * 0.66, -0.05).dy)
              ..lineTo(at(s * 0.12, -0.45).dx, at(s * 0.12, -0.45).dy)
              ..close(),
            fill(f.ear));
      });
    case 'long':
      pair((s) {
        canvas.drawOval(Rect.fromCenter(center: at(s * 0.26, -0.62), width: r * 0.34, height: r * 0.9),
            fill(f.fur));
        canvas.drawOval(Rect.fromCenter(center: at(s * 0.26, -0.6), width: r * 0.16, height: r * 0.62),
            fill(f.ear));
      });
    case 'chick':
      for (final x in [-0.14, 0.0, 0.14]) {
        canvas.drawOval(
            Rect.fromCenter(center: at(x, -0.6), width: r * 0.12, height: r * 0.34), fill(f.ear));
      }
  }

  // shoulders and head
  canvas.drawOval(Rect.fromCenter(center: at(0, 1.05), width: r * 1.5, height: r * 0.9), fill(f.fur));
  canvas.drawOval(Rect.fromCenter(center: at(0, 0.08), width: r * 1.3, height: r * 1.16), fill(f.fur));
  if (f.kind == 'floppy') {
    pair((s) => canvas.drawOval(
        Rect.fromCenter(center: at(s * 0.62, 0.08), width: r * 0.34, height: r * 0.8), fill(f.ear)));
  }

  // muzzle or beak
  const ink = Color(0xFF2A2433);
  if (f.kind == 'chick' || f.kind == 'owl') {
    if (f.kind == 'owl') {
      pair((s) => canvas.drawCircle(at(s * 0.27, -0.04), r * 0.27, fill(const Color(0xFFF3E9FF))));
    }
    canvas.drawPath(
        Path()
          ..moveTo(at(-0.15, 0.16).dx, at(-0.15, 0.16).dy)
          ..lineTo(at(0.15, 0.16).dx, at(0.15, 0.16).dy)
          ..lineTo(at(0, 0.42).dx, at(0, 0.42).dy)
          ..close(),
        fill(f.muzzle));
  } else {
    if (f.kind == 'panda') {
      pair((s) => canvas.drawOval(
          Rect.fromCenter(center: at(s * 0.27, 0), width: r * 0.34, height: r * 0.4), fill(f.ear)));
    }
    canvas.drawOval(
        Rect.fromCenter(center: at(0, 0.36), width: r * 0.68, height: r * 0.46), fill(f.muzzle));
    canvas.drawOval(
        Rect.fromCenter(center: at(0, 0.24), width: r * 0.2, height: r * 0.14), fill(ink));
    canvas.drawArc(
        Rect.fromCenter(center: at(0, 0.34), width: r * 0.3, height: r * 0.2),
        0.3,
        2.5,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.05
          ..strokeCap = StrokeCap.round
          ..color = ink);
  }

  // eyes
  pair((s) {
    final e = at(s * 0.27, -0.03);
    canvas.drawCircle(e, r * 0.11, fill(f.kind == 'panda' ? Colors.white : ink));
    if (f.kind == 'panda') {
      canvas.drawCircle(e, r * 0.07, fill(ink));
    } else {
      canvas.drawCircle(e + Offset(r * 0.03, -r * 0.035), r * 0.035, fill(Colors.white));
    }
  });
  canvas.restore();
}

class RivalPainter extends CustomPainter {
  const RivalPainter(this.who);

  final int who;

  @override
  void paint(Canvas canvas, Size size) => drawRival(canvas, Offset.zero & size, who);

  @override
  bool shouldRepaint(RivalPainter old) => old.who != who;
}

/// The place behind the cards: the harbor, the forest, the desert or the city at night.
class SceneryPainter extends CustomPainter {
  const SceneryPainter(this.stop);

  final int stop;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final sky = AppConfig.sky[stop];
    canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: sky,
          ).createShader(Offset.zero & size));
    Paint white(double a) => Paint()..color = Colors.white.withValues(alpha: a);
    Paint black(double a) => Paint()..color = Colors.black.withValues(alpha: a);

    Path hills(double y, double amp, double waves, double phase) {
      final p = Path()..moveTo(0, h);
      for (var i = 0; i <= 60; i++) {
        final x = i / 60;
        p.lineTo(x * w, h * y + sin(x * waves * 2 * pi + phase) * h * amp);
      }
      return p
        ..lineTo(w, h)
        ..close();
    }

    switch (stop) {
      case 0:
        canvas.drawCircle(Offset(w * 0.82, h * 0.2), h * 0.09, white(0.16));
        // a sailing boat and three rows of waves
        for (final (x, k) in [(0.12, 1.0), (0.9, 0.6)]) {
          final b = Offset(w * x, h * 0.56);
          final u = h * 0.12 * k;
          canvas.drawPath(
              Path()
                ..moveTo(b.dx, b.dy - u * 1.9)
                ..lineTo(b.dx, b.dy - u * 0.25)
                ..lineTo(b.dx + u * 1.05, b.dy - u * 0.25)
                ..close()
                ..moveTo(b.dx - u * 0.1, b.dy - u * 1.6)
                ..lineTo(b.dx - u * 0.1, b.dy - u * 0.25)
                ..lineTo(b.dx - u * 0.75, b.dy - u * 0.25)
                ..close()
                ..moveTo(b.dx - u, b.dy - u * 0.12)
                ..lineTo(b.dx + u * 1.2, b.dy - u * 0.12)
                ..lineTo(b.dx + u * 0.8, b.dy + u * 0.3)
                ..lineTo(b.dx - u * 0.7, b.dy + u * 0.3)
                ..close(),
              white(0.14));
        }
        canvas.drawPath(hills(0.58, 0.012, 7, 0), white(0.07));
        canvas.drawPath(hills(0.72, 0.014, 6, 1.4), black(0.10));
        canvas.drawPath(hills(0.86, 0.016, 5, 2.6), black(0.12));
      case 1:
        // two rows of fir trees
        void firs(double y, double u, int n, Paint paint, double shift) {
          final p = Path();
          for (var i = 0; i < n; i++) {
            final x = w * (i + 0.5 + shift) / n;
            final k = u * (0.8 + 0.35 * ((i * 7) % 5) / 4);
            for (var t = 0; t < 3; t++) {
              final top = h * y - k * (2.0 - t * 0.5);
              final half = k * (0.36 + t * 0.16);
              p
                ..moveTo(x, top)
                ..lineTo(x + half, top + k * 0.85)
                ..lineTo(x - half, top + k * 0.85)
                ..close();
            }
          }
          canvas.drawPath(p, paint);
          canvas.drawRect(Rect.fromLTRB(0, h * y - u * 0.17, w, h), paint);
        }
        canvas.drawCircle(Offset(w * 0.16, h * 0.2), h * 0.08, white(0.14));
        firs(0.62, h * 0.16, 13, black(0.10), 0.2);
        firs(0.82, h * 0.2, 9, black(0.13), -0.1);
      case 2:
        canvas.drawCircle(Offset(w * 0.74, h * 0.3), h * 0.13, white(0.20));
        canvas.drawPath(hills(0.58, 0.05, 1.3, 0.5), white(0.08));
        canvas.drawPath(hills(0.72, 0.05, 1.1, 2.4), black(0.08));
        canvas.drawPath(hills(0.88, 0.04, 1.5, 4.2), black(0.10));
        for (final (x, k) in [(0.1, 1.0), (0.93, 0.75)]) {
          final u = h * 0.2 * k;
          final o = Offset(w * x, h * 0.72);
          final line = Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = u * 0.2
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..color = Colors.black.withValues(alpha: 0.16);
          canvas.drawPath(
              Path()
                ..moveTo(o.dx, o.dy)
                ..lineTo(o.dx, o.dy - u * 1.3)
                ..moveTo(o.dx, o.dy - u * 0.45)
                ..lineTo(o.dx + u * 0.42, o.dy - u * 0.45)
                ..lineTo(o.dx + u * 0.42, o.dy - u * 0.95)
                ..moveTo(o.dx, o.dy - u * 0.65)
                ..lineTo(o.dx - u * 0.4, o.dy - u * 0.65)
                ..lineTo(o.dx - u * 0.4, o.dy - u * 1.05),
              line);
        }
      default:
        final rnd = Random(8);
        for (var i = 0; i < 60; i++) {
          canvas.drawCircle(Offset(rnd.nextDouble() * w, rnd.nextDouble() * h * 0.5),
              h * (0.0015 + rnd.nextDouble() * 0.002), white(0.5));
        }
        canvas.drawCircle(Offset(w * 0.86, h * 0.17), h * 0.075, white(0.22));
        var x = 0.0;
        while (x < w) {
          final bw = w * (0.05 + rnd.nextDouble() * 0.05);
          final bh = h * (0.22 + rnd.nextDouble() * 0.28);
          final top = h * 0.86 - bh;
          canvas.drawRect(Rect.fromLTWH(x, top, bw * 0.94, h - top), black(0.22));
          for (var yy = top + h * 0.025; yy < h * 0.86; yy += h * 0.04) {
            for (var xx = x + bw * 0.14; xx < x + bw * 0.76; xx += bw * 0.26) {
              if (rnd.nextDouble() < 0.4) {
                canvas.drawRect(Rect.fromLTWH(xx, yy, bw * 0.13, h * 0.017),
                    Paint()..color = AppConfig.gold.withValues(alpha: 0.28));
              }
            }
          }
          x += bw;
        }
    }
  }

  @override
  bool shouldRepaint(SceneryPainter old) => old.stop != stop;
}
