import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../game/crazy.dart';
import 'tour_art.dart';

/// Playing cards drawn in code: suits are paths, so no image or font file is needed
/// (only the letters A 2..10 J Q K use the text font).

const Color kInkBlack = Color(0xFF1B1B1F);
const Color kInkRed = Color(0xFFD32F2F);
const Color kInkBlue = Color(0xFF1565C0);
const Color kInkGreen = Color(0xFF2E7D32);

/// The color of a suit. In the four-color deck every suit has its own color, which helps
/// people who cannot tell red from black well.
Color suitColor(int suit, bool fourColor) {
  if (fourColor) {
    switch (suit) {
      case 0:
        return kInkBlack;
      case 1:
        return kInkRed;
      case 2:
        return kInkBlue;
      default:
        return kInkGreen;
    }
  }
  return (suit == 1 || suit == 2) ? kInkRed : kInkBlack;
}

String rankLabel(int rank) {
  switch (rank) {
    case 1:
      return 'A';
    case 11:
      return 'J';
    case 12:
      return 'Q';
    case 13:
      return 'K';
    default:
      return '$rank';
  }
}

Path _heart() {
  return Path()
    ..moveTo(0.5, 0.94)
    ..cubicTo(0.06, 0.62, -0.04, 0.26, 0.24, 0.10)
    ..cubicTo(0.38, 0.03, 0.50, 0.12, 0.50, 0.26)
    ..cubicTo(0.50, 0.12, 0.62, 0.03, 0.76, 0.10)
    ..cubicTo(1.04, 0.26, 0.94, 0.62, 0.5, 0.94)
    ..close();
}

Path _spade() {
  final head = _heart().transform(Float64List.fromList([
    1, 0, 0, 0, //
    0, -0.82, 0, 0,
    0, 0, 1, 0,
    0, 0.88, 0, 1,
  ]));
  final stem = Path()
    ..moveTo(0.5, 0.60)
    ..lineTo(0.34, 0.98)
    ..lineTo(0.66, 0.98)
    ..close();
  return Path.combine(PathOperation.union, head, stem);
}

Path _club() {
  final p = Path()
    ..addOval(Rect.fromCircle(center: const Offset(0.5, 0.29), radius: 0.23))
    ..addOval(Rect.fromCircle(center: const Offset(0.26, 0.62), radius: 0.23))
    ..addOval(Rect.fromCircle(center: const Offset(0.74, 0.62), radius: 0.23));
  final stem = Path()
    ..moveTo(0.5, 0.50)
    ..lineTo(0.33, 0.98)
    ..lineTo(0.67, 0.98)
    ..close();
  return Path.combine(PathOperation.union, p, stem);
}

Path _diamond() {
  return Path()
    ..moveTo(0.5, 0.02)
    ..lineTo(0.88, 0.5)
    ..lineTo(0.5, 0.98)
    ..lineTo(0.12, 0.5)
    ..close();
}

final List<Path> _suitPaths = [_spade(), _heart(), _diamond(), _club()];

/// Draws suit [suit] inside [box].
void drawSuit(Canvas canvas, int suit, Rect box, Color color) {
  canvas.save();
  canvas.translate(box.left, box.top);
  canvas.scale(box.width, box.height);
  canvas.drawPath(_suitPaths[suit], Paint()..color = color);
  canvas.restore();
}

void _text(Canvas canvas, String text, Offset center, double size, Color color,
    {FontWeight weight = FontWeight.w800}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: 1.0,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
}

