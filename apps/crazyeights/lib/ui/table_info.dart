import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../game/rules.dart';
import 'tour_art.dart';

/// The name of a table: "Harbor · Table 3", or the free table.
String tableName(Strings strings, Rules rules) {
  final t = rules.table;
  if (t == 0) return strings.t('free');
  return '${strings.t('stop_${stopOf(t)}')} · ${strings.t('table', {'n': '$t'})}';
}

/// The powers that are used at a table, as (rank, text key).
List<(int, String)> powersOf(Rules rules) => [
      if (rules.twos) (2, 'rule_twos'),
      if (rules.queens) (12, 'rule_queens'),
      if (rules.aces) (1, 'rule_aces'),
      if (rules.sevens) (7, 'rule_sevens'),
    ];

/// Tells who sits at a table and which cards do something there. True when the player wants to
/// play.
Future<bool> showTableInfo(BuildContext context, Strings strings, Rules rules) async {
  const text = TextStyle(fontSize: 18);
  const bold = TextStyle(fontSize: 18, fontWeight: FontWeight.w800);
  Widget rule(Widget sign, String card, String what) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            SizedBox(width: 36, height: 36, child: sign),
            const SizedBox(width: 12),
            Expanded(
              child: Text.rich(
                  TextSpan(children: [TextSpan(text: '$card: ', style: bold), TextSpan(text: what)]),
                  style: text),
            ),
          ],
        ),
      );
  final yes = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(tableName(strings, rules)),
      content: SizedBox(
        width: 620,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  strings.t('table_info', {
                    'p': '${rules.players}',
                    'c': '${rules.handSize}',
                    'n': '${rules.limit}',
                  }),
                  style: bold),
              const SizedBox(height: 10),
              Wrap(
                spacing: 18,
                runSpacing: 8,
                children: [
                  for (final who in rules.rivals)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                            width: 48, height: 48, child: CustomPaint(painter: RivalPainter(who))),
                        const SizedBox(width: 8),
                        Text(kRivals[who].name, style: bold),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 10),
              rule(
                  const DecoratedBox(
                    decoration: BoxDecoration(color: Color(0xFFFFB300), shape: BoxShape.circle),
                    child: Icon(Icons.star_rounded, color: Colors.white),
                  ),
                  '8',
                  strings.t('rule_eights')),
              for (final (rank, key) in powersOf(rules))
                rule(CustomPaint(painter: PowerPainter(rank)),
                    switch (rank) { 1 => 'A', 12 => 'Q', _ => '$rank' }, strings.t(key)),
              if (rules.table > 0) ...[
                const SizedBox(height: 8),
                Text(strings.t('stars_rule'), style: const TextStyle(fontSize: 15)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(strings.t('cancel')),
        ),
        FilledButton(
          key: const ValueKey('table-play'),
          autofocus: true,
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(strings.t('play')),
        ),
      ],
    ),
  );
  return yes ?? false;
}
