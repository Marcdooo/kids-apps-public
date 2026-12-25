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

  static const Color seedColor = Color(0xFF2979FF);

  /// The sky: top and bottom colors of the background.
  static const Color bgTop = Color(0xFF2F80ED);
  static const Color bgBottom = Color(0xFFBFE6FF);

  /// Dark blue used for text on white buttons.
  static const Color ink = Color(0xFF16336B);

  /// Outline of the button that has the remote's (or keyboard's) focus.
  static const Color focusRing = Color(0xFFFF6D00);

  /// Accent colors.
  static const Color gold = Color(0xFFFFC857);
}
