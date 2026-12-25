import 'dart:math';

import 'package:flutter/material.dart';

import '../core/store_links.dart';
import '../core/strings.dart';

/// "Our apps": a button to the developer's other apps and one to rate this app.
/// With [gate] a multiplication question for a grown-up comes first (apps for children).
class StoreLinksSection extends StatelessWidget {
  const StoreLinksSection({super.key, required this.strings, this.gate = true, this.random});

  final Strings strings;
  final bool gate;

  /// For tests: decides the question and the order of the answers.
  final Random? random;

  Future<bool> _grownUp(BuildContext context) async {
    final rnd = random ?? Random();
    final a = 6 + rnd.nextInt(4);
    final b = 6 + rnd.nextInt(4);
    final right = a * b;
    final answers = <int>{right, right + a, right - b}.toList()..shuffle(rnd);
    final passed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.t('gate_title')),
        content: Text(strings.t('gate_text', {'a': '$a', 'b': '$b'})),
        actions: [
          for (final n in answers)
            TextButton(
              key: ValueKey(n == right ? 'gate-right' : 'gate-wrong-$n'),
              onPressed: () => Navigator.of(context).pop(n == right),
              child: Text('$n'),
            ),
          TextButton(
            key: const ValueKey('gate-cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(strings.t('gate_cancel')),
          ),
        ],
      ),
    );
    return passed == true;
  }

  Future<void> _go(BuildContext context, Future<bool> Function() open) async {
    final messenger = ScaffoldMessenger.of(context);
    if (gate && !await _grownUp(context)) return;
    if (!await open()) {
      messenger.showSnackBar(SnackBar(content: Text(strings.t('store_error'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(strings.t('store_title'), style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            OutlinedButton(
              key: const ValueKey('store-more'),
              onPressed: () => _go(context, StoreLinks.openMoreApps),
              child: Text(strings.t('store_more')),
            ),
            OutlinedButton(
              key: const ValueKey('store-rate'),
              onPressed: () => _go(context, StoreLinks.openRate),
              child: Text(strings.t('store_rate')),
            ),
          ],
        ),
      ],
    );
  }
}
