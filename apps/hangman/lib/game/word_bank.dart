import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart' show rootBundle;

/// The words of one language (assets/words/<lang>.json).
class WordBank {
  WordBank({required this.alphabet, required this.topics, required this.everyday});

  /// The letters of the keyboard.
  final String alphabet;

  /// Topic name -> words.
  final Map<String, List<String>> topics;

  /// Common words without a topic.
  final List<String> everyday;

  /// The choices on the home screen, in this order. 'mix' is every word there is.
  static const List<String> categories = [
    'animals',
    'food',
    'nature',
    'home',
    'sports',
    'travel',
    'everyday',
    'mix',
  ];

  factory WordBank.fromJson(Map<String, dynamic> json) {
    final topics = (json['topics'] as Map<String, dynamic>).map(
      (k, v) => MapEntry(k, (v as List<dynamic>).cast<String>()),
    );
    return WordBank(
      alphabet: json['alphabet'] as String,
      topics: topics,
      everyday: (json['everyday'] as List<dynamic>).cast<String>(),
    );
  }

  static Future<WordBank> load(String lang) async {
    final raw = await rootBundle.loadString('assets/words/$lang.json');
    return WordBank.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  List<String> pool(String category) {
    if (category == 'everyday') return everyday;
    if (category == 'mix') {
      return [for (final w in topics.values) ...w, ...everyday];
    }
    return topics[category] ?? [for (final w in topics.values) ...w];
  }

  /// A random word of [category] that is not in [recent] (unless every word is).
  String pick(String category, Random random, Iterable<String> recent) {
    final all = pool(category);
    final skip = recent.toSet();
    final fresh = all.where((w) => !skip.contains(w)).toList();
    final from = fresh.isEmpty ? all : fresh;
    return from[random.nextInt(from.length)];
  }

  bool isLetter(String c) => alphabet.contains(c);
}
