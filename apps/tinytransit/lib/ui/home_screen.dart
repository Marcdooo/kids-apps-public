import 'package:flutter/material.dart';

import '../core/app_config.dart';
import '../core/app_controller.dart';
import '../game/demo.dart';
import '../game/sim.dart';
import 'board_painter.dart';
import 'game_screen.dart';
import 'settings_screen.dart';
import 'widgets.dart';

/// The start screen: a small map in the background, Play and Settings.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final Sim _demo = demoSim(0);
  final ValueNotifier<int> _still = ValueNotifier<int>(0);

  AppController get _c => widget.controller;

  @override
  void dispose() {
    _still.dispose();
    super.dispose();
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    // Back on this screen: the best score may have changed.
    _c.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        final strings = _c.strings;
        final s = screenScale(context);

        return Scaffold(
          body: AppBackground(
            child: Stack(
              children: [
                Positioned.fill(
                  child: Opacity(
                    opacity: 0.55,
                    child: CustomPaint(
                      painter: BoardPainter(sim: _demo, repaint: _still),
                    ),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(28 * s, 18 * s, 28 * s, 22 * s),
                    child: Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  FitText(
                                    strings.t('app_title'),
                                    align: TextAlign.left,
                                    style: TextStyle(
                                      fontSize: 46 * s,
                                      fontWeight: FontWeight.w800,
                                      color: AppConfig.accent,
                                    ),
                                  ),
                                  FitText(
                                    strings.t('home_subtitle'),
                                    align: TextAlign.left,
                                    style: TextStyle(fontSize: 22 * s, color: Colors.white),
                                  ),
                                ],
                              ),
                            ),
                            FocusCard(
                              key: const ValueKey('btn-settings'),
                              radius: 30 * s,
                              semanticLabel: strings.t('settings'),
                              onTap: () => _open(SettingsScreen(controller: _c)),
                              child: Padding(
                                padding: EdgeInsets.all(12 * s),
                                child: Icon(Icons.settings, size: 32 * s, color: Colors.black54),
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        SizedBox(
                          width: 520 * s,
                          child: FocusCard(
                            key: const ValueKey('card-play'),
                            autofocus: true,
                            radius: 30 * s,
                            color: AppConfig.accent,
                            semanticLabel: strings.t('play'),
                            onTap: () => _open(GameScreen(controller: _c)),
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 16 * s, horizontal: 24 * s),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  FitText(
                                    strings.t('play'),
                                    style: TextStyle(
                                      fontSize: 52 * s,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  FitText(
                                    key: const ValueKey('best-line'),
                                    _c.best > 0
                                        ? strings.t('best_score', {'n': '${_c.best}'})
                                        : strings.t('play_sub'),
                                    style: TextStyle(fontSize: 22 * s, color: Colors.black54),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: 14 * s),
                        FitText(
                          strings.t('home_hint'),
                          style: TextStyle(fontSize: 20 * s, color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
