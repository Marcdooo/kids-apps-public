import 'dart:math';

import 'package:flutter/foundation.dart';

import '../game/word_bank.dart';
import 'settings_store.dart';
import 'strings.dart';

/// App-wide state: the language and its words, the chosen topic and the statistics.
/// Everything is saved on the device. Nothing is sent anywhere.
class AppController extends ChangeNotifier {
  AppController({
    required this.store,
    required Strings strings,
    required WordBank bank,
    Random? random,
  })  : _strings = strings,
        _bank = bank,
        random = random ?? Random() {
    final saved = store.number('category') ?? 0;
    category = saved >= 0 && saved < WordBank.categories.length ? WordBank.categories[saved] : WordBank.categories.first;
    wins = store.number('wins') ?? 0;
    losses = store.number('losses') ?? 0;
    streak = store.number('streak') ?? 0;
    bestStreak = store.number('best_streak') ?? 0;
  }

  final SettingsStore store;
  final Random random;
  Strings _strings;
  WordBank _bank;

  Strings get strings => _strings;
  WordBank get bank => _bank;

  late String category;
  late int wins;
  late int losses;
  late int streak;
  late int bestStreak;

  /// Words played lately, so a word does not come back at once.
  final List<String> _recent = [];

  Future<void> setLanguage(String code) async {
    if (code == _strings.languageCode) return;
    try {
      final newStrings = await Strings.load(code);
      final newBank = await WordBank.load(code);
      _strings = newStrings;
      _bank = newBank;
    } catch (_) {
      return;
    }
    _recent.clear();
    notifyListeners();
    await store.setLanguageCode(code);
  }

  void setCategory(String value) {
    if (value == category || !WordBank.categories.contains(value)) return;
    category = value;
    store.setNumbers({'category': WordBank.categories.indexOf(value)});
    notifyListeners();
  }

  /// The next word for one player. The word is remembered so it is not picked again soon.
  String nextWord() {
    final word = _bank.pick(category, random, _recent);
    _recent.add(word);
    final keep = min(60, _bank.pool(category).length ~/ 2);
    while (_recent.length > keep) {
      _recent.removeAt(0);
    }
    return word;
  }

  /// A word typed by a player: only letters of the keyboard, upper case.
  String cleanWord(String text) {
    final upper = text.toUpperCase();
    return upper.split('').where(_bank.isLetter).join();
  }

  /// A finished word of the one-player game.
  void recordResult({required bool won}) {
    if (won) {
      wins++;
      streak++;
      if (streak > bestStreak) bestStreak = streak;
    } else {
      losses++;
      streak = 0;
    }
    store.setNumbers({
      'wins': wins,
      'losses': losses,
      'streak': streak,
      'best_streak': bestStreak,
    });
    notifyListeners();
  }

  /// Statistics and topic back to the start.
  Future<void> resetAll() async {
    await store.clearNumbers();
    category = WordBank.categories.first;
    wins = 0;
    losses = 0;
    streak = 0;
    bestStreak = 0;
    _recent.clear();
    notifyListeners();
  }
}
