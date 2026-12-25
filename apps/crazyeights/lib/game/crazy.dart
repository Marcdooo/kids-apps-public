import 'dart:math';

import 'rules.dart';

export 'rules.dart';

/// Cards are numbers 0..51: suit = card ~/ 13 (0 spades, 1 hearts, 2 diamonds, 3 clubs),
/// rank = card % 13 + 1 (1 = ace ... 13 = king). Eights are wild.
int suitOf(int card) => (card % 52) ~/ 13;
int rankOf(int card) => card % 13 + 1;

/// Is the card an eight (it can be played on anything and names the next suit)?
bool isEight(int card) => rankOf(card) == 8;

/// Points of a card left in a hand at the end: eight 50, ace 1, number cards their number,
/// face cards 10.
int valueOf(int card) {
  final r = rankOf(card);
  if (r == 8) return 50;
  return min(r, 10);
}

/// Display order: suit by suit, low to high.
int byDisplay(int a, int b) {
  final s = suitOf(a).compareTo(suitOf(b));
  return s != 0 ? s : rankOf(a).compareTo(rankOf(b));
}

enum Phase { play, handEnd, gameEnd }

/// How often the discard pile is shuffled back into the stock in one hand. Without an end, four
/// players who hold nearly all cards could pass the last few around for ever.
const int kRefills = 2;

/// A power that was just used: 'draw' (count = cards to take), 'skip', 'reverse' or 'swap'.
/// [target] is the player it hit (the one skipped, or whose hand was swapped).
class Power {
  const Power(this.kind, {this.target = -1, this.count = 0});

  final String kind;
  final int target;
  final int count;
}

/// How a hand ended.
class HandResult {
  const HandResult({
    required this.winner,
    required this.points,
    required this.blocked,
    required this.left,
  });

  /// The seat that won (0 is you), -1 for nobody (a blocked game with the same points).
  final int winner;

  /// The points the winner scores.
  final int points;

  /// The hand ended because nobody could play or draw any more.
  final bool blocked;

  /// The card points left in the hands, seat by seat.
  final List<int> left;

  bool get draw => winner < 0;
}

/// A move the computer suggests: 'card' to play (with [suit] to name when it is an eight),
/// 'stock' to draw a card, 'pass'.
class Hint {
  const Hint(this.kind, [this.card, this.suit]);

  final String kind;
  final int? card;
  final int? suit;
}

/// A game of Crazy Eights: the player (seat 0) against one to three opponents.
class Crazy {
  Crazy._({
    required this.rules,
    required this.hands,
    required this.stock,
    required this.discards,
    required this.scores,
    required this.handNo,
    required this.phase,
    required this.turn,
    required this.passes,
    required this.suit,
    this.direction = 1,
    this.pending = 0,
    this.refills = 0,
    required Random random,
  }) : _random = random;

  /// A new game (or the first hand of one that goes on).
  factory Crazy.start(Rules rules, Random random, {int handNo = 0, List<int>? scores}) {
    final g = Crazy._(
      rules: rules,
      hands: [for (var p = 0; p < rules.players; p++) <int>[]],
      stock: [],
      discards: [],
      scores: List.of(scores ?? List.filled(rules.players, 0)),
      handNo: handNo,
      phase: Phase.play,
      turn: 0,
      passes: 0,
      suit: 0,
      random: random,
    );
    g._deal();
    return g;
  }

  /// A game in a known state (tests, store pictures).
  factory Crazy.custom({
    required Rules rules,
    required List<List<int>> hands,
    required List<int> stock,
    required List<int> discards,
    int? suit,
    List<int>? scores,
    int handNo = 0,
    Phase phase = Phase.play,
    int turn = 0,
    int passes = 0,
    int direction = 1,
    int pending = 0,
    Random? random,
  }) =>
      Crazy._(
        rules: rules,
        hands: [for (final h in hands) List.of(h)],
        stock: List.of(stock),
        discards: List.of(discards),
        scores: List.of(scores ?? List.filled(rules.players, 0)),
        handNo: handNo,
        phase: phase,
        turn: turn,
        passes: passes,
        suit: suit ?? suitOf(discards.last),
        direction: direction,
        pending: pending,
        random: random ?? Random(),
      );

  final Rules rules;
  final Random _random;

  /// The cards of every player (kept in display order).
  final List<List<int>> hands;

  /// The cards to draw from (the next card is the last one) and the discard pile (the top
  /// card is the last one).
  final List<int> stock;
  final List<int> discards;
  final List<int> scores;

  /// Hands played before this one. The players take turns to start.
  int handNo;
  Phase phase;
  int turn;

