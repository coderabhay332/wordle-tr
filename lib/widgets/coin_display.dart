import 'dart:math';

import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../theme/app_theme.dart';

class CoinIcon extends StatelessWidget {
  const CoinIcon({super.key, this.size = 18});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFE066), AppColors.coin, Color(0xFFC99A00)],
          ),
          border: Border.all(color: const Color(0xFFC99A00), width: size * 0.07),
        ),
        child: Container(
          width: size * 0.55,
          height: size * 0.55,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border:
                Border.all(color: const Color(0xFFC99A00), width: size * 0.07),
          ),
        ),
      );
}

/// Coin counter: counts to the new value, flashes green (+) or red (-)
/// and pulses when the amount changes.
class CoinDisplay extends StatefulWidget {
  const CoinDisplay({super.key, required this.coins, this.onTap});

  final int coins;
  final VoidCallback? onTap;

  @override
  State<CoinDisplay> createState() => _CoinDisplayState();
}

class _CoinDisplayState extends State<CoinDisplay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: AppDurations.coinCount);
  int _from = 0;
  int _to = 0;

  @override
  void initState() {
    super.initState();
    _from = _to = widget.coins;
  }

  @override
  void didUpdateWidget(CoinDisplay old) {
    super.didUpdateWidget(old);
    if (old.coins != widget.coins) {
      _from = _shown;
      _to = widget.coins;
      _controller.forward(from: 0);
    }
  }

  int get _shown {
    if (!_controller.isAnimating) return _to;
    final t = Curves.easeOut.transform(_controller.value);
    return (_from + (_to - _from) * t).round();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GestureDetector(
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final animating = _controller.isAnimating;
          final t = _controller.value;
          final flash = _to >= _from ? c.correct : AppColors.lost;
          final textColor = animating
              ? Color.lerp(flash, c.text, Curves.easeIn.transform(t))!
              : c.text;
          final scale = animating ? 1 + 0.15 * sin(pi * t) : 1.0;
          return Transform.scale(
            scale: scale,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: animating
                    ? Color.lerp(flash.withOpacity(0.35), c.surface, t)
                    : c.surface,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CoinIcon(size: 18),
                  const SizedBox(width: 6),
                  Text(
                    '$_shown',
                    style: Theme.of(context).textTheme.titleSmall!.copyWith(
                          color: textColor,
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
