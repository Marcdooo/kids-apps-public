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
  bool _fourColor = false;
  String? _save;
  String? _free;
  final Map<String, int> _wins = {};
  final Map<int, int> _stars = {};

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
      store._fourColor = prefs?.getBool('four_color') ?? false;
      store._save = prefs?.getString('save');
      store._free = prefs?.getString('free');
      final keys = prefs?.getKeys() ?? <String>{};
      for (final key in keys) {
        if (key.startsWith('wins_')) {
          final value = prefs?.getInt(key);
          if (value != null && value > 0) store._wins[key.substring(5)] = value;
        } else if (key.startsWith('stars_')) {
          final table = int.tryParse(key.substring(6));
          final value = prefs?.getInt(key);
          if (table != null && value != null) store._stars[table] = value.clamp(0, 3);
        }
      }
    } catch (_) {
      store._lang = null;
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

  /// Whether the four suits have four different colors (helps with color blindness).
  bool get fourColor => _fourColor;

  Future<void> setFourColor(bool value) async {
    _fourColor = value;
    try {
      await _prefs?.setBool('four_color', value);
    } catch (_) {}
  }

  /// The game in progress (see Crazy.encode), or null.
  String? get savedGame => _save;

  Future<void> setSavedGame(String? value) async {
    _save = value;
    try {
      if (value == null) {
        await _prefs?.remove('save');
      } else {
        await _prefs?.setString('save', value);
      }
    } catch (_) {}
  }

  /// Number of games won at a kind of table (0 when none).
  int wins(String modeId) => _wins[modeId] ?? 0;

  Future<void> setWins(String modeId, int count) async {
    _wins[modeId] = count;
    try {
      await _prefs?.setInt('wins_$modeId', count);
    } catch (_) {}
  }

  /// The best stars at tour table [table] (0 when it is not finished yet).
  int stars(int table) => _stars[table] ?? 0;

  Future<void> setStars(int table, int count) async {
    _stars[table] = count;
    try {
      await _prefs?.setInt('stars_$table', count);
    } catch (_) {}
  }

  /// The rules of the last free table (see Rules.encode), or null.
  String? get freeTable => _free;

  Future<void> setFreeTable(String value) async {
    _free = value;
    try {
      await _prefs?.setString('free', value);
    } catch (_) {}
  }
}
