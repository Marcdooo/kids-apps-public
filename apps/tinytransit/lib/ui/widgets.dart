import 'package:flutter/material.dart';

import '../core/app_config.dart';

/// Size factor for the current screen: 1.0 on a 700 dp tall screen.
double screenScale(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  return (size.shortestSide / 700).clamp(0.6, 2.2);
}

/// Text that is shrunk, never cut, to fit the box it is in.
class FitText extends StatelessWidget {
  const FitText(
    this.text, {
    super.key,
    required this.style,
    this.align = TextAlign.center,
  });

  final String text;
  final TextStyle style;
  final TextAlign align;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(text, textAlign: align, style: style, maxLines: 1),
    );
  }
}

/// A rounded button that shows a clear outline when the remote (or a keyboard) is on it.
class FocusCard extends StatefulWidget {
  const FocusCard({
    super.key,
    required this.onTap,
    required this.child,
    this.color = Colors.white,
    this.radius = 20,
    this.autofocus = false,
    this.focusNode,
    this.semanticLabel,
    this.elevation = 3,
  });

  /// Null makes the button inactive.
  final VoidCallback? onTap;
  final Widget child;
  final Color color;
  final double radius;
  final bool autofocus;
  final FocusNode? focusNode;
  final String? semanticLabel;
  final double elevation;

  @override
  State<FocusCard> createState() => _FocusCardState();
}

class _FocusCardState extends State<FocusCard> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(widget.radius);
    return Semantics(
      button: true,
      enabled: widget.onTap != null,
      label: widget.semanticLabel,
      child: AnimatedScale(
        scale: _focused ? 1.05 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Material(
          color: widget.onTap == null
              ? Color.alphaBlend(Colors.black26, widget.color)
              : widget.color,
          surfaceTintColor: Colors.transparent,
          elevation: _focused ? widget.elevation + 5 : widget.elevation,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: Container(
            foregroundDecoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: _focused ? AppConfig.focusRing : Colors.transparent,
                width: 4,
              ),
            ),
            child: InkWell(
              autofocus: widget.autofocus,
              focusNode: widget.focusNode,
              onFocusChange: (value) => setState(() => _focused = value),
              onTap: widget.onTap,
              borderRadius: radius,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// The blue gradient used behind all screens.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppConfig.bgTop, AppConfig.bgBottom],
        ),
      ),
      child: SizedBox.expand(child: child),
    );
  }
}

/// "m:ss" for a number of seconds.
String formatTime(int seconds) {
  final m = seconds ~/ 60;
  final s = seconds % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}
