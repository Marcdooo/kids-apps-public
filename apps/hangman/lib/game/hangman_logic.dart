import 'dart:math';

/// Balloons at the start of every word.
const int maxLives = 7;

/// Shortest and longest secret word a second player can type.
const int minSecret = 3;
const int maxSecret = 12;

enum Guess { hit, miss, ignored }

/// One word being guessed. Every wrong letter pops a balloon; a hint also costs one.
/// Pure Dart: the screens only draw what this says.
class HangmanGame {
  HangmanGame(this.word, {this.lives = maxLives}) : assert(word.isNotEmpty);

  /// The secret word, upper case (Japanese: hiragana).
  final String word;
  final int lives;

  final Set<String> _tried = {};
  final List<String> _misses = [];
  int _hints = 0;

  List<String> get letters => word.split('');

  /// Letters that were tried, right or wrong.
  Set<String> get tried => Set.unmodifiable(_tried);

  /// Wrong letters in the order they were tried.
  List<String> get misses => List.unmodifiable(_misses);

  int get hintsUsed => _hints;

  int get livesLeft => max(0, lives - _misses.length - _hints);

  bool get won => letters.every(_tried.contains);

  bool get lost => !won && livesLeft == 0;

  bool get over => won || lost;

  /// The letter at [index] if it is known, else null.
  String? shown(int index) => _tried.contains(word[index]) ? word[index] : null;

  /// How many different letters of the word are still hidden.
  int get hiddenCount => letters.toSet().where((c) => !_tried.contains(c)).length;

  Guess guess(String letter) {
    if (over || _tried.contains(letter)) return Guess.ignored;
    _tried.add(letter);
    if (word.contains(letter)) return Guess.hit;
    _misses.add(letter);
    return Guess.miss;
  }

  /// A hint is allowed while at least two balloons are left (it costs one).
  bool get canHint => !over && livesLeft >= 2 && hiddenCount > 0;

  /// Shows one hidden letter and pops a balloon. Returns the letter, or null if not allowed.
  String? hint(Random random) {
    if (!canHint) return null;
    final hidden = letters.toSet().where((c) => !_tried.contains(c)).toList()..sort();
    final letter = hidden[random.nextInt(hidden.length)];
    _tried.add(letter);
    _hints++;
    return letter;
  }
}
