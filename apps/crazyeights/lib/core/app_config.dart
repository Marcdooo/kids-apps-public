import 'package:flutter/material.dart';

/// Per-app settings.
class AppConfig {
  AppConfig._();

  /// Languages that have a file in assets/i18n/<code>.json.
  static const Map<String, String> languages = {
    'en': 'English',
    'fr': 'Français',
    'de': 'Deutsch',
    'es': 'Español',
    'it': 'Italiano',
    'pt': 'Português',
    'ja': '日本語',
  };

  static const String fallbackLanguage = 'en';

  static const Color seedColor = Color(0xFF6A3FB5);

  /// The sky of the four stops of the tour (harbor, forest, desert, city at night): top and
  /// bottom colors.
  static const List<List<Color>> sky = [
    [Color(0xFF1C7FA6), Color(0xFF0C3B63)],
    [Color(0xFF5B6FA8), Color(0xFF243056)],
    [Color(0xFFD9733F), Color(0xFF7A2E4A)],
    [Color(0xFF3B2A7A), Color(0xFF140E33)],
  ];

  /// Behind everything while the app starts, and the boxes on the tables.
  static const Color bgBottom = Color(0xFF140E33);
  static const Color box = Color(0xFF33245F);

  /// Outline of the button that has the remote's (or keyboard's) focus.
  static const Color focusRing = Color(0xFFFFFFFF);

  /// Accent colors.
  static const Color gold = Color(0xFFFFD54F);
}