  /// How many players passed in a row (everybody means the hand is blocked).
  int passes;

  /// The suit that has to be played: the suit of the top card, or the one named for an eight.
  int suit;

  /// 1 when the turn goes around clockwise, -1 the other way.
  int direction;

  /// Cards the player to move has to take because of twos (0 for none).
  int pending;

  /// How often the discard pile was shuffled back in this hand.
  int refills;

  HandResult? result;

  /// The power of the last card that was played, null when it had none.
  Power? power;

  /// The last card a player drew, -1 when none (to show it).
  int lastDrawn = -1;

  // ------------------------------------------------------------ questions

  int get top => discards.last;

  bool get handOver => phase == Phase.handEnd || phase == Phase.gameEnd;

  /// Can [card] be played on the pile now?
  bool canPlay(int card) => pending > 0
      ? rankOf(card) == 2
      : isEight(card) || suitOf(card) == suit || rankOf(card) == rankOf(top);

  int get players => hands.length;

  /// The player [steps] turns after seat [p].
  int after(int p, [int steps = 1]) => (p + direction * steps) % players;

  /// The cards of seat [p] that can be played now.
  List<int> playable(int p) => [for (final c in hands[p]) if (canPlay(c)) c];

  /// Is there a card to draw (the discard pile below the top card is shuffled back when the
  /// stock is empty, but only [kRefills] times)?
  bool get canDraw =>
      pending > 0 || stock.isNotEmpty || (discards.length > 1 && refills < kRefills);

  /// Does the player to move have to draw (nothing can be played)?
  bool mustDraw(int p) => !handOver && turn == p && playable(p).isEmpty && canDraw;

  /// Does the player to move have to pass (nothing to play and nothing to draw)?
  bool mustPass(int p) => !handOver && turn == p && playable(p).isEmpty && !canDraw;

  /// The opponent of seat [p] with the fewest cards (the next one in turn order when equal).
  int shortest(int p) {
    var best = after(p);
    for (var i = 2; i < players; i++) {
      final q = after(p, i);
      if (hands[q].length < hands[best].length) best = q;
    }
    return best;
  }

  int points(int p) => hands[p].fold(0, (a, c) => a + valueOf(c));

  // ------------------------------------------------------------ dealing

  void _deal() {
    final deck = List<int>.generate(52, (i) => i)..shuffle(_random);
    for (final h in hands) {
      h.clear();
    }
    for (var i = 0; i < rules.handSize; i++) {
      for (final h in hands) {
        h.add(deck.removeLast());
      }
    }
    // the first card of the pile is never an eight
    var first = deck.removeLast();
    while (isEight(first)) {
      deck.insert(0, first);
      first = deck.removeLast();
    }
    stock
      ..clear()
      ..addAll(deck);
    discards
      ..clear()
      ..add(first);
    suit = suitOf(first);
    for (final h in hands) {
      h.sort(byDisplay);
    }
    phase = Phase.play;
    turn = handNo % players;
    passes = 0;
    direction = 1;
    pending = 0;
    refills = 0;
    result = null;
    power = null;
    lastDrawn = -1;
  }

  /// Starts the next hand after a hand that did not end the game. False in any other phase.
  bool nextHand() {
    if (phase != Phase.handEnd) return false;
    handNo++;
    _deal();
    return true;
  }

  void _refill() {
    if (stock.isNotEmpty || discards.length < 2 || refills >= kRefills) return;
    refills++;
    final keep = discards.removeLast();
    stock.addAll(discards..shuffle(_random));
    discards
      ..clear()
      ..add(keep);
  }

  // ------------------------------------------------------------ moves

  /// Seat [p] plays [card]. An eight names the next suit ([nameSuit], the best one for the hand
  /// when null). False when the move is not allowed.
  bool play(int p, int card, {int? nameSuit}) {
    if (phase != Phase.play || turn != p || !hands[p].contains(card) || !canPlay(card)) {
      return false;
    }
    hands[p].remove(card);
    discards.add(card);
    suit = isEight(card) ? (nameSuit ?? bestSuit(hands[p])) : suitOf(card);
    passes = 0;
    lastDrawn = -1;
    power = null;
    if (hands[p].isEmpty) {
      _finish(p, blocked: false);
    } else {
      _usePower(p, rankOf(card));
    }
    return true;
  }

