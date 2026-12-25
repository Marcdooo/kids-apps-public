import 'dart:math';

import 'package:flutter/material.dart';

/// How the child in the picture feels.
enum Mood { play, win, lose }

const List<Color> balloonColors = [
  Color(0xFFFF5252),
  Color(0xFFFFA726),
  Color(0xFFFFD740),
  Color(0xFF66BB6A),
  Color(0xFF42A5F5),
  Color(0xFFAB47BC),
  Color(0xFFEC407A),
];

/// A child on a green hill holding a bunch of balloons. Each wrong letter pops one.
/// [left] balloons are still there (the first [left] of [lives] places), [popIndex] is the one
/// that pops while [pop] runs from 0 to 1.
class BalloonPainter extends CustomPainter {
  BalloonPainter({
    required this.lives,
    required this.left,
    required this.mood,
    this.popIndex = -1,
    Animation<double>? pop,
  })  : _pop = pop,
        super(repaint: pop);

  final int lives;
  final int left;
  final Mood mood;
  final int popIndex;
  final Animation<double>? _pop;

  /// Where the strings meet (the child's raised hand).
  static Offset hand(Size size) => Offset(size.width * 0.5 + size.height * 0.07, size.height * 0.90 - size.height * 0.36);

  static double balloonRadius(Size size) => min(size.height * 0.07, size.width * 0.085);

