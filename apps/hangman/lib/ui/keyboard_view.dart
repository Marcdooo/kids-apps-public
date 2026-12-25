import 'dart:math';

import 'package:flutter/material.dart';

import '../core/app_config.dart';
import 'widgets.dart';

enum KeyState { normal, hit, miss, action, off }

/// One key: a letter or an action (delete, OK).
class KeyItem {
  const KeyItem({
    required this.id,
    required this.label,
    required this.onTap,
    this.icon,
    this.state = KeyState.normal,
    this.autofocus = false,
  });

  final String id;
  final String label;
  final IconData? icon;
  final KeyState state;
  final bool autofocus;

  /// Null makes the key inactive (and not selectable).
  final VoidCallback? onTap;
}

/// A grid of big keys. The number of columns is chosen so the keys are as large as the space allows.
class KeyboardView extends StatelessWidget {
  const KeyboardView({super.key, required this.items});

  final List<KeyItem> items;

  /// The number of columns that gives the biggest keys in a [width] x [height] box.
  static int bestColumns(int count, double width, double height) {
    var best = 1;
    var bestSize = 0.0;
    for (var cols = 1; cols <= count; cols++) {
      final rows = (count + cols - 1) ~/ cols;
      final size = min(width / cols, height / rows);
      // among equal sizes the wider layout wins (fewer rows)
      if (size > bestSize + 0.01) {
        bestSize = size;
        best = cols;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final cols = bestColumns(items.length, box.maxWidth, box.maxHeight);
      final rows = (items.length + cols - 1) ~/ cols;
      final cell = min(box.maxWidth / cols, box.maxHeight / rows);
      final gap = max(2.0, cell * 0.07);
      final font = max(10.0, cell * 0.48);
      return Center(
        child: SizedBox(
          width: cell * cols,
          height: cell * rows,
          child: Column(
            children: [
              for (var r = 0; r < rows; r++)
                Expanded(
                  child: Row(
                    children: [
                      for (var c = 0; c < cols; c++)
                        Expanded(
                          child: r * cols + c < items.length
                              ? Padding(
                                  padding: EdgeInsets.all(gap / 2),
                                  child: _key(items[r * cols + c], font),
                                )
                              : const SizedBox.shrink(),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );
    });
  }

  Widget _key(KeyItem item, double font) {
    final Color color;
    final Color ink;
    switch (item.state) {
      case KeyState.normal:
        color = Colors.white;
        ink = AppConfig.ink;
      case KeyState.hit:
        color = const Color(0xFF8BD66B);
        ink = const Color(0xFF1B4D12);
      case KeyState.miss:
        color = const Color(0xFFFFB4A8);
        ink = const Color(0xFF8A1C0C);
      case KeyState.action:
        color = AppConfig.gold;
        ink = AppConfig.ink;
      case KeyState.off:
        color = const Color(0xFFCFD8DC);
        ink = const Color(0xFF78909C);
    }
    return FocusCard(
      key: ValueKey('key-${item.id}'),
      onTap: item.onTap,
      color: color,
      radius: 10,
      elevation: item.state == KeyState.normal || item.state == KeyState.action ? 2 : 0,
      autofocus: item.autofocus,
      semanticLabel: item.label,
      child: Center(
        child: item.icon != null
            ? FittedBox(fit: BoxFit.scaleDown, child: Icon(item.icon, size: font * 1.1, color: ink))
            : FitText(item.label, style: TextStyle(fontSize: font, fontWeight: FontWeight.w800, color: ink)),
      ),
    );
  }
}

/// The word as boxes: a letter where it is known, an empty box where it is not.
class WordSlots extends StatelessWidget {
  const WordSlots({
    super.key,
    required this.letters,
    this.missed = const {},
  });

  /// One entry per place: the letter, or null if still hidden.
  final List<String?> letters;

  /// Places whose letter is shown in red (the letters one did not find).
  final Set<int> missed;

  @override
  Widget build(BuildContext context) {
    final s = screenScale(context);
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < letters.length; i++)
            Container(
              key: ValueKey('slot-$i'),
              width: 46 * s,
              height: 58 * s,
              margin: EdgeInsets.symmetric(horizontal: 3 * s),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: letters[i] == null && !missed.contains(i) ? const Color(0x99FFFFFF) : Colors.white,
                borderRadius: BorderRadius.circular(10 * s),
                border: Border(
                  bottom: BorderSide(color: AppConfig.ink, width: 4 * s),
                ),
              ),
              child: letters[i] == null
                  ? null
                  : Text(
                      letters[i]!,
                      style: TextStyle(
                        fontSize: 36 * s,
                        fontWeight: FontWeight.w900,
                        color: missed.contains(i) ? const Color(0xFFD32F2F) : AppConfig.ink,
                      ),
                    ),
            ),
        ],
      ),
    );
  }
}
