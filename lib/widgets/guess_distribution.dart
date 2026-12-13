import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Horizontal bar chart: wins by number of guesses. The [highlight] bar
/// (0-based) uses the correct colour.
class GuessDistribution extends StatelessWidget {
  const GuessDistribution({
    super.key,
    required this.distribution,
    this.highlight,
  });

  final List<int> distribution;
  final int? highlight;

  @override
  Widget build(BuildContext context) {
    final maxValue = distribution.isEmpty ? 0 : distribution.reduce(max);
    return Column(
      children: [
        for (var i = 0; i < distribution.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                SizedBox(
                  width: 18,
                  child: Text(
                    '${i + 1}',
                    style: Theme.of(context)
                        .textTheme
                        .labelLarge!
                        .copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                Expanded(
                  child: _Bar(
                    value: distribution[i],
                    fraction: maxValue == 0 ? 0 : distribution[i] / maxValue,
                    highlighted: highlight == i,
                    delay: Duration(milliseconds: 60 * i),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Bar extends StatefulWidget {
  const _Bar({
    required this.value,
    required this.fraction,
    required this.highlighted,
    required this.delay,
  });

  final int value;
  final double fraction;
  final bool highlighted;
  final Duration delay;

  @override
  State<_Bar> createState() => _BarState();
}

class _BarState extends State<_Bar> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 500));
  late final Animation<double> _curve =
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LayoutBuilder(builder: (context, constraints) {
      const minWidth = 24.0;
      final target =
          minWidth + (constraints.maxWidth - minWidth) * widget.fraction;
      return Align(
        alignment: Alignment.centerLeft,
        child: AnimatedBuilder(
          animation: _curve,
          builder: (context, _) => Container(
            width: minWidth + (target - minWidth) * _curve.value,
            height: 22,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: widget.highlighted ? c.correct : c.wrong,
              borderRadius: BorderRadius.circular(3),
            ),
            child: Text(
              '${widget.value}',
              style: Theme.of(context).textTheme.labelMedium!.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ),
        ),
      );
    });
  }
}