  /// Does what the card of [rank] that seat [p] just played does, and moves the turn on.
  void _usePower(int p, int rank) {
    var steps = 1;
    if (rules.hasPower(rank)) {
      switch (rank) {
        case 2:
          pending += 2;
          power = Power('draw', target: after(p), count: pending);
        case 12:
          power = Power('skip', target: after(p));
          steps = 2;
        case 1 when players == 2:
          power = Power('skip', target: after(p));
          steps = 2;
        case 1:
          direction = -direction;
          power = const Power('reverse');
        case 7:
          final q = shortest(p);
          final mine = List.of(hands[p]);
          hands[p]
            ..clear()
            ..addAll(hands[q]);
          hands[q]
            ..clear()
            ..addAll(mine);
          power = Power('swap', target: q);
      }
    }
    turn = after(p, steps);
  }

  /// Seat [p] takes the cards of the twos and loses the turn. It is always allowed instead of
  /// adding another two.
  bool take(int p) {
    if (phase != Phase.play || turn != p || pending == 0) return false;
    for (var i = 0; i < pending; i++) {
      _refill();
      if (stock.isEmpty) break;
      hands[p].add(stock.removeLast());
    }
    hands[p].sort(byDisplay);
    pending = 0;
    passes = 0;
    lastDrawn = -1;
    power = null;
    turn = after(p);
    return true;
  }

  /// Seat [p] draws a card, which is only allowed when nothing can be played. When there are
  /// cards to take because of twos it takes them all.
  bool draw(int p) {
    if (pending > 0) return take(p);
    if (!mustDraw(p)) return false;
    power = null;
    _refill();
    final card = stock.removeLast();
    hands[p].add(card);
    hands[p].sort(byDisplay);
    lastDrawn = card;
    return true;
  }

  /// Seat [p] passes, which is only allowed when nothing can be played or drawn.
  bool pass(int p) {
    if (!mustPass(p)) return false;
    passes++;
    lastDrawn = -1;
    power = null;
    if (passes >= players) {
      _finish(null, blocked: true);
    } else {
      turn = after(p);
    }
    return true;
  }

  /// The winner scores the points of all other hands (in a blocked hand: what they hold more).
  void _finish(int? winner, {required bool blocked}) {
    final left = [for (var p = 0; p < players; p++) points(p)];
    final low = left.reduce(min);
    final w = winner ?? (left.where((x) => x == low).length == 1 ? left.indexOf(low) : -1);
    final pts = w < 0 ? 0 : left.fold(0, (a, x) => a + x - left[w]);
    if (w >= 0) scores[w] += pts;
    result = HandResult(winner: w, points: pts, blocked: blocked, left: left);
    phase = w >= 0 && scores[w] >= rules.limit ? Phase.gameEnd : Phase.handEnd;
    turn = w < 0 ? 0 : w;
  }

  // ------------------------------------------------------------ the computer

  /// The suit that [hand] holds most cards of (ties go to the suit with the higher points,
  /// then to the lower suit number). 0 for an empty hand.
  static int bestSuit(List<int> hand) {
    var best = 0;
    var bestScore = -1;
    for (var s = 0; s < 4; s++) {
      var n = 0;
      var pts = 0;
      for (final c in hand) {
        if (suitOf(c) == s && !isEight(c)) {
          n++;
          pts += valueOf(c);
        }
      }
      final score = n * 100 + pts;
      if (score > bestScore) {
        bestScore = score;
        best = s;
      }
    }
    return best;
  }

  /// How good it is for seat [p] to play [card]: get rid of points, and keep playing in a suit
  /// that the hand has many cards of.
  int _rate(int p, int card) {
    final rest = [for (final c in hands[p]) if (c != card) c];
    final sameSuit = rest.where((c) => suitOf(c) == suitOf(card) && !isEight(c)).length;
    final sameRank = rest.where((c) => rankOf(c) == rankOf(card) && !isEight(c)).length;
    return valueOf(card) + sameSuit * 6 + sameRank * 3;
  }

  /// How an opponent sees [card]: everybody likes to get rid of points, but a sly one keeps the
  /// power cards until an opponent has only two cards left, and nobody likes to swap a short
  /// hand for a longer one.
  int _taste(int p, int card) {
    var v = _rate(p, card);
    final rank = rankOf(card);
    if (!rules.hasPower(rank)) return v;
    final danger = hands[shortest(p)].length <= 2;
    if (rank == 7) {
      v += (hands[p].length - 1 - hands[shortest(p)].length) * 30;
    } else if (danger) {
      v += 60;
    } else if (p > 0 && kRivals[rules.rivals[p - 1]].style == Style.sly) {
      v -= 40;
    }
    return v;
  }

