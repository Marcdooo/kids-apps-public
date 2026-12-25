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
  final Map<String, int> _numbers = {};
  final Map<String, String> _texts = {};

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
      final saved = prefs?.getString('t_drawing');
      if (saved != null) store._texts['drawing'] = saved;
      final keys = prefs?.getKeys() ?? <String>{};
      for (final key in keys) {
        if (key.startsWith('n_')) {
          final value = prefs?.getInt(key);
          if (value != null) store._numbers[key.substring(2)] = value;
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

  /// A stored number (statistics, best times), or null.
  int? number(String key) => _numbers[key];

  Future<void> setNumbers(Map<String, int> values) async {
    _numbers.addAll(values);
    try {
      for (final e in values.entries) {
        await _prefs?.setInt('n_${e.key}', e.value);
      }
    } catch (_) {}
  }

  /// A stored text (the saved picture), or null.
  String? text(String key) => _texts[key];

  Future<void> setText(String key, String value) async {
    _texts[key] = value;
    try {
      await _prefs?.setString('t_$key', value);
    } catch (_) {}
  }

  Future<void> removeText(String key) async {
    _texts.remove(key);
    try {
      await _prefs?.remove('t_$key');
    } catch (_) {}
  }

  Future<void> clearNumbers() async {
    final keys = _numbers.keys.toList();
    _numbers.clear();
    try {
      for (final k in keys) {
        await _prefs?.remove('n_$k');
      }
    } catch (_) {}
  }
}