// Pip positions as (column 0..2, row 0..1) inside the pip area.
const double _l = 0.0, _c = 0.5, _r = 1.0;
final Map<int, List<Offset>> _pips = {
  1: [const Offset(_c, 0.5)],
  2: [const Offset(_c, 0.0), const Offset(_c, 1.0)],
  3: [const Offset(_c, 0.0), const Offset(_c, 0.5), const Offset(_c, 1.0)],
  4: [
    const Offset(_l, 0.0), const Offset(_r, 0.0),
    const Offset(_l, 1.0), const Offset(_r, 1.0),
  ],
  5: [
    const Offset(_l, 0.0), const Offset(_r, 0.0), const Offset(_c, 0.5),
    const Offset(_l, 1.0), const Offset(_r, 1.0),
  ],
  6: [
    const Offset(_l, 0.0), const Offset(_r, 0.0),
    const Offset(_l, 0.5), const Offset(_r, 0.5),
    const Offset(_l, 1.0), const Offset(_r, 1.0),
  ],
  7: [
    const Offset(_l, 0.0), const Offset(_r, 0.0), const Offset(_c, 0.25),
    const Offset(_l, 0.5), const Offset(_r, 0.5),
    const Offset(_l, 1.0), const Offset(_r, 1.0),
  ],
  8: [
    const Offset(_l, 0.0), const Offset(_r, 0.0), const Offset(_c, 0.25),
    const Offset(_l, 0.5), const Offset(_r, 0.5), const Offset(_c, 0.75),
    const Offset(_l, 1.0), const Offset(_r, 1.0),
  ],
  9: [
    const Offset(_l, 0.0), const Offset(_r, 0.0),
    const Offset(_l, 0.333), const Offset(_r, 0.333), const Offset(_c, 0.5),
    const Offset(_l, 0.667), const Offset(_r, 0.667),
    const Offset(_l, 1.0), const Offset(_r, 1.0),
  ],
  10: [
    const Offset(_l, 0.0), const Offset(_r, 0.0), const Offset(_c, 0.167),
    const Offset(_l, 0.333), const Offset(_r, 0.333),
    const Offset(_l, 0.667), const Offset(_r, 0.667), const Offset(_c, 0.833),
    const Offset(_l, 1.0), const Offset(_r, 1.0),
  ],
};

void _crown(Canvas canvas, Rect box, Color color, {bool pearls = false}) {
  final p = Path()
    ..moveTo(box.left, box.bottom)
    ..lineTo(box.left, box.top + box.height * 0.25)
    ..lineTo(box.left + box.width * 0.25, box.top + box.height * 0.6)
    ..lineTo(box.center.dx, box.top)
    ..lineTo(box.right - box.width * 0.25, box.top + box.height * 0.6)
    ..lineTo(box.right, box.top + box.height * 0.25)
    ..lineTo(box.right, box.bottom)
    ..close();
  canvas.drawPath(p, Paint()..color = color);
  if (pearls) {
    for (final dx in [0.0, 0.5, 1.0]) {
      canvas.drawCircle(Offset(box.left + box.width * dx, box.top + box.height * (dx == 0.5 ? -0.02 : 0.2)),
          box.width * 0.07, Paint()..color = color);
    }
  }
}

/// Draws one card face up or face down into [r]. Cards that have a power under [rules] carry
/// its sign.
void drawCard(Canvas canvas, Rect r, int card,
    {bool faceUp = true, bool fourColor = false, double shadow = 1.0, Rules? rules}) {
  final radius = Radius.circular(r.width * 0.09);
  final rr = RRect.fromRectAndRadius(r, radius);
  if (shadow > 0) {
    canvas.drawRRect(rr.shift(Offset(0, r.width * 0.02)),
        Paint()..color = Colors.black.withValues(alpha: 0.28 * shadow));
  }
  if (!faceUp) {
    _drawBack(canvas, rr);
    return;
  }
  canvas.drawRRect(rr, Paint()..color = const Color(0xFFFFFEF9));
  canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.0, r.width * 0.012)
        ..color = const Color(0xFFB9B4A6));

  final suit = suitOf(card);
  final rank = rankOf(card);
  final color = suitColor(suit, fourColor);
  final w = r.width;
  final h = r.height;

  // Corner index: rank and suit, top left (and bottom right, turned around).
  void index(bool top) {
    canvas.save();
    if (!top) {
      canvas.translate(r.center.dx, r.center.dy);
      canvas.rotate(pi);
      canvas.translate(-r.center.dx, -r.center.dy);
    }
    final fs = rank == 10 ? w * 0.2 : w * 0.25;
    _text(canvas, rankLabel(rank), Offset(r.left + w * 0.165, r.top + h * 0.085), fs, color);
    drawSuit(canvas, suit,
        Rect.fromCenter(center: Offset(r.left + w * 0.165, r.top + h * 0.215), width: w * 0.17, height: w * 0.17),
        color);
    canvas.restore();
  }

  index(true);
  index(false);
  if (rules != null && rules.hasPower(rank)) {
    drawPower(canvas, Offset(r.left + w * 0.165, r.top + h * 0.365), w * 0.12, rank);
  }

  // Middle.
  final area = Rect.fromLTRB(r.left + w * 0.36, r.top + h * 0.17, r.right - w * 0.36, r.bottom - h * 0.17);
  if (rank == 1) {
    drawSuit(canvas, suit,
        Rect.fromCenter(center: r.center, width: w * 0.5, height: w * 0.5), color);
  } else if (rank <= 10) {
    final pip = w * 0.2;
    for (final o in _pips[rank]!) {
      final c = Offset(area.left + area.width * o.dx, area.top + area.height * o.dy);
      drawSuit(canvas, suit, Rect.fromCenter(center: c, width: pip, height: pip), color);
    }
  } else {
    // Jack, queen, king: a framed panel with a crown and the letter.
    final panel = Rect.fromLTRB(r.left + w * 0.30, r.top + h * 0.15, r.right - w * 0.30, r.bottom - h * 0.15);
    final prr = RRect.fromRectAndRadius(panel, Radius.circular(w * 0.05));
    canvas.drawRRect(
        prr,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.10), color.withValues(alpha: 0.22)],
          ).createShader(panel));
    canvas.drawRRect(
        prr,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.0, w * 0.012)
          ..color = color.withValues(alpha: 0.7));
    const gold = Color(0xFFE0A100);
    if (rank == 13) {
      _crown(canvas, Rect.fromCenter(center: Offset(panel.center.dx, panel.top + h * 0.1), width: w * 0.26, height: h * 0.1), gold);
    } else if (rank == 12) {
      _crown(canvas, Rect.fromCenter(center: Offset(panel.center.dx, panel.top + h * 0.1), width: w * 0.26, height: h * 0.1), gold, pearls: true);
    } else {
      drawSuit(canvas, suit,
          Rect.fromCenter(center: Offset(panel.center.dx, panel.top + h * 0.09), width: w * 0.14, height: w * 0.14), gold);
    }
    _text(canvas, rankLabel(rank), panel.center, w * 0.46, color);
    drawSuit(canvas, suit,
        Rect.fromCenter(center: Offset(panel.center.dx, panel.bottom - h * 0.09), width: w * 0.17, height: w * 0.17),
        color);
  }
}

