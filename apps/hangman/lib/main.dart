import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/app_config.dart';
import 'core/app_controller.dart';
import 'core/settings_store.dart';
import 'core/strings.dart';
import 'game/word_bank.dart';
import 'ui/home_screen.dart';

void main() {
  runZonedGuarded(_start, _log);
}

/// Problems after start-up are only logged, so one hiccup never ends a game.
void _log(Object error, StackTrace? stack) {
  debugPrint('Error: $error\n$stack');
}

void _showError(Object error, StackTrace? stack) {
  _log(error, stack);
  runApp(const _ErrorApp());
}

Future<void> _start() async {
  WidgetsFlutterBinding.ensureInitialized();
  ErrorWidget.builder =
      (details) => const ColoredBox(color: AppConfig.bgBottom);
  PlatformDispatcher.instance.onError = (error, stack) {
    _log(error, stack);
    return true;
  };

  try {
    try {
      await SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } catch (_) {
      // Not essential.
    }
    final store = await SettingsStore.load();
    final deviceLanguage =
        WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    final saved = store.languageCode;
    final language = AppConfig.languages.containsKey(saved)
        ? saved!
        : AppConfig.languages.containsKey(deviceLanguage)
            ? deviceLanguage
            : AppConfig.fallbackLanguage;

    final controller = AppController(
      store: store,
      strings: await Strings.load(language),
      bank: await WordBank.load(language),
    );

    runApp(HangmanApp(controller: controller));
  } catch (error, stack) {
    _showError(error, stack);
  }
}

/// Shown only if the app fails to start.
class _ErrorApp extends StatelessWidget {
  const _ErrorApp();

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: AppConfig.bgBottom,
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Something went wrong.\nPlease close the app and open it again.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, color: AppConfig.ink),
            ),
          ),
        ),
      ),
    );
  }
}

class HangmanApp extends StatelessWidget {
  const HangmanApp({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return MaterialApp(
          title: controller.strings.t('app_title'),
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            colorSchemeSeed: AppConfig.seedColor,
          ),
          home: HomeScreen(controller: controller),
        );
      },
    );
  }
}
