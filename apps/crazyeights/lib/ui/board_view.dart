import 'dart:math';

import 'package:flutter/material.dart';

import '../core/app_config.dart';
import '../game/crazy.dart';
import 'card_art.dart';
import 'tour_art.dart';

/// Something on the table that can be tapped or picked with the remote.
class Spot {
  const Spot(this.zone, [this.index = 0]);

  /// 'hand' or 'stock'.
  final String zone;

  /// The number of the card in the hand.
  final int index;

  @override
  bool operator ==(Object other) =>
      other is Spot && other.zone == zone && other.index == index;

  @override
  int get hashCode => Object.hash(zone, index);
}

/// Where everything sits on the table, for a given board size and game. The painter and
/// the touch handling both use it, so what you see is what you tap.
///
/// The opponents sit side by side at the top, the stock and the discard pile in the middle and
/// your hand at the bottom.
class BoardLayout {
  BoardLayout(this.size, this.game) {
    final w = size.width;
    final h = size.height;
    cw = min(w * 0.95 / 7.1, h / 5.0);
    ch = cw * 1.4;
    ow = cw * 0.62;
    oh = ow * 1.4;
    margin = cw * 0.05;
    raise = cw * 0.28;
    handTop = h - ch - margin;
    cx = w / 2;
    final topZone = margin + oh + cw * 0.5;
    final bottomZone = handTop - raise - margin;
    cy = (topZone + bottomZone) / 2;
  }

  final Size size;
  final Crazy game;

  late final double cw;
  late final double ch;
  late final double ow;
  late final double oh;
  late final double margin;
  late final double raise;
  late final double handTop;
  late final double cx;
  late final double cy;

  int get _n => game.hands[0].length;

  /// The x position of the left edge of every card of your hand.
  late final List<double> _xs = () {
    final n = _n;
    if (n == 0) return <double>[];
    var step = cw * 0.5;
    if (n > 1) step = min(step, (size.width * 0.96 - cw) / (n - 1));
    final total = cw + (n - 1) * step;
    final x = (size.width - total) / 2;
    return [for (var i = 0; i < n; i++) x + i * step];
  }();

  /// The place of card number [i] of your hand (not raised).
  Rect handRect(int i) => Rect.fromLTWH(_xs[i], handTop, cw, ch);

  Rect get stockRect => Rect.fromCenter(center: Offset(cx - cw * 0.75, cy), width: cw, height: ch);

  Rect get discardRect => Rect.fromCenter(center: Offset(cx + cw * 0.75, cy), width: cw, height: ch);

  /// The badge that shows the suit that has to be played, next to the discard pile.
  Rect get suitRect {
    final d = cw * 0.62;
    return Rect.fromCenter(
        center: Offset(discardRect.right + d * 0.75, discardRect.center.dy), width: d, height: d);
  }

  /// The part of the top edge that belongs to opponent [p] (1..3), who sit from left to right.
  Rect seat(int p) {
    final n = game.players - 1;
    final w = size.width / n;
    final used = min(w * 0.96, cw * 4.4);
    return Rect.fromLTWH(w * (p - 1) + (w - used) / 2, margin, used, oh + cw * 0.4);
  }

  /// The face of opponent [p].
  Rect face(int p) {
    final s = seat(p);
    final d = min(oh, s.width * 0.3);
    return Rect.fromLTWH(s.left, s.top + (oh - d) / 2, d, d);
  }

  /// The places of the cards of opponent [p]. Face down they are a tight fan; face up (at the
  /// end of a hand) they are spread out.
  List<Rect> oppRects(int p, bool faceUp) {
    final n = game.hands[p].length;
    if (n == 0) return [];
    final left = face(p).right + cw * 0.12;
    final room = seat(p).right - left - ow;
    final step = min(ow * (faceUp ? 0.62 : 0.3), room / max(1, n - 1));
    return [for (var i = 0; i < n; i++) Rect.fromLTWH(left + i * step, margin, ow, oh)];
  }

