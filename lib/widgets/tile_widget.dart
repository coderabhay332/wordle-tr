import 'dart:async';

import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../core/models.dart';
import '../theme/app_theme.dart';

/// A single board tile: pop on input, Y-flip on reveal, jump on win.
class TileWidget extends StatefulWidget {
  const TileWidget({
    super.key,
    required this.letter,
    required this.state,
    required this.col,
    required this.size,
    this.animateReveal = false,
    this.isHint = false,
    this.dart,
    this.danceSeq = 0,
    this.danceActive = false,
    this.onFlipDone,
  });

  final String letter;

  /// Evaluated state; null while the tile is empty / being typed.
  final LetterState? state;
  final int col;
  final double size;

  /// When true, a null -> state transition plays the flip (staggered by [col]).
  final bool animateReveal;
  final bool isHint;
  final LetterState? dart;
  final int danceSeq;
  final bool danceActive;
  final VoidCallback? onFlipDone;

  @override
  State<TileWidget> createState() => _TileWidgetState();
}

class _TileWidgetState extends State<TileWidget> with TickerProviderStateMixin {
  late final AnimationController _flip =
      AnimationController(vsync: this, duration: AppDurations.flip);
  late final AnimationController _pop =
      AnimationController(vsync: this, duration: AppDurations.tilePop);
  late final AnimationController _dance =
      AnimationController(vsync: this, duration: AppDurations.danceJump);

  /// scaleY: 1 -> 0 (easeIn, 125ms) then 0 -> 1 (easeOut, 125ms).
  late final Animation<double> _scaleY = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(begin: 1.0, end: 0.0).chain(CurveTween(curve: Curves.easeIn)),
      weight: 50,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 0.0, end: 1.0).chain(CurveTween(curve: Curves.easeOut)),
      weight: 50,
    ),
  ]).animate(_flip);

  late final Animation<double> _popScale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.1), weight: 50),
    TweenSequenceItem(tween: Tween(begin: 1.1, end: 1.0), weight: 50),
  ]).animate(_pop);

  /// Jump up 20px, then bounce back down.
  late final Animation<double> _danceY = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(begin: 0.0, end: -20.0)
          .chain(CurveTween(curve: Curves.easeOut)),
      weight: 35,
    ),
    TweenSequenceItem(
      tween: Tween(begin: -20.0, end: 0.0)
          .chain(CurveTween(curve: Curves.bounceOut)),
      weight: 65,
    ),
  ]).animate(_dance);

  Timer? _flipTimer;
  Timer? _danceTimer;
  bool _flipRunning = false;

  @override
  void initState() {
    super.initState();
    if (widget.state != null) _flip.value = 1.0;
    _flip.addStatusListener((status) {
      if (status == AnimationStatus.completed && _flipRunning) {
        _flipRunning = false;
        widget.onFlipDone?.call();
      }
    });
  }

  @override
  void didUpdateWidget(TileWidget old) {
    super.didUpdateWidget(old);
    if (widget.state == null) {
      if (old.state != null) {
        _flipTimer?.cancel();
        _flipRunning = false;
        _flip.value = 0;
      }
    } else if (old.state == null || old.state != widget.state) {
      _flipTimer?.cancel();
      if (widget.animateReveal) {
        _flipRunning = true;
        _flipTimer = Timer(AppDurations.flipStagger * widget.col, () {
          if (mounted) _flip.forward(from: 0);
        });
      } else {
        _flipRunning = false;
        _flip.value = 1.0;
      }
    }
    if (old.letter.isEmpty && widget.letter.isNotEmpty && !widget.isHint) {
      _pop.forward(from: 0);
    }
    if (widget.danceSeq != old.danceSeq && widget.danceActive) {
      _danceTimer?.cancel();
      _danceTimer = Timer(AppDurations.danceStagger * widget.col, () {
        if (mounted) _dance.forward(from: 0);
      });
    }
  }

  @override
  void dispose() {
    _flipTimer?.cancel();
    _danceTimer?.cancel();
    _flip.dispose();
    _pop.dispose();
    _dance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnimatedBuilder(
      animation: Listenable.merge([_flip, _pop, _dance]),
      builder: (context, _) {
        // The colour switches exactly when scaleY reaches 0 (t = 0.5).
        final state = widget.state;
        final showResult = state != null && _flip.value >= 0.5;
        final Color bg;
        final Color border;
        final Color textColor;
        if (showResult) {
          bg = border = c.colorFor(state);
          textColor = Colors.white;
        } else if (widget.isHint) {
          bg = c.correct.withOpacity(0.25);
          border = c.correct;
          textColor = c.text;
        } else if (widget.letter.isNotEmpty) {
          bg = c.emptyTile;
          border = c.filledOutline;
          textColor = c.text;
        } else {
          bg = c.emptyTile;
          border = c.emptyOutline;
          textColor = c.text;
        }
        final scale = _popScale.value;
        return Transform.translate(
          offset: Offset(0, _danceY.value),
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.diagonal3Values(scale, scale * _scaleY.value, 1),
            child: Container(
              width: widget.size,
              height: widget.size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: bg,
                border: Border.all(color: border, width: 2),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Text(
                    widget.letter,
                    style: Theme.of(context).textTheme.titleLarge!.copyWith(
                      color: textColor,
                      fontSize: widget.size * 0.55,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                  if (widget.dart != null && !showResult)
                    Positioned(
                      top: -5 + 2,
                      right: -5 + 2,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: c.colorFor(widget.dart!),
                          shape: BoxShape.circle,
                          border: Border.all(color: c.background, width: 1.5),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Horizontal shake: 0 -> +10 -> -10 -> +10 -> -10 -> 0, 50ms per step.
class ShakeWidget extends StatefulWidget {
  const ShakeWidget({
    super.key,
    required this.child,
    required this.trigger,
    required this.active,
  });

  final Widget child;

  /// Changing value starts a shake (only when [active]).
  final int trigger;
  final bool active;

  @override
  State<ShakeWidget> createState() => _ShakeWidgetState();
}

class _ShakeWidgetState extends State<ShakeWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: AppDurations.shake);

  late final Animation<double> _offset = TweenSequence<double>([
    for (final pair in const [
      [0.0, 10.0],
      [10.0, -10.0],
      [-10.0, 10.0],
      [10.0, -10.0],
      [-10.0, 0.0],
    ])
      TweenSequenceItem(tween: Tween(begin: pair[0], end: pair[1]), weight: 1),
  ]).animate(_controller);

  @override
  void didUpdateWidget(ShakeWidget old) {
    super.didUpdateWidget(old);
    if (widget.trigger != old.trigger && widget.active) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _offset,
      child: widget.child,
      builder: (context, child) =>
          Transform.translate(offset: Offset(_offset.value, 0), child: child),
    );
  }
}
