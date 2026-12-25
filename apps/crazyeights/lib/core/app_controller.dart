import 'package:flutter/foundation.dart';

import '../game/rules.dart';
import 'settings_store.dart';
import 'strings.dart';

/// App-wide state: language, settings, games won and the saved game.
class AppController extends ChangeNotifier {
  AppController({required this.store, required Strings strings})
      : _strings = strings;

  final SettingsStore store;
  Strings _strings;

  Strings get strings => _strings;

  bool get fourColor => store.fourColor;
  String? get savedGame => store.savedGame;

  Future<void> setLanguage(String code) async {
    if (code == _strings.languageCode) return;
    try {
      _strings = await Strings.load(code);
    } catch (_) {
      return;
    }
    notifyListeners();
    await store.setLanguageCode(code);
  }

  Future<void> setFourColor(bool value) async {
    await store.setFourColor(value);
    notifyListeners();
  }

  /// Stores the game in progress without redrawing anything.
  Future<void> saveGame(String? encoded) => store.setSavedGame(encoded);

  /// Tells listening screens (the start screen) to look at the stored data again.
  void refresh() => notifyListeners();

  int wins(String modeId) => store.wins(modeId);

  /// Counts a won game in [modeId].
  Future<void> addWin(String modeId) async {
    await store.setWins(modeId, store.wins(modeId) + 1);
    notifyListeners();
  }

  int stars(int table) => store.stars(table);

  /// All stars of the tour, and the number of tables that have at least one.
  int get allStars => kTour.fold(0, (a, r) => a + stars(r.table));
  int get tablesDone => kTour.where((r) => stars(r.table) > 0).length;

  /// Tables open one after the other.
  bool isOpen(int table) => table == 1 || stars(table - 1) > 0 || stars(table) > 0;

  /// Keeps the best result of a tour table.
  Future<void> addStars(int table, int count) async {
    if (count > stars(table)) await store.setStars(table, count);
    notifyListeners();
  }

  /// The free table as it was set up last time.
  Rules get freeTable {
    try {
      final r = Rules.decode(store.freeTable ?? '');
      if (r != null && r.id == 'free') return r;
    } catch (_) {
      // fall through to the first set-up
    }
    return const Rules(id: 'free', limit: 100, rivals: [1, 5], twos: true, queens: true);
  }

  Future<void> setFreeTable(Rules rules) => store.setFreeTable(rules.encode());
}