  /// The middle of balloon [i] of [lives].
  static Offset balloonCenter(int i, int lives, Size size) {
    final t = lives <= 1 ? 0.5 : i / (lives - 1);
    final angle = (-62 + 124 * t) * pi / 180;
    final base = min(size.height * 0.40, size.width * 0.30);
    final length = base * (i.isEven ? 1.0 : 0.86);
    return hand(size) + Offset(sin(angle), -cos(angle)) * length;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    _hill(canvas, w, h);
    final h0 = hand(size);
    final r = balloonRadius(size);

    // strings first, balloons over them
    for (var i = 0; i < lives; i++) {
      if (i >= left) continue;
      final c = balloonCenter(i, lives, size);
      final knot = c + Offset(0, r * 1.02);
      final mid = Offset((knot.dx + h0.dx) / 2 + (i.isEven ? 4 : -4), (knot.dy + h0.dy) / 2);
      final path = Path()
        ..moveTo(knot.dx, knot.dy)
        ..quadraticBezierTo(mid.dx, mid.dy, h0.dx, h0.dy);
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF455A64)
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.2, h * 0.004),
      );
    }
    _child(canvas, w, h);
    for (var i = 0; i < lives; i++) {
      if (i >= left) continue;
      _balloon(canvas, balloonCenter(i, lives, size), r, balloonColors[i % balloonColors.length]);
    }
    final t = _pop?.value ?? 1.0;
    if (popIndex >= 0 && popIndex < lives && t < 1.0) {
      _burst(canvas, balloonCenter(popIndex, lives, size), r, balloonColors[popIndex % balloonColors.length], t);
    }
    if (mood == Mood.win) _confetti(canvas, w, h);
  }

  void _hill(Canvas canvas, double w, double h) {
    final ground = h * 0.90;
    canvas.drawOval(
      Rect.fromLTRB(-w * 0.2, ground - h * 0.06, w * 1.2, h * 1.25),
      Paint()..color = const Color(0xFF7BCB5B),
    );
    canvas.drawOval(
      Rect.fromLTRB(-w * 0.2, ground - h * 0.06, w * 1.2, h * 1.25),
      Paint()
        ..color = const Color(0xFF5CAE3E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = h * 0.012,
    );
    // a few flowers
    final rnd = Random(7);
    for (var i = 0; i < 6; i++) {
      final x = w * (0.08 + 0.84 * (i / 5)) + rnd.nextDouble() * 6;
      final y = ground + h * (0.03 + 0.05 * rnd.nextDouble());
      canvas.drawCircle(Offset(x, y), h * 0.011, Paint()..color = balloonColors[(i * 2) % balloonColors.length]);
      canvas.drawCircle(Offset(x, y), h * 0.0045, Paint()..color = Colors.white);
    }
  }

  void _child(Canvas canvas, double w, double h) {
    final cx = w * 0.5;
    final g = h * 0.90;
    final skin = Paint()..color = const Color(0xFFFFCC99);
    final shirt = Paint()..color = const Color(0xFF26A69A);
    final pants = Paint()..color = const Color(0xFF3949AB);
    final shoe = Paint()..color = const Color(0xFF5D4037);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // legs and shoes
    for (final dx in [-0.028, 0.028]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(cx + dx * h - h * 0.017, g - h * 0.09, h * 0.034, h * 0.09), Radius.circular(h * 0.01)),
        pants,
      );
      canvas.drawOval(Rect.fromCenter(center: Offset(cx + dx * h + dx * h * 0.3, g), width: h * 0.058, height: h * 0.026), shoe);
    }
    // body
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(cx - h * 0.058, g - h * 0.21, h * 0.116, h * 0.135), Radius.circular(h * 0.03)),
      shirt,
    );
    // arms: the left one hangs, the right one holds the strings
    line
      ..color = const Color(0xFFFFCC99)
      ..strokeWidth = h * 0.024;
    canvas.drawLine(Offset(cx - h * 0.05, g - h * 0.19), Offset(cx - h * 0.075, g - h * 0.10), line);
    final handPos = Offset(cx + h * 0.07, g - h * 0.36);
    if (mood == Mood.win) {
      canvas.drawLine(Offset(cx - h * 0.05, g - h * 0.19), Offset(cx - h * 0.11, g - h * 0.30), line);
    }
    canvas.drawLine(Offset(cx + h * 0.05, g - h * 0.19), handPos, line);
    canvas.drawCircle(handPos, h * 0.016, skin);
    canvas.drawCircle(Offset(cx - h * 0.075, g - h * 0.10), h * 0.014, skin);

    // head
    final hr = h * 0.068;
    final head = Offset(cx, g - h * 0.21 - hr * 0.8);
    canvas.drawCircle(head, hr, skin);
    // hair
    canvas.drawArc(
      Rect.fromCircle(center: head, radius: hr * 1.04),
      pi * 1.02,
      pi * 0.96,
      true,
      Paint()..color = const Color(0xFF6D4C41),
    );
    // eyes
    final eye = Paint()..color = const Color(0xFF263238);
    canvas.drawCircle(head + Offset(-hr * 0.38, -hr * 0.02), hr * 0.1, eye);
    canvas.drawCircle(head + Offset(hr * 0.38, -hr * 0.02), hr * 0.1, eye);
    // cheeks
    final cheek = Paint()..color = const Color(0x55FF5252);
    canvas.drawCircle(head + Offset(-hr * 0.6, hr * 0.3), hr * 0.16, cheek);
    canvas.drawCircle(head + Offset(hr * 0.6, hr * 0.3), hr * 0.16, cheek);
    // mouth
    final mouth = Paint()
      ..color = const Color(0xFF263238)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = max(1.5, hr * 0.12);
    final mc = head + Offset(0, hr * 0.42);
    if (mood == Mood.lose) {
      canvas.drawArc(Rect.fromCenter(center: mc + Offset(0, hr * 0.2), width: hr * 0.6, height: hr * 0.4), pi * 1.1, pi * 0.8, false, mouth);
      // a tear
      canvas.drawOval(
        Rect.fromCenter(center: head + Offset(-hr * 0.48, hr * 0.28), width: hr * 0.12, height: hr * 0.2),
        Paint()..color = const Color(0xFF4FC3F7),
      );
    } else if (mood == Mood.win || left > 2) {
      canvas.drawArc(Rect.fromCenter(center: mc, width: hr * 0.7, height: hr * 0.5), pi * 0.1, pi * 0.8, false, mouth);
    } else {
      canvas.drawOval(Rect.fromCenter(center: mc + Offset(0, hr * 0.05), width: hr * 0.22, height: hr * 0.28), Paint()..color = const Color(0xFF263238));
    }
  }

  void _balloon(Canvas canvas, Offset c, double r, Color color) {
    final body = Rect.fromCenter(center: c, width: r * 1.8, height: r * 2.1);
    canvas.drawOval(
      body,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.5),
          radius: 1.0,
          colors: [Color.lerp(color, Colors.white, 0.45)!, color, Color.lerp(color, Colors.black, 0.2)!],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(body),
    );
    // knot
    final k = c + Offset(0, r * 1.02);
    canvas.drawPath(
      Path()
        ..moveTo(k.dx, k.dy - r * 0.05)
        ..lineTo(k.dx - r * 0.14, k.dy + r * 0.14)
        ..lineTo(k.dx + r * 0.14, k.dy + r * 0.14)
        ..close(),
      Paint()..color = Color.lerp(color, Colors.black, 0.25)!,
    );
    // shine
    canvas.drawOval(
      Rect.fromCenter(center: c + Offset(-r * 0.4, -r * 0.5), width: r * 0.28, height: r * 0.5),
      Paint()..color = const Color(0x88FFFFFF),
    );
  }

  void _burst(Canvas canvas, Offset c, double r, Color color, double t) {
    final alpha = (1 - t).clamp(0.0, 1.0);
    final paint = Paint()
      ..color = color.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(2.0, r * 0.14)
      ..strokeCap = StrokeCap.round;
    for (var k = 0; k < 10; k++) {
      final a = k * 2 * pi / 10 + 0.2;
      final from = c + Offset(cos(a), sin(a)) * (r * (0.8 + 0.7 * t));
      final to = c + Offset(cos(a), sin(a)) * (r * (1.3 + 1.1 * t));
      canvas.drawLine(from, to, paint);
    }
    canvas.drawCircle(c, r * (1.0 + 0.5 * t), Paint()..color = color.withValues(alpha: alpha * 0.25));
  }

  void _confetti(Canvas canvas, double w, double h) {
    final rnd = Random(11);
    for (var i = 0; i < 26; i++) {
      final x = w * rnd.nextDouble();
      final y = h * 0.62 * rnd.nextDouble();
      final paint = Paint()..color = balloonColors[i % balloonColors.length];
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(rnd.nextDouble() * pi);
      canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: h * 0.022, height: h * 0.011), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(BalloonPainter old) =>
      old.lives != lives || old.left != left || old.mood != mood || old.popIndex != popIndex || old._pop != _pop;
}