void _drawBack(Canvas canvas, RRect rr) {
  final r = rr.outerRect;
  canvas.drawRRect(rr, Paint()..color = const Color(0xFFFFFEF9));
  final inner = RRect.fromRectAndRadius(r.deflate(r.width * 0.055), Radius.circular(r.width * 0.06));
  canvas.save();
  canvas.clipRRect(inner);
  canvas.drawRect(
      r,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF8E3FC4), Color(0xFF4A1F8A)],
        ).createShader(r));
  final line = Paint()
    ..color = Colors.white.withValues(alpha: 0.22)
    ..strokeWidth = max(1.0, r.width * 0.016);
  final step = r.width * 0.16;
  for (double d = -r.height; d < r.width + r.height; d += step) {
    canvas.drawLine(Offset(r.left + d, r.top), Offset(r.left + d + r.height, r.bottom), line);
    canvas.drawLine(Offset(r.left + d, r.bottom), Offset(r.left + d + r.height, r.top), line);
  }
  canvas.drawCircle(r.center, r.width * 0.2, Paint()..color = const Color(0xFF3A1670));
  canvas.drawCircle(
      r.center,
      r.width * 0.2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.0, r.width * 0.02)
        ..color = Colors.white.withValues(alpha: 0.55));
  _text(canvas, '8', r.center, r.width * 0.28, const Color(0xFFFFD54F));
  canvas.restore();
  canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.0, r.width * 0.012)
        ..color = const Color(0xFFB9B4A6));
}

/// An empty place: a faint outline, with a suit sign for the foundations.
void drawSlot(Canvas canvas, Rect r, {int? suit, bool recycle = false}) {
  final rr = RRect.fromRectAndRadius(r, Radius.circular(r.width * 0.09));
  canvas.drawRRect(rr, Paint()..color = Colors.black.withValues(alpha: 0.14));
  canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.5, r.width * 0.02)
        ..color = Colors.white.withValues(alpha: 0.30));
  if (suit != null) {
    drawSuit(canvas, suit, Rect.fromCenter(center: r.center, width: r.width * 0.42, height: r.width * 0.42),
        Colors.white.withValues(alpha: 0.30));
  }
  if (recycle) {
    final c = r.center;
    final rad = r.width * 0.2;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r.width * 0.05
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.6);
    canvas.drawArc(Rect.fromCircle(center: c, radius: rad), -0.6, 4.8, false, p);
    final tip = Offset(c.dx + rad * cos(-0.6), c.dy + rad * sin(-0.6));
    final head = Path()
      ..moveTo(tip.dx + rad * 0.5, tip.dy - rad * 0.05)
      ..lineTo(tip.dx - rad * 0.05, tip.dy - rad * 0.55)
      ..lineTo(tip.dx - rad * 0.2, tip.dy + rad * 0.3)
      ..close();
    canvas.drawPath(head, Paint()..color = Colors.white.withValues(alpha: 0.6));
  }
}
