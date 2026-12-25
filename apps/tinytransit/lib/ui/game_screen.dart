import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../core/app_config.dart';
import '../core/app_controller.dart';
import '../core/rate_prompt.dart';
import '../game/sim.dart';
import 'board_painter.dart';
import 'widgets.dart';

/// The game: a map you draw lines on, with trains, passengers and a score.
///
/// Touch: drag from a station to another one, or tap one station and then the
/// next. Remote or keyboard: arrows move the cursor, Select starts and ends a link,
/// Menu (or P) pauses.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.controller,
    this.sim,
    this.random,
    this.frozen = false,
    this.startPaused = false,
  });

  final AppController controller;

  /// A ready-made game (store pictures and tests); a new one is made when null.
  final Sim? sim;
  final Random? random;

  /// Time does not move (store pictures).
  final bool frozen;
  final bool startPaused;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin {
  late final Sim _sim = widget.sim ?? Sim(random: widget.random);
  late final Ticker _ticker;
  final ValueNotifier<int> _frame = ValueNotifier<int>(0);
  final FocusNode _boardFocus = FocusNode(debugLabel: 'board');

  Duration? _last;
  bool _paused = false;
  bool _fast = false;
  bool _usingKeys = false;
  bool _ended = false;
  bool _newBest = false;

  /// "No line left" is on the screen.
  bool _noLine = false;
  Timer? _noLineTimer;

  int? _cursor;
  int? _selected;
  int? _dragFrom;
  int? _hover;
  Offset? _pointer;

  // what the on-screen texts were built from, so they are only rebuilt on a change
  int _shownScore = -1;
  int _shownWeek = -1;
  int _shownLines = -1;
  int _shownBest = -1;
  bool _shownChoices = false;
  bool _shownOver = false;
  int _weekPercent = -1;

  AppController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    _paused = widget.startPaused;
    _ticker = createTicker(_onTick);
    if (!widget.frozen) _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _noLineTimer?.cancel();
    _frame.dispose();
    _boardFocus.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    final last = _last;
    _last = elapsed;
    final dt = last == null ? 0.0 : (elapsed - last).inMicroseconds / 1e6;
    if (!_paused && !_ended) {
      final capped = dt > 0.1 ? 0.1 : dt;
      _sim.step(capped * (_fast ? 2 : 1));
    }
    _frame.value++;

    if (_sim.over && !_ended) {
      _ended = true;
      _finish();
    }
    final percent = (_sim.weekClock / Rules.weekLength * 20).floor();
    if (_sim.delivered != _shownScore ||
        _sim.week != _shownWeek ||
        _sim.lines.length != _shownLines ||
        _sim.waitingForUpgrade != _shownChoices ||
        _sim.over != _shownOver ||
        percent != _weekPercent) {
      setState(() {});
    }
  }

  Future<void> _finish() async {
    final isBest = await _c.finishGame(_sim.delivered);
    if (!mounted) return;
    setState(() => _newBest = isBest);
    await RatePrompt.afterSession(context, _c.strings);
  }

  // ---------------------------------------------------------------- actions

  void _togglePause() {
    if (_sim.over || _sim.waitingForUpgrade) return;
    setState(() {
      _paused = !_paused;
      _clearPointing();
    });
    if (!_paused) _boardFocus.requestFocus();
  }

  void _clearPointing() {
    _selected = null;
    _dragFrom = null;
    _hover = null;
    _pointer = null;
  }

  void _link(int from, int to) {
    final result = _sim.connect(from, to);
    _frame.value++;
    _noLineTimer?.cancel();
    _noLine = result == ConnectResult.noLine;
    if (_noLine) {
      _noLineTimer = Timer(const Duration(seconds: 4), () {
        if (mounted) setState(() => _noLine = false);
      });
    }
  }

  void _restart() {
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
        builder: (_) => GameScreen(controller: _c, random: widget.random)));
  }

  // ---------------------------------------------------------------- pointer

  BoardView _view() {
    final box = context.findRenderObject();
    final size = box is RenderBox ? box.size : MediaQuery.sizeOf(context);
    return BoardView(size);
  }

  bool get _canDraw => !_paused && !_sim.over && !_sim.waitingForUpgrade;

  void _down(PointerDownEvent e) {
    if (!_canDraw) return;
    final w = _view().toWorld(e.localPosition);
    final s = _sim.stationAt(w.dx, w.dy, radius: 80);
    setState(() {
      _usingKeys = false;
      _pointer = w;
      if (s != null) {
        _dragFrom = s.id;
        _hover = null;
      } else {
        _selected = null;
        _dragFrom = null;
      }
    });
  }

  void _move(PointerMoveEvent e) {
    if (_dragFrom == null) return;
    final w = _view().toWorld(e.localPosition);
    final s = _sim.stationAt(w.dx, w.dy, radius: 80);
    _pointer = w;
    final hover = s != null && s.id != _dragFrom ? s.id : null;
    if (hover != _hover) setState(() => _hover = hover);
    _frame.value++;
  }

  void _up(PointerUpEvent e) {
    final start = _dragFrom;
    if (start == null) return;
    final w = _view().toWorld(e.localPosition);
    final end = _sim.stationAt(w.dx, w.dy, radius: 80);
    setState(() {
      if (end != null && end.id != start) {
        _link(start, end.id);
        _selected = null;
      } else if (end != null && end.id == start) {
        final picked = _selected;
        if (picked == null) {
          _selected = start;
        } else if (picked == start) {
          _selected = null;
        } else {
          _link(picked, start);
          _selected = null;
        }
      } else {
        _selected = null;
      }
      _dragFrom = null;
      _hover = null;
      _pointer = null;
    });
  }

  void _cancel(PointerCancelEvent e) {
    setState(() {
      _dragFrom = null;
      _hover = null;
      _pointer = null;
    });
  }

  // ----------------------------------------------------------------- remote

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.contextMenu ||
        key == LogicalKeyboardKey.keyP ||
        key == LogicalKeyboardKey.mediaPlayPause) {
      _togglePause();
      return KeyEventResult.handled;
    }
    if (!_canDraw) return KeyEventResult.ignored;
    if (key == LogicalKeyboardKey.mediaFastForward) {
      setState(() => _fast = !_fast);
      return KeyEventResult.handled;
    }

    double dx = 0;
    double dy = 0;
    if (key == LogicalKeyboardKey.arrowLeft) {
      dx = -1;
    } else if (key == LogicalKeyboardKey.arrowRight) {
      dx = 1;
    } else if (key == LogicalKeyboardKey.arrowUp) {
      dy = -1;
    } else if (key == LogicalKeyboardKey.arrowDown) {
      dy = 1;
    }
    if (dx != 0 || dy != 0) {
      setState(() {
        _usingKeys = true;
        final current = _cursor == null ? null : _sim.stationById(_cursor!);
        if (current == null) {
          _cursor = _firstStation();
        } else {
          final next = _sim.nearestInDirection(current, dx, dy);
          if (next != null) _cursor = next.id;
        }
      });
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.space) {
      setState(() {
        _usingKeys = true;
        final here = _cursor == null ? null : _sim.stationById(_cursor!);
        if (here == null) {
          _cursor = _firstStation();
          return;
        }
        final picked = _selected;
        if (picked == null) {
          _selected = here.id;
        } else if (picked == here.id) {
          _selected = null;
        } else {
          _link(picked, here.id);
          _selected = null;
        }
      });
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.goBack) {
      if (_selected != null) {
        setState(() => _selected = null);
      } else {
        _togglePause();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  int? _firstStation() {
    if (_sim.stations.isEmpty) return null;
    var best = _sim.stations.first;
    var bestD = double.infinity;
    for (final s in _sim.stations) {
      final dx = s.x - World.width / 2;
      final dy = s.y - World.height / 2;
      final d = dx * dx + dy * dy;
      if (d < bestD) {
        bestD = d;
        best = s;
      }
    }
    return best.id;
  }

  // ------------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    final strings = _c.strings;
    final s = screenScale(context);
    _shownScore = _sim.delivered;
    _shownWeek = _sim.week;
    _shownLines = _sim.lines.length;
    _shownChoices = _sim.waitingForUpgrade;
    _shownOver = _sim.over;
    _weekPercent = (_sim.weekClock / Rules.weekLength * 20).floor();
    _shownBest = _c.best > _sim.delivered ? _c.best : _sim.delivered;

    Widget round(String key, IconData icon, String label, VoidCallback? onTap,
        {bool on = false}) {
      return Padding(
        padding: EdgeInsets.only(right: 10 * s),
        child: FocusCard(
          key: ValueKey(key),
          radius: 28 * s,
          color: on ? AppConfig.accent : Colors.white,
          semanticLabel: label,
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(11 * s),
            child: Icon(icon, size: 30 * s, color: Colors.black87),
          ),
        ),
      );
    }

    final overlay = _overlay(context, s);

    return PopScope(
      canPop: _sim.over,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_sim.waitingForUpgrade) return;
        if (_selected != null) {
          setState(() => _selected = null);
          return;
        }
        _togglePause();
      },
      child: Scaffold(
        body: AppBackground(
          child: Focus(
            focusNode: _boardFocus,
            autofocus: true,
            onKeyEvent: _key,
            child: Stack(
            children: [
              Positioned.fill(
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: _down,
                  onPointerMove: _move,
                  onPointerUp: _up,
                  onPointerCancel: _cancel,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      key: const ValueKey('board'),
                      size: Size.infinite,
                      painter: BoardPainter(
                        sim: _sim,
                        repaint: _frame,
                        cursor: _usingKeys ? _cursor : null,
                        selected: _selected,
                        dragFrom: _dragFrom,
                        pointer: _pointer,
                        hover: _hover,
                      ),
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16 * s, 12 * s, 16 * s, 0),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        round('btn-home', Icons.arrow_back, strings.t('home'), () {
                          Navigator.of(context).pop();
                        }),
                        round(
                            'btn-pause',
                            _paused ? Icons.play_arrow : Icons.pause,
                            strings.t(_paused ? 'resume' : 'pause'),
                            _togglePause),
                        round('btn-fast', Icons.fast_forward, strings.t('fast'), () {
                          setState(() => _fast = !_fast);
                        }, on: _fast),
                        Expanded(child: _scoreBox(strings.t('score'), s)),
                        SizedBox(width: 16 * s),
                        _weekBox(strings.t('week', {'n': '${_sim.week}'}), s),
                      ],
                    ),
                  ),
                ),
              ),
              if (_sim.lines.isEmpty && !_sim.over && !_paused && !_sim.waitingForUpgrade)
                _hint(strings.t('hint_draw'), s)
              else if (_noLine && _canDraw)
                _hint(strings.t('hint_no_line'), s),
              if (overlay != null) overlay,
            ],
          ),
          ),
        ),
      ),
    );
  }

  Widget _scoreBox(String label, double s) {
    return Column(
      key: const ValueKey('score-box'),
      children: [
        FitText(
          '${_sim.delivered}',
          key: const ValueKey('score'),
          style: TextStyle(
            fontSize: 46 * s,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            height: 1.0,
          ),
        ),
        FitText(
          '$label  -  ${_c.strings.t('best')} $_shownBest',
          style: TextStyle(fontSize: 17 * s, color: Colors.white70),
        ),
      ],
    );
  }

  Widget _weekBox(String label, double s) {
    final fraction = (_sim.weekClock / Rules.weekLength).clamp(0.0, 1.0).toDouble();
    return SizedBox(
      width: 150 * s,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          FitText(
            label,
            key: const ValueKey('week'),
            align: TextAlign.right,
            style: TextStyle(
              fontSize: 24 * s,
              fontWeight: FontWeight.w700,
              color: AppConfig.accent,
            ),
          ),
          SizedBox(height: 4 * s),
          ClipRRect(
            borderRadius: BorderRadius.circular(6 * s),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 10 * s,
              color: AppConfig.accent,
              backgroundColor: Colors.white24,
            ),
          ),
          SizedBox(height: 6 * s),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              for (var slot = 0; slot < _sim.maxLines; slot++)
                Padding(
                  padding: EdgeInsets.only(left: 5 * s),
                  child: Container(
                    key: ValueKey('chip-$slot'),
                    width: 16 * s,
                    height: 16 * s,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _sim.lineInSlot(slot) != null
                          ? AppConfig.lineColors[slot % AppConfig.lineColors.length]
                          : Colors.white12,
                      border: Border.all(color: Colors.white54, width: 2),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _hint(String text, double s) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 22 * s,
      child: IgnorePointer(
        child: Center(
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 22 * s, vertical: 10 * s),
            decoration: BoxDecoration(
              color: Colors.black45,
              borderRadius: BorderRadius.circular(24 * s),
            ),
            child: Text(
              text,
              key: const ValueKey('hint'),
              style: TextStyle(fontSize: 21 * s, color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------------------- overlays

  Widget? _overlay(BuildContext context, double s) {
    final strings = _c.strings;
    if (_sim.over) {
      return _panel(
        s,
        key: 'over',
        title: strings.t('game_over'),
        lines: [
          strings.t('delivered', {'n': '${_sim.delivered}'}),
          if (_newBest) strings.t('new_best'),
          strings.t('week', {'n': '${_sim.week}'}),
        ],
        buttons: [
          _bigButton('btn-again', strings.t('play_again'), AppConfig.accent, s, _restart,
              autofocus: true),
          _bigButton('btn-menu', strings.t('home'), Colors.white, s, () {
            Navigator.of(context).pop();
          }),
        ],
      );
    }
    final choices = _sim.choices;
    if (choices != null) {
      return _panel(
        s,
        key: 'upgrade',
        title: strings.t('week_done', {'n': '${_sim.week - 1}'}),
        lines: [strings.t('pick_upgrade')],
        buttons: [
          for (var i = 0; i < choices.length; i++)
            _upgradeButton(i, choices[i], s),
        ],
        row: true,
      );
    }
    if (_paused) {
      return _panel(
        s,
        key: 'pause',
        title: strings.t('paused'),
        lines: const [],
        buttons: [
          _bigButton('btn-resume', strings.t('resume'), AppConfig.accent, s, _togglePause,
              autofocus: true),
          for (final line in _sim.lines)
            _bigButton(
              'btn-remove-${line.slot}',
              strings.t('remove_line', {'n': '${line.slot + 1}'}),
              AppConfig.lineColors[line.slot % AppConfig.lineColors.length],
              s,
              () {
                setState(() => _sim.removeLine(line.slot));
                _frame.value++;
              },
            ),
          _bigButton('btn-menu', strings.t('home'), Colors.white, s, () {
            Navigator.of(context).pop();
          }),
        ],
      );
    }
    return null;
  }

  Widget _bigButton(String key, String label, Color color, double s, VoidCallback onTap,
      {bool autofocus = false}) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 5 * s, horizontal: 6 * s),
      child: FocusCard(
        key: ValueKey(key),
        autofocus: autofocus,
        radius: 20 * s,
        color: color,
        semanticLabel: label,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 22 * s, vertical: 12 * s),
          child: FitText(
            label,
            style: TextStyle(
              fontSize: 26 * s,
              fontWeight: FontWeight.w800,
              color: Colors.black87,
            ),
          ),
        ),
      ),
    );
  }

  Widget _upgradeButton(int index, Upgrade u, double s) {
    final strings = _c.strings;
    final name = u.name;
    final icon = switch (u) {
      Upgrade.train => Icons.train,
      Upgrade.line => Icons.timeline,
      Upgrade.seats => Icons.event_seat,
    };
    return Expanded(
      child: Padding(
        padding: EdgeInsets.all(8 * s),
        child: FocusCard(
          key: ValueKey('upgrade-$index'),
          autofocus: index == 0,
          radius: 22 * s,
          semanticLabel: strings.t('upg_$name'),
          onTap: () {
            setState(() {
              _sim.chooseUpgrade(index);
              _last = null;
            });
            _boardFocus.requestFocus();
          },
          child: Padding(
            padding: EdgeInsets.all(16 * s),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 54 * s, color: const Color(0xFF16435C)),
                SizedBox(height: 8 * s),
                FitText(
                  strings.t('upg_$name'),
                  style: TextStyle(
                    fontSize: 28 * s,
                    fontWeight: FontWeight.w800,
                    color: Colors.black87,
                  ),
                ),
                SizedBox(height: 4 * s),
                Text(
                  strings.t('upg_${name}_sub'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 19 * s, color: Colors.black54),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _panel(
    double s, {
    required String key,
    required String title,
    required List<String> lines,
    required List<Widget> buttons,
    bool row = false,
  }) {
    // Its own focus scope: the board has the focus while playing, and only in a new scope does
    // the first button get it, so a remote can use the panel.
    return Positioned.fill(
      child: FocusScope(
        key: ValueKey('scope-$key'),
        autofocus: true,
        child: ColoredBox(
          color: Colors.black54,
          child: Center(
            child: SingleChildScrollView(
              child: Container(
                key: ValueKey('panel-$key'),
                width: 640 * s,
                padding: EdgeInsets.all(22 * s),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F2F42),
                  borderRadius: BorderRadius.circular(28 * s),
                  border: Border.all(color: Colors.white24, width: 2),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FitText(
                      title,
                      style: TextStyle(
                        fontSize: 38 * s,
                        fontWeight: FontWeight.w800,
                        color: AppConfig.accent,
                      ),
                    ),
                    SizedBox(height: 6 * s),
                    for (final line in lines)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 2 * s),
                        child: FitText(
                          line,
                          style: TextStyle(fontSize: 24 * s, color: Colors.white),
                        ),
                      ),
                    SizedBox(height: 10 * s),
                    if (row)
                      IntrinsicHeight(child: Row(children: buttons))
                    else
                      ...buttons,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
