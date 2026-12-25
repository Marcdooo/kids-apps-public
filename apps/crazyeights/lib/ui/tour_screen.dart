import 'package:flutter/material.dart';

import '../core/app_config.dart';
import '../core/app_controller.dart';
import '../game/rules.dart';
import 'game_screen.dart';
import 'table_info.dart';
import 'tour_art.dart';
import 'widgets.dart';

/// The 24 tables of the tour: a row for every stop.
class TourScreen extends StatelessWidget {
  const TourScreen({super.key, required this.controller});

  final AppController controller;

  Future<void> _play(BuildContext context, Rules rules) async {
    if (!await showTableInfo(context, controller.strings, rules) || !context.mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => GameScreen(controller: controller, rules: rules)));
    controller.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final strings = controller.strings;
        final s = screenScale(context);
        // the table to play next has the remote's focus
        final next = kTour
            .firstWhere((r) => controller.stars(r.table) == 0, orElse: () => kTour.first)
            .table;

        Widget tile(Rules rules) {
          final t = rules.table;
          final open = controller.isOpen(t);
          final color = AppConfig.sky[stopOf(t)][0];
          return Expanded(
            child: Padding(
              padding: EdgeInsets.all(5 * s),
              child: FocusCard(
                key: ValueKey('table-$t'),
                autofocus: t == next,
                radius: 16 * s,
                color: open
                    ? (t == next ? AppConfig.box : color)
                    : Color.alphaBlend(const Color(0xA0201838), color),
                semanticLabel: strings.t('table', {'n': '$t'}),
                onTap: open
                    ? () => _play(context, rules)
                    : () => ScaffoldMessenger.of(context)
                      ..clearSnackBars()
                      ..showSnackBar(SnackBar(
                          duration: const Duration(seconds: 2),
                          content: Text(strings.t('locked'), style: const TextStyle(fontSize: 18)))),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16 * s),
                    border: t == next ? Border.all(color: AppConfig.gold, width: 3 * s) : null,
                  ),
                  padding: EdgeInsets.all(8 * s),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      children: [
                        Row(
                          children: [
                            if (!open)
                              Icon(Icons.lock_rounded, size: 24 * s, color: Colors.white54),
                            Text('$t',
                                style: TextStyle(
                                    fontSize: 30 * s,
                                    height: 1.1,
                                    fontWeight: FontWeight.w800,
                                    color: open ? Colors.white : Colors.white54)),
                            SizedBox(width: 8 * s),
                            for (final who in rules.rivals)
                              Padding(
                                padding: EdgeInsets.only(left: 2 * s),
                                child: SizedBox(
                                    width: 32 * s,
                                    height: 32 * s,
                                    child: CustomPaint(painter: RivalPainter(who))),
                              ),
                          ],
                        ),
                        SizedBox(height: 5 * s),
                        SizedBox(
                          height: 24 * s,
                          child: Row(
                            children: [
                              for (final (rank, _) in powersOf(rules))
                                Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 2 * s),
                                  child: SizedBox(
                                      width: 24 * s,
                                      height: 24 * s,
                                      child: CustomPaint(painter: PowerPainter(rank))),
                                ),
                            ],
                          ),
                        ),
                        StarRow(controller.stars(t), size: 24 * s),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        return Scaffold(
          body: AppBackground(
            stop: stopOf(next),
            child: SafeArea(
              child: Padding(
                padding: EdgeInsets.all(14 * s),
                child: Column(
                  children: [
                    Row(
                      children: [
                        BackCard(label: strings.t('menu'), scale: s),
                        SizedBox(width: 14 * s),
                        Text(strings.t('tour'),
                            style: TextStyle(
                                fontSize: 32 * s,
                                fontWeight: FontWeight.w800,
                                color: AppConfig.gold)),
                        SizedBox(width: 20 * s),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: FitText(
                                strings.t('tour_sub', {
                                  'n': '${controller.tablesDone}',
                                  's': '${controller.allStars}',
                                }),
                                style: TextStyle(fontSize: 20 * s, color: Colors.white)),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 6 * s),
                    for (var stop = 0; stop < kStops; stop++)
                      Expanded(
                        child: Row(
                          children: [
                            SizedBox(
                              width: 130 * s,
                              child: FitText(strings.t('stop_$stop'),
                                  style: TextStyle(
                                      fontSize: 22 * s,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white)),
                            ),
                            for (var i = 0; i < kTablesPerStop; i++)
                              tile(kTour[stop * kTablesPerStop + i]),
                          ],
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
