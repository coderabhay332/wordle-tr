import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../theme/app_theme.dart';
import 'coin_display.dart';

/// Hint / Dart / Skip buttons with their coin costs.
class BoosterBar extends StatelessWidget {
  const BoosterBar({
    super.key,
    required this.coins,
    required this.enabled,
    required this.skipEnabled,
    required this.onHint,
    required this.onDart,
    required this.onSkip,
  });

  final int coins;
  final bool enabled;
  final bool skipEnabled;
  final VoidCallback onHint;
  final VoidCallback onDart;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          _BoosterButton(
            icon: Icons.lightbulb_outline_rounded,
            label: s.hintLabel,
            cost: GameConstants.hintCost,
            affordable: coins >= GameConstants.hintCost,
            enabled: enabled,
            onTap: onHint,
          ),
          const SizedBox(width: 8),
          _BoosterButton(
            icon: Icons.gps_fixed_rounded,
            label: s.dartLabel,
            cost: GameConstants.dartCost,
            affordable: coins >= GameConstants.dartCost,
            enabled: enabled,
            onTap: onDart,
          ),
          const SizedBox(width: 8),
          _BoosterButton(
            icon: Icons.skip_next_rounded,
            label: s.skipButton,
            cost: GameConstants.skipCost,
            affordable: coins >= GameConstants.skipCost,
            enabled: enabled && skipEnabled,
            onTap: onSkip,
          ),
        ],
      ),
    );
  }
}

class _BoosterButton extends StatefulWidget {
  const _BoosterButton({
    required this.icon,
    required this.label,
    required this.cost,
    required this.affordable,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final int cost;
  final bool affordable;
  final bool enabled;
  final VoidCallback onTap;

  @override
  State<_BoosterButton> createState() => _BoosterButtonState();
}

class _BoosterButtonState extends State<_BoosterButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.enabled ? widget.onTap : null,
        child: AnimatedScale(
          scale: _down && widget.enabled ? 0.94 : 1,
          duration: const Duration(milliseconds: 80),
          child: AnimatedOpacity(
            opacity: widget.enabled ? 1 : 0.4,
            duration: AppDurations.keyColor,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: c.emptyOutline),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(widget.icon, size: 20, color: c.text),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.label,
                          style: text.labelLarge!
                              .copyWith(fontWeight: FontWeight.w800, height: 1.1),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CoinIcon(size: 11),
                            const SizedBox(width: 3),
                            Text(
                              '${widget.cost}',
                              style: text.labelSmall!.copyWith(
                                fontWeight: FontWeight.w800,
                                color: widget.affordable
                                    ? c.subtleText
                                    : AppColors.lost,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
