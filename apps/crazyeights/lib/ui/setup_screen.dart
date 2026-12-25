import 'package:flutter/material.dart';

import '../core/app_config.dart';
import '../core/app_controller.dart';
import '../game/rules.dart';
import 'game_screen.dart';
import 'table_info.dart';
import 'tour_art.dart';
import 'widgets.dart';

/// Sets up a table of your own: players, points, cards and powers.
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  late Rules _rules = widget.controller.freeTable;

  /// Who sits at a table with one, two or three opponents.
  static const _company = [
    [1],
    [1, 5],
    [1, 5, 4],
  ];

  void _set({List<int>? rivals, int? limit, int? cards, int? power}) {
    final r = _rules;
    setState(() {
      _rules = Rules(
        id: 'free',
        limit: limit ?? r.limit,
        rivals: rivals ?? r.rivals,
        handSize: cards ?? r.handSize,
        twos: power == 2 ? !r.twos : r.twos,
        queens: power == 12 ? !r.queens : r.queens,
        aces: power == 1 ? !r.aces : r.aces,
        sevens: power == 7 ? !r.sevens : r.sevens,
      );
    });
  }

  Future<void> _play() async {
    await widget.controller.setFreeTable(_rules);
    if (!mounted) return;
    if (!await showTableInfo(context, widget.controller.strings, _rules) || !mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => GameScreen(controller: widget.controller, rules: _rules)));
    widget.controller.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.controller.strings;
    final s = screenScale(context);

    Widget pick(String key, Widget child, bool on, VoidCallback onTap) => Padding(
          padding: EdgeInsets.symmetric(horizontal: 6 * s),
          child: FocusCard(
            key: ValueKey(key),
            radius: 16 * s,
            color: on ? AppConfig.gold : AppConfig.box,
            semanticLabel: key,
            onTap: onTap,
            child: SizedBox(
                width: 128 * s, height: 76 * s, child: Center(child: child)),
          ),
        );

    Widget number(String key, int n, bool on, VoidCallback onTap) => pick(
        '$key-$n',
        Text('$n',
            style: TextStyle(
                fontSize: 28 * s,
                fontWeight: FontWeight.w800,
                color: on ? Colors.black87 : Colors.white)),
        on,
        onTap);

    Widget row(String label, List<Widget> children) => Expanded(
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FitText(strings.t(label),
                      style: TextStyle(
                          fontSize: 26 * s, fontWeight: FontWeight.w700, color: Colors.white)),
                ),
              ),
              Expanded(
                flex: 5,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(children: children),
                ),
              ),
            ],
          ),
        );

    Widget power(int rank, bool on) => pick(
          'power-$rank',
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(switch (rank) { 1 => 'A', 12 => 'Q', _ => '$rank' },
                  style: TextStyle(
                      fontSize: 28 * s,
                      fontWeight: FontWeight.w800,
                      color: on ? Colors.black87 : Colors.white54)),
              SizedBox(width: 10 * s),
              SizedBox(
                  width: 42 * s,
                  height: 42 * s,
                  child: CustomPaint(painter: PowerPainter(rank, off: !on))),
            ],
          ),
          on,
          () => _set(power: rank),
        );

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(24 * s, 14 * s, 24 * s, 14 * s),
            child: Column(
              children: [
                Row(
                  children: [
                    BackCard(label: strings.t('menu'), scale: s),
                    SizedBox(width: 14 * s),
                    Text(strings.t('free'),
                        style: TextStyle(
                            fontSize: 32 * s,
                            fontWeight: FontWeight.w800,
                            color: AppConfig.gold)),
                  ],
                ),
                SizedBox(height: 8 * s),
                row('set_players', [
                  for (final who in _company)
                    number('players', who.length + 1, _rules.rivals.length == who.length,
                        () => _set(rivals: who)),
                ]),
                row('set_points', [
                  for (final n in const [50, 100, 150])
                    number('points', n, _rules.limit == n, () => _set(limit: n)),
                ]),
                row('set_cards', [
                  for (final n in const [5, 7, 9])
                    number('cards', n, _rules.handSize == n, () => _set(cards: n)),
                ]),
                row('set_powers', [
                  power(2, _rules.twos),
                  power(12, _rules.queens),
                  power(1, _rules.aces),
                  power(7, _rules.sevens),
                ]),
                SizedBox(height: 8 * s),
                FocusCard(
                  key: const ValueKey('setup-play'),
                  autofocus: true,
                  radius: 20 * s,
                  semanticLabel: strings.t('play'),
                  onTap: _play,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 60 * s, vertical: 14 * s),
                    child: Text(strings.t('play'),
                        style: TextStyle(
                            fontSize: 28 * s,
                            fontWeight: FontWeight.w800,
                            color: Colors.black87)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
