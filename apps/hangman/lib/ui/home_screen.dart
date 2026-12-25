import 'package:flutter/material.dart';

import '../core/app_config.dart';
import '../core/app_controller.dart';
import '../game/hangman_logic.dart';
import '../game/word_bank.dart';
import 'balloon_paint.dart';
import 'game_screen.dart';
import 'settings_screen.dart';
import 'widgets.dart';

/// Choose a topic, then one player or two.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.controller});

  final AppController controller;

  AppController get c => controller;

  void _play(BuildContext context, PlayMode mode) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => GameScreen(controller: c, mode: mode),
    ));
  }

  Widget _scene(double s) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0x33FFFFFF),
        borderRadius: BorderRadius.circular(18 * s),
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox.expand(
        child: RepaintBoundary(
          child: CustomPaint(
            painter: BalloonPainter(lives: maxLives, left: maxLives, mood: Mood.play),
          ),
        ),
      ),
    );
  }

  Widget _chip(String name, double s) {
    final strings = c.strings;
    final selected = c.category == name;
    return Expanded(
      child: Padding(
        padding: EdgeInsets.all(3 * s),
        child: FocusCard(
          key: ValueKey('cat-$name'),
          onTap: () => c.setCategory(name),
          color: selected ? AppConfig.gold : Colors.white,
          radius: 14,
          semanticLabel: strings.t('cat_$name'),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 4 * s),
            child: Center(
              child: FitText(
                strings.t('cat_$name'),
                style: TextStyle(color: AppConfig.ink, fontSize: 20 * s, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _bigButton(BuildContext context, String key, String label, IconData icon, PlayMode mode, double s,
      {bool autofocus = false}) {
    return Expanded(
      child: Padding(
        padding: EdgeInsets.all(4 * s),
        child: FocusCard(
          key: ValueKey(key),
          onTap: () => _play(context, mode),
          color: AppConfig.gold,
          radius: 22,
          autofocus: autofocus,
          semanticLabel: label,
          child: Padding(
            padding: EdgeInsets.all(6 * s),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(flex: 3, child: FittedBox(fit: BoxFit.scaleDown, child: Icon(icon, size: 48 * s, color: AppConfig.ink))),
                Expanded(
                  flex: 2,
                  child: FitText(label, style: TextStyle(color: AppConfig.ink, fontSize: 28 * s, fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _menu(BuildContext context, double s) {
    final strings = c.strings;
    final cats = WordBank.categories;
    final half = cats.length ~/ 2;
    final played = c.wins + c.losses > 0;
    return Column(
      children: [
        Expanded(
          flex: 3,
          child: Center(
            child: FitText(
              strings.t('app_title'),
              style: TextStyle(color: Colors.white, fontSize: 40 * s, fontWeight: FontWeight.w900),
            ),
          ),
        ),
        FitText(strings.t('topic_title'),
            style: TextStyle(color: Colors.white, fontSize: 20 * s, fontWeight: FontWeight.w800)),
        SizedBox(height: 4 * s),
        Expanded(
          flex: 4,
          child: Column(
            children: [
              Expanded(child: Row(children: [for (final n in cats.take(half)) _chip(n, s)])),
              Expanded(child: Row(children: [for (final n in cats.skip(half)) _chip(n, s)])),
            ],
          ),
        ),
        SizedBox(height: 6 * s),
        Expanded(
          flex: 5,
          child: Row(
            children: [
              _bigButton(context, 'solo', strings.t('play_solo'), Icons.person, PlayMode.solo, s, autofocus: true),
              _bigButton(context, 'duel', strings.t('play_duo'), Icons.people, PlayMode.duel, s),
              SizedBox(
                width: 84 * s,
                child: Padding(
                  padding: EdgeInsets.all(4 * s),
                  child: FocusCard(
                    key: const ValueKey('settings'),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => SettingsScreen(controller: c)),
                    ),
                    radius: 22,
                    semanticLabel: strings.t('settings'),
                    child: Center(child: Icon(Icons.settings, size: 40 * s, color: AppConfig.ink)),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 30 * s,
          child: played
              ? FitText(
                  strings.t('stats_line', {'wins': '${c.wins}', 'best': '${c.bestStreak}'}),
                  style: TextStyle(color: AppConfig.ink, fontSize: 18 * s, fontWeight: FontWeight.w800),
                )
              : null,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = screenScale(context);
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: AppConfig.bgBottom,
          body: AppBackground(
            child: SafeArea(
              child: Padding(
                padding: EdgeInsets.all(12 * s),
                child: LayoutBuilder(builder: (context, box) {
                  if (box.maxWidth < box.maxHeight) {
                    return Column(children: [
                      Expanded(flex: 3, child: _scene(s)),
                      SizedBox(height: 8 * s),
                      Expanded(flex: 7, child: _menu(context, s)),
                    ]);
                  }
                  return Row(children: [
                    Expanded(flex: 4, child: _scene(s)),
                    SizedBox(width: 14 * s),
                    Expanded(flex: 6, child: _menu(context, s)),
                  ]);
                }),
              ),
            ),
          ),
        );
      },
    );
  }
}
