import 'package:shared_preferences/shared_preferences.dart';

/// Everything the app remembers lives here, on the device only.
/// Nothing is sent anywhere.
///
/// If the device's storage cannot be used (some older devices fail to load the
/// storage plugin), the app still works: it just forgets its settings when it is
/// closed.
class SettingsStore {
  SettingsStore._(this._prefs);

  /// A store that keeps nothing (tests, or when storage is not available).
  SettingsStore.memory() : _prefs = null;

  final SharedPreferences? _prefs;
  String? _lang;
  int _best = 0;
  int _games = 0;

  static Future<SettingsStore> load() async {
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {
      prefs = null;
    }
    final store = SettingsStore._(prefs);
    try {
      store._lang = prefs?.getString('lang');
      store._best = prefs?.getInt('best') ?? 0;
      store._games = prefs?.getInt('games') ?? 0;
    } catch (_) {
      store._lang = null;
      store._best = 0;
      store._games = 0;
    }
    return store;
  }

  String? get languageCode => _lang;

  Future<void> setLanguageCode(String code) async {
    _lang = code;
    try {
      await _prefs?.setString('lang', code);
    } catch (_) {}
  }

  /// The most passengers delivered in one game.
  int get best => _best;

  Future<void> setBest(int value) async {
    _best = value;
    try {
      await _prefs?.setInt('best', value);
    } catch (_) {}
  }

  /// Finished games.
  int get games => _games;

  Future<void> setGames(int value) async {
    _games = value;
    try {
      await _prefs?.setInt('games', value);
    } catch (_) {}
  }
}
