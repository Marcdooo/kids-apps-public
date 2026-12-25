import 'package:flutter/foundation.dart';

import 'settings_store.dart';
import 'strings.dart';

/// App-wide state: the language and the best score.
class AppController extends ChangeNotifier {
  AppController({required this.store, required Strings strings})
      : _strings = strings;

  final SettingsStore store;
  Strings _strings;

  Strings get strings => _strings;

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

  int get best => store.best < 0 ? 0 : store.best;

  int get games => store.games < 0 ? 0 : store.games;

  /// Call when a game ends. Returns true when [delivered] is a new best.
  Future<bool> finishGame(int delivered) async {
    await store.setGames(games + 1);
    final isBest = delivered > best;
    if (isBest) await store.setBest(delivered);
    notifyListeners();
    return isBest;
  }

  void refresh() => notifyListeners();
}