  /// The card the computer would play for seat [p] (and the suit to name), or null when nothing
  /// can be played.
  (int, int?)? _choose(int p) {
    final cards = playable(p);
    if (cards.isEmpty) return null;
    // the last card goes out at once
    if (hands[p].length == 1) {
      final c = cards.first;
      return (c, null);
    }
    final plain = [for (final c in cards) if (!isEight(c)) c];
    if (plain.isNotEmpty) {
      if (p > 0 && kRivals[rules.rivals[p - 1]].style == Style.playful) {
        return (plain[_random.nextInt(plain.length)], null);
      }
      plain.sort((a, b) => _taste(p, b).compareTo(_taste(p, a)));
      return (plain.first, null);
    }
    // only eights: play one, name the suit the rest of the hand likes best
    final eight = cards.first;
    final rest = [for (final c in hands[p]) if (c != eight) c];
    return (eight, bestSuit(rest));
  }

  /// One step of the computer for seat [p]: plays a card, draws one or passes. Returns what it
  /// did: 'play', 'draw', 'take', 'pass' (or '' when it is not its turn).
  String aiStep(int p) {
    if (phase != Phase.play || turn != p) return '';
    final choice = _choose(p);
    if (choice != null) {
      play(p, choice.$1, nameSuit: choice.$2);
      return 'play';
    }
    if (take(p)) return 'take';
    if (draw(p)) return 'draw';
    if (pass(p)) return 'pass';
    return '';
  }

  /// A suggestion for the player.
  Hint? hint() {
    if (phase != Phase.play || turn != 0) return null;
    final choice = _choose(0);
    if (choice != null) {
      final card = choice.$1;
      return Hint('card', card, isEight(card) ? choice.$2 ?? bestSuit(hands[0]) : null);
    }
    if (canDraw) return const Hint('stock');
    return const Hint('pass');
  }

  // ------------------------------------------------------------ saving

  /// rules;handNo;phase;turn;passes;suit;scores;hand0|hand1..;stock;discards;direction;pending;refills
  String encode() => [
        rules.encode(),
        handNo,
        phase.name,
        turn,
        passes,
        suit,
        scores.join(','),
        hands.map((h) => h.join(',')).join('|'),
        stock.join(','),
        discards.join(','),
        direction,
        pending,
        refills,
      ].join(';');

  /// Reads what [encode] wrote. Null when it is not a valid game. A hand that was over goes
  /// on with the next hand.
  static Crazy? decode(String? text, {Random? random}) {
    if (text == null) return null;
    try {
      final parts = text.split(';');
      if (parts.length != 13) return null;
      final rules = Rules.decode(parts[0]);
      if (rules == null) return null;
      final n = rules.players;
      final handNo = int.parse(parts[1]);
      final phase = Phase.values.firstWhere((p) => p.name == parts[2]);
      final turn = int.parse(parts[3]);
      final passes = int.parse(parts[4]);
      final suit = int.parse(parts[5]);
      List<int> ints(String s) =>
          s.isEmpty ? <int>[] : [for (final x in s.split(',')) int.parse(x)];
      final scores = ints(parts[6]);
      final hands = [for (final h in parts[7].split('|')) ints(h)];
      final stock = ints(parts[8]);
      final discards = ints(parts[9]);
      final direction = int.parse(parts[10]);
      final pending = int.parse(parts[11]);
      final refills = int.parse(parts[12]);
      if (refills < 0 || refills > kRefills) return null;
      if (handNo < 0 || turn < 0 || turn >= n || passes < 0 || passes >= n) return null;
      if (direction.abs() != 1 || pending < 0 || pending > 8 || pending.isOdd) return null;
      if (suit < 0 || suit > 3) return null;
      if (phase == Phase.gameEnd) return null;
      if (scores.length != n || scores.any((s) => s < 0)) return null;
      if (hands.length != n || discards.isEmpty) return null;
      final seen = <int>{};
      for (final c in [for (final h in hands) ...h, ...stock, ...discards]) {
        if (c < 0 || c > 51 || !seen.add(c)) return null;
      }
      if (seen.length != 52) return null;
      if (phase == Phase.play && hands.any((h) => h.isEmpty)) return null;
      final g = Crazy._(
        rules: rules,
        hands: hands,
        stock: stock,
        discards: discards,
        scores: scores,
        handNo: handNo,
        phase: phase,
        turn: turn,
        passes: passes,
        suit: suit,
        direction: direction,
        pending: pending,
        refills: refills,
        random: random ?? Random(),
      );
      if (phase == Phase.handEnd) {
        g.nextHand();
      } else {
        for (final h in g.hands) {
          h.sort(byDisplay);
        }
      }
      return g;
    } catch (_) {
      return null;
    }
  }
}
