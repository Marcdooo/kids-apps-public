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

  static const Color seedColor = Color(0xFF1E88E5);

  /// The deep blue background: top and bottom colors.
  static const Color bgTop = Color(0xFF16435C);
  static const Color bgBottom = Color(0xFF08202C);

  /// Outline of the button that has the remote's (or keyboard's) focus.
  static const Color focusRing = Color(0xFFFFFFFF);

  /// Accent color.
  static const Color accent = Color(0xFFFFB74D);

  /// Colors of the six lines.
  static const List<Color> lineColors = [
    Color(0xFFEF5350),
    Color(0xFF42A5F5),
    Color(0xFFFFCA28),
    Color(0xFF66BB6A),
    Color(0xFFAB47BC),
    Color(0xFFFF8A50),
  ];
}
