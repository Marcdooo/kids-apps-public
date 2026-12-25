import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'store_links.dart';
import 'strings.dart';

/// When to ask for a rating. Pure rules, so they can be tested without a screen.
class RateRules {
  RateRules._();

  /// Finished sessions (games, quizzes, timers) before the first question.
  static const int firstAfter = 3;

  /// More sessions after "Later" before the second (and last) question.
  static const int again = 10;

  /// The question is shown at most this many times.
  static const int maxAsks = 2;

  static bool shouldAsk({
    required int sessions,
    required int asks,
    required bool done,
    required int lastAskAt,
    bool happy = true,
  }) {
    // only right after a win or a good result: people say yes when they are happy
    if (!happy || done || asks >= maxAsks) return false;
    final need = asks == 0 ? firstAfter : lastAskAt + again;
    return sessions >= need;
  }
}

/// A small, polite "rate this app" question after a few finished sessions.
/// Everything is counted on the device only (own keys in shared_preferences); nothing is sent.
/// It never throws: when the storage or the store cannot be used, nothing happens.
class RatePrompt {
  RatePrompt._();

  static const String _sessions = 'rate_sessions';
  static const String _asks = 'rate_asks';
  static const String _lastAt = 'rate_last_at';
  static const String _done = 'rate_done';

  /// Call once when a session is over and no game is in progress.
  /// With [gate] (apps for children) a multiplication question for a grown-up comes before the store opens.
  static Future<void> afterSession(
    BuildContext context,
    Strings strings, {
    bool gate = false,
    bool happy = true,
    Random? random,
  }) async {
    final SharedPreferences prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {
      return;
    }
    int sessions;
    int asks;
    int lastAt;
    bool done;
    try {
      sessions = (prefs.getInt(_sessions) ?? 0) + 1;
      asks = prefs.getInt(_asks) ?? 0;
      lastAt = prefs.getInt(_lastAt) ?? 0;
      done = prefs.getBool(_done) ?? false;
      await prefs.setInt(_sessions, sessions);
    } catch (_) {
      return;
    }
    if (!RateRules.shouldAsk(sessions: sessions, asks: asks, done: done, lastAskAt: lastAt, happy: happy)) return;
    try {
      // counted before it is shown, so a crash or the Back key cannot make it come back at once
      await prefs.setInt(_asks, asks + 1);
      await prefs.setInt(_lastAt, sessions);
    } catch (_) {}
    if (!context.mounted) return;

    final choice = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.t('rate_title')),
        content: Text(strings.t(gate ? 'rate_text_gate' : 'rate_text')),
        actions: [
          TextButton(
            key: const ValueKey('rate-no'),
            onPressed: () => Navigator.of(context).pop('no'),
            child: Text(strings.t('rate_no')),
          ),
          TextButton(
            key: const ValueKey('rate-later'),
            onPressed: () => Navigator.of(context).pop('later'),
            child: Text(strings.t('rate_later')),
          ),
          FilledButton(
            key: const ValueKey('rate-yes'),
            autofocus: true,
            onPressed: () => Navigator.of(context).pop('yes'),
            child: Text(strings.t('rate_yes')),
          ),
        ],
      ),
    );

    if (choice == 'no') {
      try {
        await prefs.setBool(_done, true);
      } catch (_) {}
    } else if (choice == 'yes') {
      if (!context.mounted) return;
      if (gate && !await _grownUp(context, strings, random)) return;
      final opened = await StoreLinks.openRate();
      if (opened) {
        try {
          await prefs.setBool(_done, true);
        } catch (_) {}
      }
    }
  }

  static Future<bool> _grownUp(BuildContext context, Strings strings, Random? random) async {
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
}

/// Wrap a result screen in this: when it is shown, one finished session is counted and,
/// after a short pause (so the stars can finish), the rating question may appear.
class RateAsker extends StatefulWidget {
  const RateAsker({
    super.key,
    required this.strings,
    required this.child,
    this.gate = false,
    this.happy = true,
    this.delay = const Duration(milliseconds: 1800),
  });

  final Strings strings;
  final Widget child;
  final bool gate;
  final bool happy;
  final Duration delay;

  @override
  State<RateAsker> createState() => _RateAskerState();
}

class _RateAskerState extends State<RateAsker> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.delay, () {
      if (!mounted) return;
      RatePrompt.afterSession(context, widget.strings, gate: widget.gate, happy: widget.happy);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
