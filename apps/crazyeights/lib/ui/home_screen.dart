import 'dart:math' show min;

import 'package:flutter/material.dart';

import '../core/app_config.dart';
import '../core/app_controller.dart';
import '../game/crazy.dart';
import 'card_art.dart';
import 'game_screen.dart';
import 'settings_screen.dart';
import 'setup_screen.dart';
import 'table_info.dart';
import 'tour_art.dart';
import 'tour_screen.dart';
import 'widgets.dart';

/// A small fan of cards for the start screen buttons.
class FanPainter extends CustomPainter {
  FanPainter(this.cards, this.fourColor, {this.rivals = const []});

  final List<int> cards;
  final bool fourColor;

  /// Opponents that look over the cards.
  final List<int> rivals;

  @override
  void paint(Canvas canvas, Size whole) {
    // the faces take the upper part of the box, the cards the rest
    final top = rivals.isEmpty ? 0.0 : whole.height * 0.34;
    final d = min(top * 1.15, whole.width / (rivals.length + 0.4));
    for (var i = 0; i < rivals.length; i++) {
      final x = whole.width / 2 + (i - (rivals.length - 1) / 2) * d * 1.08;
      drawRival(canvas, Rect.fromCenter(center: Offset(x, d / 2), width: d, height: d), rivals[i]);
    }
    canvas.save();
    canvas.translate(0, top);
    final size = Size(whole.width, whole.height - top);
    final n = cards.length;
    // the same card size for every fan (a single card a little larger); the turned cards at
    // the ends of the fan must stay inside the box
    final cw = min(size.width / (1 + 0.42 * (n - 1) + 0.3), size.height * 0.92 / 1.4) * (n == 1 ? 1.15 : 1.0);
    final ch = cw * 1.4;
    final span = n == 1 ? 0.0 : cw * 0.42 * (n - 1);
    final x0 = (size.width - cw - span) / 2;
    for (var i = 0; i < n; i++) {
      final center = Offset(x0 + cw / 2 + i * (n == 1 ? 0 : cw * 0.42), size.height / 2);
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(n == 1 ? 0 : (i - (n - 1) / 2) * 0.16);
      drawCard(canvas, Rect.fromCenter(center: Offset.zero, width: cw, height: ch), cards[i],
          fourColor: fourColor, rules: kTour.last);
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(FanPainter old) => old.cards != cards || old.fourColor != fourColor;
}

/// The start screen: continue the saved game, go on tour or set up a table of your own.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.controller});

  final AppController controller;

  Future<void> _open(BuildContext context, Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    // Back on this screen: the saved game or the wins may have changed.
    controller.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final strings = controller.strings;
        final s = screenScale(context);
        final saved = Crazy.decode(controller.savedGame);
        final four = controller.fourColor;

        Widget card({
          required List<int> cards,
          List<int> rivals = const [],
          required String title,
          required String subtitle,
          required VoidCallback onTap,
          bool autofocus = false,
          Color color = AppConfig.box,
          Color titleColor = Colors.white,
          Color subtitleColor = Colors.white70,
        }) {
          return Expanded(
            child: Padding(
              padding: EdgeInsets.all(8 * s),
              child: FocusCard(
                autofocus: autofocus,
                radius: 22 * s,
                color: color,
                semanticLabel: title,
                onTap: onTap,
                child: Padding(
                  padding: EdgeInsets.all(12 * s),
                  child: Column(
                    children: [
                      Expanded(
                        child: CustomPaint(
                          size: Size.infinite,
                          painter: FanPainter(cards, four, rivals: rivals),
                        ),
                      ),
                      SizedBox(height: 8 * s),
                      FitText(
                        title,
                        style: TextStyle(
                          fontSize: 28 * s,
                          fontWeight: FontWeight.w800,
                          color: titleColor,
                        ),
                      ),
                      FitText(
                        subtitle,
                        style: TextStyle(fontSize: 17 * s, color: subtitleColor),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        final cards = <Widget>[];
        if (saved != null) {
          final g = saved;
          cards.add(card(
            cards: const [7, 20, 33],
            rivals: g.rules.rivals,
            title: strings.t('continue_game'),
            subtitle: strings.t('continue_sub',
                {'mode': tableName(strings, g.rules), 'n': '${g.handNo + 1}'}),
            color: AppConfig.gold,
            titleColor: Colors.black87,
            subtitleColor: Colors.black54,
            autofocus: true,
            onTap: () => _open(
              context,
              GameScreen(
                controller: controller,
                rules: g.rules,
                game: g,
              ),
            ),
          ));
        }
        cards.add(card(
          cards: const [1, 11 + 13, 26, 6 + 39],
          rivals: const [2, 0, 5],
          title: strings.t('tour'),
          subtitle: strings.t('tour_sub', {
            'n': '${controller.tablesDone}',
            's': '${controller.allStars}',
          }),
          autofocus: saved == null,
          onTap: () => _open(context, TourScreen(controller: controller)),
        ));
        final wins = controller.wins('free');
        cards.add(card(
          cards: const [7 + 13, 7 + 39],
          rivals: const [1, 4],
          title: strings.t('free'),
          subtitle: wins == 0 ? strings.t('free_sub') : strings.t('wins', {'n': '$wins'}),
          onTap: () => _open(context, SetupScreen(controller: controller)),
        ));

        return Scaffold(
          body: AppBackground(
            child: SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(24 * s, 14 * s, 24 * s, 14 * s),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FitText(
                                strings.t('app_title'),
                                align: TextAlign.left,
                                style: TextStyle(
                                  fontSize: 38 * s,
                                  fontWeight: FontWeight.w800,
                                  color: AppConfig.gold,
                                ),
                              ),
                              FitText(
                                strings.t('home_subtitle'),
                                align: TextAlign.left,
                                style: TextStyle(
                                  fontSize: 20 * s,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FocusCard(
                          radius: 30 * s,
                          semanticLabel: strings.t('settings'),
                          onTap: () => _open(
                              context, SettingsScreen(controller: controller)),
                          child: Padding(
                            padding: EdgeInsets.all(12 * s),
                            child: Icon(
                              Icons.settings,
                              size: 30 * s,
                              color: Colors.black54,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 10 * s),
                    Expanded(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxHeight: 430 * s),
                          child: Row(children: cards),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