  /// The name tag of opponent [p], under the face and the cards.
  Rect label(int p) {
    final s = seat(p);
    return Rect.fromLTWH(s.left, margin + oh + cw * 0.07, min(s.width, cw * 1.9), cw * 0.32);
  }

  /// What is at [p]: a card of your hand or the stock. Null for the table.
  Spot? spotAt(Offset p) {
    for (var i = _n - 1; i >= 0; i--) {
      final r = handRect(i);
      final hit = Rect.fromLTRB(r.left, r.top - raise, r.right, r.bottom + margin * 2);
      if (hit.contains(p)) return Spot('hand', i);
    }
    if (stockRect.inflate(margin).contains(p)) return const Spot('stock');
    return null;
  }
}

/// Draws the table. All state comes from the arguments, so a test can paint any position.
class BoardPainter extends CustomPainter {
  BoardPainter({
    required this.game,
    required this.fourColor,
    required this.names,
    this.fontFamily,
    this.hint,
    this.cursor,
    this.repaint,
  }) : super(repaint: repaint);

  final Crazy game;
  final bool fourColor;

  /// The names of the players (you first).
  final List<String> names;

  /// The font of the name tags (the font of the rest of the app when null).
  final String? fontFamily;

  /// What the hint points at, and the remote's cursor.
  final Hint? hint;
  final Spot? cursor;
  final Listenable? repaint;

