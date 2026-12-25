import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_config.dart';
import '../core/app_controller.dart';
import '../core/rate_prompt.dart';
import '../core/strings.dart';
import '../game/crazy.dart';
import 'board_view.dart';
import 'card_art.dart';
import 'table_info.dart';
import 'tour_art.dart';
import 'widgets.dart';

/// One game: the table, the scores and the buttons. The opponents move by themselves,
/// about one step a second.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.controller,
    required this.rules,
    this.game,
    this.seed,
    this.cursor,
    this.hint,
    this.autoPlay = true,
  });

  final AppController controller;
  final Rules rules;

  /// A game that is already in progress (the saved game, tests, store pictures).
  /// A new deal is made when null.
  final Crazy? game;

  /// Seed of the random generator for a new deal (random when null).
  final int? seed;

  /// Starting highlights (store pictures).
  final Spot? cursor;
  final Hint? hint;

  /// False keeps the opponents still (store pictures, some tests).
  final bool autoPlay;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late Crazy _game;
  Hint? _hint;
  Spot _cursor = const Spot('hand', 0);
  bool _keyMode = false;
  bool _touched = false;
  bool _finished = false;
  bool _dialogOpen = false;
  String? _notice;
  String? _aiNote;
  Map<String, String> _aiArgs = const {};

  /// The eight waiting for the player to name a suit.
  int? _choosing;
  Timer? _aiTimer;
  Timer? _noticeTimer;
  Size _boardSize = const Size(800, 500);
  final FocusNode _boardFocus = FocusNode(debugLabel: 'board');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _game = widget.game ?? _makeGame(widget.seed);
    _touched = widget.game != null;
    _hint = widget.hint;
    _cursor = widget.cursor ?? _homeSpot();
    _keyMode = widget.cursor != null;
    _boardFocus.addListener(() {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _advance());
  }

  Crazy _makeGame(int? seed) {
    final rnd = Random(seed ?? DateTime.now().microsecondsSinceEpoch);
    return Crazy.start(widget.rules, rnd);
  }

  /// Where the remote's cursor starts: on the stock when you have to draw, else on the first
  /// card you can play.
  Spot _homeSpot() {
    final g = _game;
    if (g.mustDraw(0)) return const Spot('stock');
    final hand = g.hands[0];
    final i = hand.indexWhere(g.canPlay);
    return Spot('hand', i < 0 ? 0 : i);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _aiTimer?.cancel();
    _noticeTimer?.cancel();
    _save();
    _boardFocus.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _save();
  }

  void _save() {
    if (_finished || !_touched) return;
    widget.controller.saveGame(_game.encode());
  }

  // ------------------------------------------------------------ the flow of the game

  /// Decides what happens next: an opponent moves, a hand ends.
  void _advance() {
    _aiTimer?.cancel();
    if (!mounted || !widget.autoPlay || _finished) return;
    if (_game.handOver) {
      _aiTimer = Timer(const Duration(milliseconds: 1400), _handOver);
    } else if (_game.turn != 0) {
      _aiTimer = Timer(const Duration(milliseconds: 900), _aiMove);
    } else if (_game.mustPass(0)) {
      _aiTimer = Timer(const Duration(milliseconds: 1200), _autoPass);
    }
  }

  void _aiMove() {
    if (!mounted || _game.handOver || _game.turn == 0) return;
    final p = _game.turn;
    final name = _name(p);
    final owed = _game.pending;
    final what = _game.aiStep(p);
    _aiArgs = {'name': name};
    if (what == 'play') {
      if (isEight(_game.top)) {
        _aiNote = 'msg_ai_eight';
        _aiArgs = {'name': name, 'suit': widget.controller.strings.t('suit_${_game.suit}')};
      } else {
        _aiNote = 'msg_ai_play';
      }
    } else if (what == 'draw') {
      _aiNote = 'msg_ai_draw';
    } else if (what == 'take') {
      _aiNote = 'msg_ai_take';
      _aiArgs = {'name': name, 'n': '$owed'};
    } else if (what == 'pass') {
      _aiNote = 'msg_ai_pass';
    }
    _touched = true;
    if (_game.turn == 0 && !_game.handOver) _cursor = _homeSpot();
    setState(() {});
    _save();
    _advance();
  }

  /// The name of the player in seat [p].
  String _name(int p) =>
      p == 0 ? widget.controller.strings.t('p0') : kRivals[_game.rules.rivals[p - 1]].name;

  /// What the last power card did, as a line of text (empty for none).
  String _powerLine(Strings strings) {
    final w = _game.power;
    if (w == null || _game.handOver) return '';
    // whoever played it sits before the player whose turn it is; a swap needs both names
    return switch (w.kind) {
      'draw' => strings.t('pow_draw', {'n': '${w.count}'}),
      'skip' => strings.t('pow_skip', {'name': _name(w.target)}),
      'swap' => strings.t('pow_swap', {'a': _name(_swapper), 'b': _name(w.target)}),
      _ => strings.t('pow_reverse'),
    };
  }

  /// Who played the last seven: the seat before the one to move.
  int get _swapper => _game.after(_game.turn, -1);

  void _autoPass() {
    if (!mounted || _game.handOver || !_game.mustPass(0)) return;
    _game.pass(0);
    _aiNote = 'msg_you_pass';
    _aiArgs = const {};
    _touched = true;
    setState(() {});
    _save();
    _advance();
  }

  void _after() {
    _touched = true;
    _hint = null;
    _notice = null;
    _choosing = null;
    final g = _game;
    if (g.turn == 0 && !g.handOver) {
      final hand = g.hands[0];
      final i = hand.indexOf(g.lastDrawn);
      if (g.mustDraw(0)) {
        _cursor = const Spot('stock');
      } else if (i >= 0) {
        _cursor = Spot('hand', i);
      } else {
        _cursor = Spot('hand', min(_cursor.index, max(0, hand.length - 1)));
      }
    } else {
      _cursor = Spot('hand', min(_cursor.index, max(0, g.hands[0].length - 1)));
    }
    setState(() {});
    _save();
    _advance();
  }

  String _describe(Strings strings, HandResult r) {
    final String line;
    if (r.blocked) {
      line = r.draw
          ? strings.t('res_blocked_draw')
          : strings.t(r.winner == 0 ? 'res_blocked_win' : 'res_blocked_lose',
              {'pts': '${r.points}', 'name': _name(max(0, r.winner))});
    } else {
      line = strings.t(r.winner == 0 ? 'res_win' : 'res_lose',
          {'pts': '${r.points}', 'name': _name(r.winner)});
    }
    return line;
  }

  Future<void> _handOver() async {
    if (_dialogOpen || _finished || !_game.handOver) return;
    _dialogOpen = true;
    final g = _game;
    final strings = widget.controller.strings;
    final over = g.phase == Phase.gameEnd;
    final won = over && g.scores.skip(1).every((s) => s < g.scores[0]);
    final table = g.rules.table;
    final stars = over && table > 0 ? starsFor(g.rules, g.scores) : 0;
    if (over) {
      _finished = true;
      widget.controller.saveGame(null);
      if (table > 0) {
        await widget.controller.addStars(table, stars);
      } else if (won) {
        await widget.controller.addWin(g.rules.id);
      }
    } else {
      widget.controller.saveGame(g.encode());
    }
    if (!mounted) return;
    setState(() {});
    final r = g.result!;
    final best = List.generate(g.players, (p) => p)
      ..sort((a, b) => g.scores[b].compareTo(g.scores[a]));
    final second = !won && stars > 0;
    final title = !over
        ? strings.t('hand_title', {'n': '${g.handNo + 1}'})
        : strings.t(won ? 'win_title' : (second ? 'second_title' : 'lose_title'));
    final extra = over
        ? '${strings.t(won ? 'win_text' : (second ? 'second_text' : 'lose_text'), {
                'limit': '${g.rules.limit}',
                'name': _name(best.first),
              })}\n\n'
        : '';
    final next = over && table > 0 && table < kTour.length && widget.controller.isOpen(table + 1);
    const big = TextStyle(fontSize: 19);
    final choice = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (over && table > 0)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(
                      color: AppConfig.box, borderRadius: BorderRadius.circular(30)),
                  child: StarRow(stars, size: 44),
                ),
              Text('$extra${_describe(strings, r)}', style: big),
              const SizedBox(height: 14),
              for (final p in best)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 36,
                        height: 36,
                        child: p == 0
                            ? const Icon(Icons.person, size: 32)
                            : CustomPaint(painter: RivalPainter(g.rules.rivals[p - 1])),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          strings.t('score_row', {
                            'name': _name(p),
                            'x': '${g.scores[p]}',
                            'y': '${r.left[p]}',
                          }),
                          style: p == 0 ? big.copyWith(fontWeight: FontWeight.w800) : big,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop('menu'),
            child: Text(strings.t('menu')),
          ),
          TextButton(
            autofocus: !next,
            onPressed: () => Navigator.of(context).pop('again'),
            child: Text(strings.t(over ? 'play_again' : 'next_hand')),
          ),
          if (next)
            FilledButton(
              autofocus: true,
              onPressed: () => Navigator.of(context).pop('next'),
              child: Text(strings.t('next_table')),
            ),
        ],
      ),
    );
    _dialogOpen = false;
    if (!mounted) return;
    if (over) {
      await RatePrompt.afterSession(context, strings, happy: won);
      if (!mounted) return;
    }
    if (choice == 'next') {
      final rules = kTour[table];
      if (await showTableInfo(context, strings, rules)) {
        if (mounted) _restart(rules);
        return;
      }
      if (mounted) Navigator.of(context).pop();
    } else if (choice == 'again') {
      if (over) {
        _restart();
      } else {
        _game.nextHand();
        _aiNote = null;
        _hint = null;
        _cursor = _homeSpot();
        setState(() {});
        _save();
        _boardFocus.requestFocus();
        _advance();
      }
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _newGame() async {
    final strings = widget.controller.strings;
    if (_touched && !_finished) {
      final yes = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(strings.t('new_confirm_title')),
          content: Text(strings.t('new_confirm_text'), style: const TextStyle(fontSize: 18)),
          actions: [
            TextButton(
              autofocus: true,
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(strings.t('cancel')),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(strings.t('start')),
            ),
          ],
        ),
      );
      if (yes != true || !mounted) return;
    }
    _restart();
    widget.controller.saveGame(null);
  }

  void _restart([Rules? rules]) {
    _aiTimer?.cancel();
    setState(() {
      _game = Crazy.start(rules ?? _game.rules, Random(DateTime.now().microsecondsSinceEpoch));
      _hint = null;
      _notice = null;
      _aiNote = null;
      _choosing = null;
      _finished = false;
      _touched = false;
      _cursor = _homeSpot();
    });
    _boardFocus.requestFocus();
    _advance();
  }

  // ------------------------------------------------------------ the player's moves

  void _say(String key, [Map<String, String> args = const {}]) {
    _noticeTimer?.cancel();
    setState(() => _notice = widget.controller.strings.t(key, args));
    _noticeTimer = Timer(const Duration(milliseconds: 2600), () {
      if (mounted) setState(() => _notice = null);
    });
  }

  /// A tap (or the remote's select button) on [s].
  void _activate(Spot? s) {
    if (_finished || _game.handOver || _choosing != null) return;
    if (s == null) return;
    final g = _game;
    if (g.turn != 0) {
      _say('msg_wait');
      return;
    }
    _hint = null;
    if (s.zone == 'stock') {
      if (g.pending > 0 || g.mustDraw(0)) {
        g.draw(0);
        _aiNote = null;
        _after();
      } else {
        _say('msg_can_play');
      }
      return;
    }
    if (s.index < 0 || s.index >= g.hands[0].length) return;
    final card = g.hands[0][s.index];
    if (!g.canPlay(card)) {
      if (g.pending > 0) {
        _say('msg_take', {'n': '${g.pending}'});
        return;
      }
      _say(g.mustDraw(0) ? 'msg_draw' : 'msg_cant_play');
      return;
    }
    if (isEight(card)) {
      setState(() => _choosing = card);
      return;
    }
    g.play(0, card);
    _aiNote = null;
    _after();
  }

  /// The player named [suit] for the eight that is waiting.
  void _chooseSuit(int suit) {
    final card = _choosing;
    if (card == null) return;
    _game.play(0, card, nameSuit: suit);
    _aiNote = null;
    _boardFocus.requestFocus();
    _after();
  }

  void _cancelChoice() {
    setState(() => _choosing = null);
    _boardFocus.requestFocus();
  }

  void _showHint() {
    if (_finished || _game.handOver || _choosing != null) return;
    final h = _game.hint();
    if (h == null) {
      _say('msg_wait');
      return;
    }
    setState(() => _hint = h);
    if (h.kind == 'stock') {
      _game.pending > 0 ? _say('msg_take', {'n': '${_game.pending}'}) : _say('msg_draw');
    }
  }

  // ------------------------------------------------------------ keyboard / remote

  Spot? _step(Spot c, LogicalKeyboardKey key) {
    final n = _game.hands[0].length;
    if (key == LogicalKeyboardKey.arrowLeft) {
      if (c.zone == 'hand') return c.index > 0 ? Spot('hand', c.index - 1) : null;
      return null;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      if (c.zone == 'hand') return c.index < n - 1 ? Spot('hand', c.index + 1) : null;
      return null;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      if (c.zone == 'hand') return const Spot('stock');
      return null;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      if (c.zone != 'hand') return Spot('hand', min(_lastHand, max(0, n - 1)));
      return null;
    }
    return null;
  }

  int _lastHand = 0;

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    if (!_keyMode) {
      // The first key press only shows where the cursor is.
      setState(() => _keyMode = true);
      return KeyEventResult.handled;
    }
    final key = event.logicalKey;
    final isArrow = key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.arrowDown;
    if (isArrow) {
      final next = _step(_cursor, key);
      // At the edge of the table the arrow key moves on to the buttons.
      if (next == null) return KeyEventResult.ignored;
      if (next.zone == 'hand') _lastHand = next.index;
      setState(() => _cursor = next);
      return KeyEventResult.handled;
    }
    final isSelect = key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.gameButtonA;
    if (isSelect) {
      _activate(_cursor);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyH || key == LogicalKeyboardKey.gameButtonY) {
      _showHint();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  // ------------------------------------------------------------ screen

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final strings = widget.controller.strings;
        final s = screenScale(context);
        return Scaffold(
          body: AppBackground(
            stop: stopOf(_game.rules.table),
            child: SafeArea(
              child: Stack(
                children: [
                  Padding(
                    padding: EdgeInsets.all(10 * s),
                    child: LayoutBuilder(builder: (context, box) {
                      final panelW = (box.maxWidth * 0.22).clamp(170.0, 360.0 * s);
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: _board(strings)),
                          SizedBox(width: 12 * s),
                          SizedBox(width: panelW, child: _panel(strings, s)),
                        ],
                      );
                    }),
                  ),
                  if (_choosing != null) _suitChooser(strings, s),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// The four suits to pick from after an eight.
  Widget _suitChooser(Strings strings, double s) {
    final four = widget.controller.fourColor;
    Widget button(int suit) {
      return Padding(
        padding: EdgeInsets.all(6 * s),
        child: SizedBox(
          width: 96 * s,
          height: 96 * s,
          child: FocusCard(
            key: ValueKey('suit-$suit'),
            autofocus: suit == (_cheapSuit()),
            radius: 18 * s,
            color: Colors.white,
            semanticLabel: strings.t('suit_$suit'),
            onTap: () => _chooseSuit(suit),
            child: CustomPaint(painter: _SuitPainter(suit, suitColor(suit, four))),
          ),
        ),
      );
    }

    return Positioned.fill(
      // a focus scope of its own: the remote starts on a suit and cannot leave the box
      child: FocusScope(
        key: const ValueKey('suit-scope'),
        autofocus: true,
        child: ColoredBox(
          color: Colors.black54,
          child: Center(
            child: Container(
              constraints: BoxConstraints(maxWidth: 520 * s),
              padding: EdgeInsets.all(18 * s),
              decoration: BoxDecoration(
                color: AppConfig.box,
                borderRadius: BorderRadius.circular(24 * s),
                border: Border.all(color: AppConfig.gold, width: 3),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FitText(
                    strings.t('choose_suit'),
                    style: TextStyle(
                        fontSize: 28 * s, fontWeight: FontWeight.w800, color: AppConfig.gold),
                  ),
                  SizedBox(height: 10 * s),
                  Wrap(
                    alignment: WrapAlignment.center,
                    children: [for (var suit = 0; suit < 4; suit++) button(suit)],
                  ),
                  SizedBox(height: 6 * s),
                  TextButton(
                    key: const ValueKey('suit-cancel'),
                    onPressed: _cancelChoice,
                    child: Text(strings.t('cancel'),
                        style: TextStyle(fontSize: 20 * s, color: Colors.white)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The suit the hand holds most of (it has the focus when the chooser opens).
  int _cheapSuit() => Crazy.bestSuit([
        for (final c in _game.hands[0])
          if (c != _choosing) c
      ]);

  Widget _board(Strings strings) {
    return LayoutBuilder(builder: (context, box) {
      _boardSize = Size(box.maxWidth, box.maxHeight);
      final showCursor = _keyMode && _boardFocus.hasFocus && !_game.handOver;
      return Focus(
        focusNode: _boardFocus,
        autofocus: true,
        onKeyEvent: _onKey,
        child: GestureDetector(
          key: const ValueKey('board'),
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) {
            final lay = BoardLayout(_boardSize, _game);
            final spot = lay.spotAt(d.localPosition);
            if (spot != null) {
              if (spot.zone == 'hand') _lastHand = spot.index;
              setState(() => _cursor = spot);
            }
            _activate(spot);
          },
          child: CustomPaint(
            size: _boardSize,
            painter: BoardPainter(
              game: _game,
              fourColor: widget.controller.fourColor,
              names: [for (var p = 0; p < _game.players; p++) _name(p)],
              fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
              hint: _hint,
              cursor: showCursor ? _cursor : null,
            ),
          ),
        ),
      );
    });
  }

  /// The line of text that says what is going on.
  String _message(Strings strings) {
    final g = _game;
    final n = _notice;
    if (n != null) return n;
    if (g.handOver) return strings.t('msg_hand_over');
    final power = _powerLine(strings);
    final note = '${_aiNote == null ? '' : '${strings.t(_aiNote!, _aiArgs)}\n'}'
        '${power.isEmpty ? '' : '$power\n'}';
    if (g.turn != 0) return '$note${strings.t('msg_thinking', {'name': _name(g.turn)})}';
    if (g.pending > 0) {
      return '$note${strings.t(g.playable(0).isEmpty ? 'msg_take' : 'msg_take_or_two', {'n': '${g.pending}'})}';
    }
    if (g.mustPass(0)) return '$note${strings.t('msg_pass')}';
    if (g.mustDraw(0)) return '$note${strings.t('msg_draw')}';
    return '$note${strings.t('msg_play')}';
  }

  Widget _panel(Strings strings, double s) {
    Widget button(IconData icon, String label, VoidCallback? onTap, {Color color = Colors.white}) {
      return Expanded(
        flex: 2,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 4 * s),
          child: FocusCard(
            radius: 16 * s,
            color: color,
            semanticLabel: label,
            onTap: onTap,
            child: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 8 * s),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 28 * s, color: Colors.black87),
                      SizedBox(width: 8 * s),
                      Text(label,
                          style: TextStyle(
                              fontSize: 21 * s,
                              fontWeight: FontWeight.w700,
                              color: Colors.black87)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final g = _game;

    Widget scoreRow(int p) {
      final active = !g.handOver && g.turn == p;
      final style = TextStyle(
        fontSize: 21 * s,
        fontWeight: FontWeight.w700,
        color: active ? AppConfig.gold : Colors.white,
      );
      return Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FitText(_name(p), align: TextAlign.left, style: style),
            ),
          ),
          SizedBox(width: 6 * s),
          SizedBox(
            width: 64 * s,
            child: Text('${g.scores[p]}', textAlign: TextAlign.right, style: style),
          ),
        ],
      );
    }

    return Column(
      children: [
        Expanded(
          flex: 3,
          child: Row(
            children: [
              BackCard(label: strings.t('menu'), scale: s),
              SizedBox(width: 10 * s),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tableName(strings, g.rules),
                          style: TextStyle(
                              fontSize: 26 * s,
                              fontWeight: FontWeight.w800,
                              color: AppConfig.gold)),
                      Text(
                          strings.t('hand_line',
                              {'n': '${g.handNo + 1}', 'limit': '${g.rules.limit}'}),
                          style: TextStyle(fontSize: 17 * s, color: Colors.white70)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          flex: 2 + g.players,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 12 * s, vertical: 6 * s),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(14 * s),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [for (var p = 0; p < g.players; p++) Flexible(child: scoreRow(p))],
            ),
          ),
        ),
        Expanded(
          flex: 6,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 4 * s, vertical: 4 * s),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  strings.t('hand_points', {'n': '${g.points(0)}'}),
                  style: TextStyle(
                      fontSize: 19 * s, fontWeight: FontWeight.w800, color: AppConfig.gold),
                ),
                SizedBox(height: 4 * s),
                Flexible(
                  child: Text(
                    _message(strings),
                    key: const ValueKey('message'),
                    textAlign: TextAlign.center,
                    maxLines: 6,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 16 * s, fontWeight: FontWeight.w600, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ),
        const Spacer(),
        button(Icons.lightbulb, strings.t('hint'), _showHint),
        button(Icons.refresh, strings.t('new_game'), _newGame),
      ],
    );
  }
}

/// One big suit sign for the suit chooser.
class _SuitPainter extends CustomPainter {
  _SuitPainter(this.suit, this.color);

  final int suit;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    drawSuit(canvas, suit, Rect.fromLTWH(0, 0, size.width, size.height).deflate(size.width * 0.2),
        color);
  }

  @override
  bool shouldRepaint(_SuitPainter old) => old.suit != suit || old.color != color;
}
