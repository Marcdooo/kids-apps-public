import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_config.dart';
import '../core/app_controller.dart';
import '../core/rate_prompt.dart';
import '../game/hangman_logic.dart';
import 'balloon_paint.dart';
import 'keyboard_view.dart';
import 'widgets.dart';

enum PlayMode { solo, duel }

enum _Phase { typing, handover, playing }

/// One word at a time. In the one-player game the app picks the word; in the two-player game one
/// player types a secret word, hands the device over, and the other guesses. Then they swap.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.controller,
    required this.mode,
    this.word,
    this.random,
  });

  final AppController controller;
  final PlayMode mode;

  /// One-player game only: the first word (tests and store pictures); otherwise a random one.
  final String? word;

  final Random? random;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(vsync: this, duration: const Duration(milliseconds: 450));
  late final Random _random = widget.random ?? Random();

  HangmanGame? _game;
  _Phase _phase = _Phase.playing;
  String _typed = '';
  int _maker = 0;
  final List<int> _scores = [0, 0];
  int _popIndex = -1;
  bool _counted = false;

  AppController get c => widget.controller;
  bool get _solo => widget.mode == PlayMode.solo;

  @override
  void initState() {
    super.initState();
    _pop.value = 1.0;
    if (_solo) {
      _game = HangmanGame(widget.word ?? c.nextWord());
    } else {
      _phase = _Phase.typing;
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  String _player(int i) => c.strings.t('player', {'n': '${i + 1}'});

  // ---------------------------------------------------------------- play

  void _startPop(int index) {
    _popIndex = index;
    _pop.forward(from: 0);
  }

  void _letter(String letter) {
    if (_phase == _Phase.typing) {
      if (_typed.length < maxSecret) setState(() => _typed += letter);
      return;
    }
    final g = _game;
    if (g == null || _phase != _Phase.playing || g.over) return;
    final result = g.guess(letter);
    if (result == Guess.ignored) return;
    setState(() {
      if (result == Guess.miss) _startPop(g.livesLeft);
    });
    if (g.over) _finish();
  }

  void _delete() {
    if (_phase == _Phase.typing && _typed.isNotEmpty) {
      setState(() => _typed = _typed.substring(0, _typed.length - 1));
    }
  }

  void _confirmWord() {
    if (_typed.length < minSecret) return;
    setState(() => _phase = _Phase.handover);
  }

  void _startGuessing() {
    setState(() {
      _game = HangmanGame(_typed);
      _phase = _Phase.playing;
      _counted = false;
      _popIndex = -1;
      _pop.value = 1.0;
    });
  }

  void _hint() {
    final g = _game;
    if (g == null || _phase != _Phase.playing) return;
    if (g.hint(_random) == null) return;
    setState(() => _startPop(g.livesLeft));
    if (g.over) _finish();
  }

  void _finish() {
    if (_counted) return;
    _counted = true;
    final g = _game!;
    if (_solo) {
      c.recordResult(won: g.won);
    } else {
      _scores[g.won ? 1 - _maker : _maker]++;
    }
  }

  Future<void> _next() async {
    if (_solo) {
      await RatePrompt.afterSession(context, c.strings, gate: true);
      if (!mounted) return;
      setState(() {
        _game = HangmanGame(c.nextWord());
        _counted = false;
        _popIndex = -1;
        _pop.value = 1.0;
      });
    } else {
      setState(() {
        _maker = 1 - _maker;
        _typed = '';
        _game = null;
        _phase = _Phase.typing;
        _counted = false;
        _popIndex = -1;
        _pop.value = 1.0;
      });
    }
  }

  KeyEventResult _hardwareKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.backspace) {
      if (_phase == _Phase.typing) {
        _delete();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    final ch = event.character;
    if (ch == null || ch.isEmpty) return KeyEventResult.ignored;
    final clean = c.cleanWord(ch);
    if (clean.length != 1) return KeyEventResult.ignored;
    _letter(clean);
    return KeyEventResult.handled;
  }

  // ---------------------------------------------------------------- building

  Widget _scene(double s) {
    final g = _game;
    final mood = g == null || !g.over ? Mood.play : (g.won ? Mood.win : Mood.lose);
    return Container(
      key: const ValueKey('scene'),
      decoration: BoxDecoration(
        color: const Color(0x33FFFFFF),
        borderRadius: BorderRadius.circular(18 * s),
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox.expand(
        child: RepaintBoundary(
          child: CustomPaint(
            painter: BalloonPainter(
              lives: maxLives,
              left: g?.livesLeft ?? maxLives,
              mood: mood,
              popIndex: _popIndex,
              pop: _pop,
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar(double s) {
    final strings = c.strings;
    final g = _game;
    String title;
    if (!_solo) {
      title = strings.t('score_line', {
        'a': _player(0),
        'x': '${_scores[0]}',
        'b': _player(1),
        'y': '${_scores[1]}',
      });
    } else {
      title = strings.t('cat_${c.category}');
    }
    return SizedBox(
      height: 50 * s,
      child: Row(
        children: [
          SizedBox(
            width: 56 * s,
            child: FocusCard(
              key: const ValueKey('back'),
              onTap: () => Navigator.of(context).maybePop(),
              radius: 14,
              semanticLabel: strings.t('menu'),
              child: Center(child: Icon(Icons.arrow_back, size: 28 * s, color: AppConfig.ink)),
            ),
          ),
          SizedBox(width: 10 * s),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FitText(
                title,
                align: TextAlign.left,
                style: TextStyle(color: Colors.white, fontSize: 24 * s, fontWeight: FontWeight.w900),
              ),
            ),
          ),
          if (_solo && c.streak > 1)
            Padding(
              padding: EdgeInsets.only(right: 10 * s),
              child: FitText(
                strings.t('streak', {'n': '${c.streak}'}),
                style: TextStyle(color: AppConfig.gold, fontSize: 20 * s, fontWeight: FontWeight.w900),
              ),
            ),
          if (g != null && _phase == _Phase.playing)
            SizedBox(
              width: 130 * s,
              child: FocusCard(
                key: const ValueKey('hint'),
                onTap: g.canHint ? _hint : null,
                color: AppConfig.gold,
                radius: 14,
                semanticLabel: strings.t('hint'),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.lightbulb, size: 24 * s, color: AppConfig.ink),
                    SizedBox(width: 6 * s),
                    Flexible(
                      child: FitText(strings.t('hint'),
                          style: TextStyle(color: AppConfig.ink, fontSize: 20 * s, fontWeight: FontWeight.w900)),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _slots() {
    final g = _game;
    if (_phase == _Phase.handover) {
      return Center(child: Icon(Icons.lock, size: 48 * screenScale(context), color: Colors.white70));
    }
    if (_phase == _Phase.typing) {
      return Center(
        child: WordSlots(
          letters: [
            ..._typed.split(''),
            if (_typed.length < maxSecret) null,
          ],
        ),
      );
    }
    final word = g!.letters;
    final missed = <int>{};
    final letters = <String?>[];
    for (var i = 0; i < word.length; i++) {
      final shown = g.shown(i);
      if (shown == null && g.lost) {
        letters.add(word[i]);
        missed.add(i);
      } else {
        letters.add(shown);
      }
    }
    return Center(child: WordSlots(letters: letters, missed: missed));
  }

  List<KeyItem> _keys() {
    final g = _game;
    final strings = c.strings;
    final items = <KeyItem>[];
    final letters = c.bank.alphabet.split('');
    for (var i = 0; i < letters.length; i++) {
      final l = letters[i];
      var state = KeyState.normal;
      if (_phase == _Phase.playing && g != null && g.tried.contains(l)) {
        state = g.word.contains(l) ? KeyState.hit : KeyState.miss;
      }
      items.add(KeyItem(id: l, label: l, state: state, autofocus: i == 0, onTap: () => _letter(l)));
    }
    if (_phase == _Phase.typing) {
      items.add(KeyItem(
        id: 'delete',
        label: strings.t('delete'),
        icon: Icons.backspace,
        state: KeyState.action,
        onTap: _delete,
      ));
      items.add(KeyItem(
        id: 'ok',
        label: strings.t('ok'),
        icon: Icons.check,
        state: _typed.length >= minSecret ? KeyState.action : KeyState.off,
        onTap: _confirmWord,
      ));
    }
    return items;
  }

  Widget _card(double s, {required String title, String? text, required String buttonKey, required String button, required VoidCallback onTap, String? extra}) {
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 520 * s),
          child: Container(
        padding: EdgeInsets.all(18 * s),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22 * s),
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 12, offset: Offset(0, 4))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FitText(title, style: TextStyle(color: AppConfig.ink, fontSize: 34 * s, fontWeight: FontWeight.w900)),
            if (text != null) ...[
              SizedBox(height: 8 * s),
              Text(text,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppConfig.ink, fontSize: 22 * s, fontWeight: FontWeight.w700)),
            ],
            if (extra != null) ...[
              SizedBox(height: 6 * s),
              FitText(extra, style: TextStyle(color: const Color(0xFF546E7A), fontSize: 20 * s, fontWeight: FontWeight.w800)),
            ],
            SizedBox(height: 14 * s),
            SizedBox(
              width: 240 * s,
              height: 56 * s,
              child: FocusCard(
                key: ValueKey(buttonKey),
                onTap: onTap,
                color: AppConfig.gold,
                autofocus: true,
                radius: 16,
                semanticLabel: button,
                child: Center(
                  child: FitText(button, style: TextStyle(color: AppConfig.ink, fontSize: 26 * s, fontWeight: FontWeight.w900)),
                ),
              ),
            ),
          ],
        ),
          ),
        ),
      ),
    );
  }

  Widget _bottom(double s) {
    final strings = c.strings;
    final g = _game;
    if (_phase == _Phase.handover) {
      return _card(
        s,
        title: strings.t('pass_title', {'name': _player(1 - _maker)}),
        text: strings.t('pass_text'),
        buttonKey: 'start',
        button: strings.t('start'),
        onTap: _startGuessing,
      );
    }
    if (_phase == _Phase.playing && g != null && g.over) {
      final extra = _solo
          ? strings.t('stats_line', {'wins': '${c.wins}', 'best': '${c.bestStreak}'})
          : strings.t('score_line', {
              'a': _player(0),
              'x': '${_scores[0]}',
              'b': _player(1),
              'y': '${_scores[1]}',
            });
      return _card(
        s,
        title: strings.t(g.won ? 'win' : 'lose'),
        text: g.won ? null : strings.t('word_was', {'word': g.word}),
        extra: extra,
        buttonKey: _solo ? 'next' : 'next_round',
        button: strings.t(_solo ? 'next' : 'next_round'),
        onTap: _next,
      );
    }
    return KeyboardView(items: _keys());
  }

  @override
  Widget build(BuildContext context) {
    final s = screenScale(context);
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final strings = c.strings;
        final prompt = _phase == _Phase.typing
            ? strings.t('secret_title', {'name': _player(_maker)})
            : null;
        return Focus(
          onKeyEvent: _hardwareKey,
          child: Scaffold(
            backgroundColor: AppConfig.bgBottom,
            body: AppBackground(
              child: SafeArea(
                child: Padding(
                  padding: EdgeInsets.all(10 * s),
                  child: LayoutBuilder(builder: (context, box) {
                    final portrait = box.maxWidth < box.maxHeight;
                    final board = Column(
                      children: [
                        if (prompt != null)
                          Padding(
                            padding: EdgeInsets.only(top: 4 * s),
                            child: FitText(prompt,
                                key: const ValueKey('prompt'),
                                style: TextStyle(color: Colors.white, fontSize: 26 * s, fontWeight: FontWeight.w900)),
                          ),
                        Expanded(flex: 3, child: _slots()),
                        Expanded(flex: 7, child: _bottom(s)),
                      ],
                    );
                    if (portrait) {
                      return Column(children: [
                        _topBar(s),
                        SizedBox(height: 8 * s),
                        Expanded(flex: 4, child: _scene(s)),
                        SizedBox(height: 8 * s),
                        Expanded(flex: 7, child: board),
                      ]);
                    }
                    return Column(children: [
                      _topBar(s),
                      SizedBox(height: 8 * s),
                      Expanded(
                        child: Row(children: [
                          Expanded(flex: 4, child: _scene(s)),
                          SizedBox(width: 12 * s),
                          Expanded(flex: 6, child: board),
                        ]),
                      ),
                    ]);
                  }),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
