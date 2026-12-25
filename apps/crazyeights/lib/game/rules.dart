/// What a table is like: who sits there, how long the game is and which cards have a power.
class Rules {
  const Rules({
    required this.id,
    required this.limit,
    this.rivals = const [1],
    this.handSize = 7,
    this.twos = false,
    this.queens = false,
    this.aces = false,
    this.sevens = false,
  });

  /// 'quick', 'classic', 'long' or 'free' for a table you set up, 't1'..'t24' on the tour.
  final String id;

  /// The game ends when somebody reaches this many points.
  final int limit;

  /// The numbers of the opponents (see [kRivals]), one to three of them.
  final List<int> rivals;

  /// Cards dealt to each player.
  final int handSize;

  /// A two makes the next player take two cards (unless they add another two).
  final bool twos;

  /// A queen skips the next player.
  final bool queens;

  /// An ace turns the direction around (with two players the other one is skipped).
  final bool aces;

  /// A seven swaps your hand with the opponent who holds the fewest cards.
  final bool sevens;

  int get players => rivals.length + 1;

  bool get hasPowers => twos || queens || aces || sevens;

  /// The number of the tour table, 0 for a free table.
  int get table => id.startsWith('t') ? int.tryParse(id.substring(1)) ?? 0 : 0;

  /// Does a card of this [rank] have a power here (eights are always wild)?
  bool hasPower(int rank) => switch (rank) {
        1 => aces,
        2 => twos,
        7 => sevens,
        12 => queens,
        _ => false,
      };

  /// The game lengths of a plain game for two.
  static const quick = Rules(id: 'quick', limit: 50);
  static const classic = Rules(id: 'classic', limit: 100);
  static const long = Rules(id: 'long', limit: 150);
  static const plain = [quick, classic, long];

  /// id,limit,rivals,handSize,powers
  String encode() => [
        id,
        limit,
        rivals.join('.'),
        handSize,
        [twos, queens, aces, sevens].map((b) => b ? '1' : '0').join(),
      ].join(',');

  /// Reads what [encode] wrote. Throws or returns null when it is not valid.
  static Rules? decode(String text) {
    final p = text.split(',');
    if (p.length != 5 || p[0].isEmpty) return null;
    final limit = int.parse(p[1]);
    final rivals = [for (final r in p[2].split('.')) int.parse(r)];
    final size = int.parse(p[3]);
    if (limit < 1 || limit > 1000 || size < 3 || size > 9) return null;
    if (rivals.isEmpty || rivals.length > 3) return null;
    if (rivals.any((r) => r < 0 || r >= kRivals.length)) return null;
    if (!RegExp(r'^[01]{4}$').hasMatch(p[4])) return null;
    bool on(int i) => p[4][i] == '1';
    return Rules(
      id: p[0],
      limit: limit,
      rivals: rivals,
      handSize: size,
      twos: on(0),
      queens: on(1),
      aces: on(2),
      sevens: on(3),
    );
  }
}

/// How an opponent plays.
enum Style {
  /// Gets rid of high cards first and keeps the eights.
  steady,

  /// Plays any card that fits.
  playful,

  /// Keeps the power cards until somebody is about to go out.
  sly,
}

/// Somebody you can meet at a table.
class Rival {
  const Rival(this.name, this.style);

  final String name;
  final Style style;
}

/// The eight opponents. The painter draws a face for every number.
const List<Rival> kRivals = [
  Rival('Pip', Style.playful),
  Rival('Bruno', Style.steady),
  Rival('Luna', Style.sly),
  Rival('Otto', Style.playful),
  Rival('Kiki', Style.steady),
  Rival('Felix', Style.sly),
  Rival('Momo', Style.steady),
  Rival('Zaza', Style.sly),
];

/// The tour has four stops with six tables each. Every stop brings a new kind of power card.
const int kStops = 4;
const int kTablesPerStop = 6;

const List<Rules> kTour = [
  // the harbor: eights only, then twos
  Rules(id: 't1', limit: 40, rivals: [0], handSize: 5),
  Rules(id: 't2', limit: 50, rivals: [1]),
  Rules(id: 't3', limit: 50, rivals: [3], twos: true),
  Rules(id: 't4', limit: 60, rivals: [0, 3], handSize: 6),
  Rules(id: 't5', limit: 60, rivals: [4, 0], handSize: 6, twos: true),
  Rules(id: 't6', limit: 80, rivals: [2], twos: true),
  // the forest: queens
  Rules(id: 't7', limit: 50, rivals: [3], queens: true),
  Rules(id: 't8', limit: 70, rivals: [1, 3], queens: true),
  Rules(id: 't9', limit: 70, rivals: [6, 0], handSize: 5, twos: true, queens: true),
  Rules(id: 't10', limit: 80, rivals: [0, 3, 1], handSize: 5, queens: true),
  Rules(id: 't11', limit: 80, rivals: [4], twos: true, queens: true),
  Rules(id: 't12', limit: 90, rivals: [5, 6, 0], handSize: 6, twos: true, queens: true),
  // the desert: aces
  Rules(id: 't13', limit: 60, rivals: [0, 4], aces: true),
  Rules(id: 't14', limit: 80, rivals: [3, 1, 0], handSize: 6, aces: true),
  Rules(id: 't15', limit: 80, rivals: [2], twos: true, aces: true),
  Rules(id: 't16', limit: 90, rivals: [6, 4], queens: true, aces: true),
  Rules(id: 't17', limit: 90, rivals: [7, 0, 3], handSize: 5, twos: true, aces: true),
  Rules(id: 't18', limit: 100, rivals: [5, 1, 4], twos: true, queens: true, aces: true),
  // the night city: sevens, and then everything at once
  Rules(id: 't19', limit: 60, rivals: [3], sevens: true),
  Rules(id: 't20', limit: 80, rivals: [6, 3], sevens: true),
  Rules(id: 't21', limit: 90, rivals: [0, 4, 6], handSize: 6, twos: true, sevens: true),
  Rules(id: 't22', limit: 100, rivals: [7, 1], queens: true, aces: true, sevens: true),
  Rules(id: 't23', limit: 110, rivals: [2, 5], twos: true, queens: true, aces: true, sevens: true),
  Rules(id: 't24', limit: 120, rivals: [7, 5, 2], twos: true, queens: true, aces: true, sevens: true),
];

/// The stop (0..3) of tour table [table] (1..24); free tables look like the first stop.
int stopOf(int table) => table < 1 ? 0 : (table - 1) ~/ kTablesPerStop;

/// The stars a finished game earns: three for winning with every opponent below half of the
/// limit, two for any other win, one for second place against two or three opponents.
int starsFor(Rules rules, List<int> scores) {
  final mine = scores[0];
  final others = scores.sublist(1);
  final best = others.reduce((a, b) => a > b ? a : b);
  if (mine > best) return best * 2 < rules.limit ? 3 : 2;
  final ahead = others.where((s) => s > mine).length;
  return ahead == 1 && others.length > 1 ? 1 : 0;
}
