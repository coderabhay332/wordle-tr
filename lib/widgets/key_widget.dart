import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../core/haptics.dart';
import '../core/models.dart';
import '../theme/app_theme.dart';

/// One keyboard key: 1.0 -> 1.12 -> 1.0 press bounce and a 150ms colour fade.
class KeyWidget extends StatefulWidget {
  const KeyWidget({
    super.key,
    required this.label,
    required this.state,
    required this.onPressed,
    this.flex = 2,
  });

  final String label;
  final LetterState? state;
  final ValueChanged<String> onPressed;
  final int flex;

  bool get isSpecial =>
      label == GameConstants.backspaceKey || label == GameConstants.enterKey;

  @override
  State<KeyWidget> createState() => _KeyWidgetState();
}

class _KeyWidgetState extends State<KeyWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: AppDurations.keyPress);

  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.12), weight: 1),
    TweenSequenceItem(tween: Tween(begin: 1.12, end: 1.0), weight: 1),
  ]).animate(_controller);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _press() {
    Haptics.key();
    _controller.forward(from: 0);
    widget.onPressed(widget.label);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final state = widget.state;
    final colored = state != null && state != LetterState.none;
    final bg = colored ? c.colorFor(state) : c.key;
    final fg = colored ? Colors.white : c.keyText;

    Widget content;
    if (widget.label == GameConstants.backspaceKey) {
      content = Icon(Icons.backspace_outlined, size: 20, color: fg);
    } else if (widget.label == GameConstants.enterKey) {
      content = Icon(Icons.check_rounded, size: 24, color: fg);
    } else {
      content = Text(widget.label);
    }

    return Expanded(
      flex: widget.flex,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _press(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 0.5, vertical: 3),
          child: ScaleTransition(
            scale: _scale,
            child: AnimatedContainer(
              duration: AppDurations.keyColor,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(4),
              ),
              child: AnimatedDefaultTextStyle(
                duration: AppDurations.keyColor,
                style: Theme.of(context).textTheme.labelLarge!.copyWith(
                      color: fg,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                child: content,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