  @override
  void paint(Canvas canvas, Size size) {
    final lay = BoardLayout(size, game);
    final reveal = game.handOver;

    final rules = game.rules;

    // The opponents: a face, a name with the number of cards, and the cards.
    for (var p = 1; p < game.players; p++) {
      final opp = game.hands[p];
      final rects = lay.oppRects(p, reveal);
      for (var i = 0; i < rects.length; i++) {
        if (reveal) {
          drawCard(canvas, rects[i], opp[i], fourColor: fourColor, shadow: 0.7, rules: rules);
        } else {
          drawCard(canvas, rects[i], 0, faceUp: false, shadow: 0.6);
        }
      }
      final face = lay.face(p);
      final active = game.turn == p && !reveal;
      if (active) {
        canvas.drawCircle(
            face.center, face.width / 2 + lay.cw * 0.05, Paint()..color = AppConfig.gold);
      }
      drawRival(canvas, face, rules.rivals[p - 1]);
      _tag(canvas, lay.label(p), '${names[p]}  ${opp.length}', active);
    }
    if (game.players > 2 && !reveal) _direction(canvas, lay);

    // The stock and the discard pile.
    final stock = lay.stockRect;
    if (!game.canDraw) {
      drawSlot(canvas, stock);
    } else {
      drawCard(canvas, stock, 0, faceUp: false);
      final t = Rect.fromCenter(
          center: Offset(stock.center.dx, stock.bottom - lay.cw * 0.2),
          width: lay.cw * 0.6,
          height: lay.cw * 0.28);
      // the cards of the twos wait on the stock
      if (game.pending > 0) {
        _tag(canvas, t.inflate(lay.cw * 0.07), '+${game.pending}', true);
      } else {
        _tag(canvas, t, '${game.stock.length}', false);
      }
    }
    final disc = lay.discardRect;
    if (game.discards.length > 1) {
      drawCard(canvas, disc.shift(Offset(-lay.cw * 0.07, 0)), game.discards[game.discards.length - 2],
          fourColor: fourColor, shadow: 0.5, rules: rules);
    }
    drawCard(canvas, disc, game.discards.last, fourColor: fourColor, rules: rules);

    // The suit that has to be played.
    final badge = lay.suitRect;
    final named = game.suit != suitOf(game.top);
    canvas.drawOval(badge, Paint()..color = Colors.white);
    canvas.drawOval(
        badge,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(2.0, lay.cw * (named ? 0.07 : 0.03))
          ..color = named ? AppConfig.gold : Colors.black38);
    drawSuit(canvas, game.suit, badge.deflate(badge.width * 0.2), suitColor(game.suit, fourColor));

    // Your hand: what cannot be played now is dimmed on your turn.
    final hand = game.hands[0];
    final h = hint;
    final myTurn = game.turn == 0 && !game.handOver;
    for (var i = 0; i < hand.length; i++) {
      final c = hand[i];
      var r = lay.handRect(i);
      final hinted = h != null && h.kind == 'card' && h.card == c;
      if (hinted) r = r.shift(Offset(0, -lay.raise * 0.6));
      drawCard(canvas, r, c, fourColor: fourColor, rules: rules);
      if (myTurn && !game.canPlay(c)) {
        canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(r.width * 0.09)),
            Paint()..color = Colors.black.withValues(alpha: 0.32));
      }
      if (c == game.lastDrawn) {
        final dot = Offset(r.right - lay.cw * 0.17, r.top + lay.cw * 0.17);
        canvas.drawCircle(dot, lay.cw * 0.085, Paint()..color = Colors.black.withValues(alpha: 0.4));
        canvas.drawCircle(dot, lay.cw * 0.065, Paint()..color = AppConfig.gold);
      }
      if (hinted) _ring(canvas, r, const Color(0xFF29B6F6), max(3.0, lay.cw * 0.05), lay);
    }
    if (h != null && h.kind == 'stock') {
      _ring(canvas, stock, const Color(0xFF29B6F6), max(3.0, lay.cw * 0.05), lay);
    }
    final cur = cursor;
    if (cur != null) {
      Rect? r;
      if (cur.zone == 'stock') r = stock;
      if (cur.zone == 'hand' && cur.index >= 0 && cur.index < hand.length) {
        r = lay.handRect(cur.index);
        if (h != null && h.kind == 'card' && h.card == hand[cur.index]) {
          r = r.shift(Offset(0, -lay.raise * 0.6));
        }
      }
      if (r != null) _ring(canvas, r, Colors.white, max(3.0, lay.cw * 0.045), lay);
    }
  }

  /// Two arrows around the piles that show which way the turn goes.
  void _direction(Canvas canvas, BoardLayout lay) {
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = lay.cw * 0.05
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white.withValues(alpha: 0.5);
    final rx = lay.cw * 2.35;
    final ry = lay.ch * 0.5;
    for (final side in [0.0, pi]) {
      final box = Rect.fromCenter(center: Offset(lay.cx, lay.cy), width: rx * 2, height: ry * 2);
      canvas.drawArc(box, side - 0.6, 1.2, false, line);
      // the opponents sit from left to right, so the turn goes clockwise
      final a = side + 0.6 * game.direction;
      final tip = Offset(lay.cx + rx * cos(a), lay.cy + ry * sin(a));
      final way = atan2(ry * cos(a), -rx * sin(a)) + (game.direction > 0 ? 0 : pi);
      final u = lay.cw * 0.17;
      canvas.drawPath(
          Path()
            ..moveTo(tip.dx + u * cos(way + 2.5), tip.dy + u * sin(way + 2.5))
            ..lineTo(tip.dx, tip.dy)
            ..lineTo(tip.dx + u * cos(way - 2.5), tip.dy + u * sin(way - 2.5)),
          line);
    }
  }

  void _ring(Canvas canvas, Rect r, Color color, double width, BoardLayout lay) {
    canvas.drawRRect(
        RRect.fromRectAndRadius(r.inflate(width * 0.4), Radius.circular(lay.cw * 0.11)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = color);
  }

  void _tag(Canvas canvas, Rect r, String text, bool active) {
    final rr = RRect.fromRectAndRadius(r, Radius.circular(r.height / 2));
    canvas.drawRRect(
        rr, Paint()..color = (active ? AppConfig.gold : Colors.black.withValues(alpha: 0.35)));
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: r.height * 0.62,
          fontFamily: fontFamily,
          fontWeight: FontWeight.w700,
          color: active ? Colors.black87 : Colors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: r.width - r.height * 0.6);
    tp.paint(canvas, Offset(r.center.dx - tp.width / 2, r.center.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(BoardPainter old) => true;
}
