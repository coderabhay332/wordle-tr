import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../core/models.dart';
import '../theme/app_theme.dart';
import 'coin_display.dart';
import 'guess_distribution.dart';
/// Win / lose panel. Fades in over 300ms while sliding up 20px, 70% of the
/// screen high with 20dp rounded top corners.
class WinOverlay extends StatefulWidget {
  const WinOverlay({
    super.key,
    required this.visible,
    required this.won,
    required this.word,
    required this.mode,
    required this.guessCount,
    required this.coinsEarned,
    required this.distribution,
    required this.shareAvailable,
    required this.onShare,
    required this.onNext,
    required this.onClose,
    required this.onDefinition,
  });

  final bool visible;
  final bool won;
  final String word;
  final GameMode mode;
  final int guessCount;
  final int coinsEarned;
  final List<int> distribution;

  /// True while the one-time share bonus can still be claimed.
  final bool shareAvailable;
  final VoidCallback onShare;
  final VoidCallback onNext;
  final VoidCallback onClose;
  final VoidCallback onDefinition;

  @override
  State<WinOverlay> createState() => _WinOverlayState();
}

class _WinOverlayState extends State<WinOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: AppDurations.panelFade);
  late final Animation<double> _fade =
      CurvedAnimation(parent: _controller, curve: Curves.easeOut);

  @override
  void initState() {
    super.initState();
    if (widget.visible) _controller.forward();
  }

  @override
  void didUpdateWidget(WinOverlay old) {
    super.didUpdateWidget(old);
    if (widget.visible && !old.visible) {
      _controller.forward(from: 0);
    } else if (!widget.visible && old.visible) {
      _controller.reverse();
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
      animation: _fade,
      builder: (context, _) {
        if (_controller.isDismissed) return const SizedBox.shrink();
        final t = _fade.value;
        final height = MediaQuery.of(context).size.height * 0.7;
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.onClose,
                child: ColoredBox(color: Colors.black.withOpacity(0.5 * t)),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Opacity(
                opacity: t,
                child: Transform.translate(
                  offset: Offset(0, 20 * (1 - t)),
                  child: _Panel(height: height, widget: widget),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.height, required this.widget});

  final double height;
  final WinOverlay widget;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.s;
    final text = Theme.of(context).textTheme;
    final bottom = MediaQuery.of(context).padding.bottom;
    final showCoins = widget.mode != GameMode.friends;
    final String nextLabel;
    switch (widget.mode) {
      case GameMode.daily:
      case GameMode.event:
        nextLabel = s.backToCalendar;
        break;
      case GameMode.friends:
      case GameMode.secret:
        nextLabel = s.backToMenu;
        break;
      case GameMode.story:
        nextLabel = widget.won ? s.nextLevelButton : s.tryAgainButton;
        break;
      case GameMode.classic:
      case GameMode.wordFever:
      case GameMode.cross:
        nextLabel = s.nextWordButton;
        break;
    }
    return Container(
      width: double.infinity,
      height: height,
      constraints: const BoxConstraints(maxWidth: 520),
      decoration: BoxDecoration(
        color: c.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border.all(color: c.emptyOutline),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
            child: Row(
              children: [
                const SizedBox(width: 40),
                Expanded(
                  child: Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: c.emptyOutline,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: widget.onClose,
                  icon: const Icon(Icons.close_rounded),
                  tooltip: s.closeTooltip,
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  Text(
                    widget.won ? s.congratulations : s.ohWell,
                    style: text.headlineMedium!
                        .copyWith(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.theWord(widget.word),
                    style: text.titleLarge!.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: widget.onDefinition,
                    icon: const Icon(Icons.open_in_new_rounded, size: 16),
                    label: Text(s.lookUpDefinition),
                  ),
                  if (showCoins) ...[
                    const SizedBox(height: 4),
                    _CoinsEarned(coins: widget.coinsEarned),
                  ],
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      s.guessDistribution,
                      style: text.labelLarge!.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  GuessDistribution(
                    distribution: widget.distribution,
                    highlight: widget.won ? widget.guessCount - 1 : null,
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(24, 8, 24, 16 + bottom),
            child: Row(
              children: [
                if (widget.mode != GameMode.friends) ...[
                  Expanded(
                    child: _PanelButton(
                      color: c.correct,
                      onTap: widget.onShare,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.share_rounded,
                              color: Colors.white, size: 20),
                          const SizedBox(width: 8),
                          _ButtonText(s.shareButton),
                          if (widget.shareAvailable) ...[
                            const SizedBox(width: 6),
                            const CoinIcon(size: 14),
                            const SizedBox(width: 2),
                            Text(
                              '+${GameConstants.shareBonusCoins}',
                              style: text.labelMedium!.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: _PanelButton(
                    color: c.text,
                    onTap: widget.onNext,
                    child: Center(
                      child: Text(
                        nextLabel,
                        style: text.titleSmall!.copyWith(
                          color: c.background,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ButtonText extends StatelessWidget {
  const _ButtonText(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: Theme.of(context).textTheme.titleSmall!.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
      );
}

class _PanelButton extends StatefulWidget {
  const _PanelButton(
      {required this.color, required this.onTap, required this.child});
  final Color color;
  final VoidCallback onTap;
  final Widget child;

  @override
  State<_PanelButton> createState() => _PanelButtonState();
}

class _PanelButtonState extends State<_PanelButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.96 : 1,
        duration: const Duration(milliseconds: 80),
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: widget.color,
            borderRadius: BorderRadius.circular(24),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

class _CoinsEarned extends StatelessWidget {
  const _CoinsEarned({required this.coins});
  final int coins;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(coins),
      tween: Tween(begin: 0, end: coins.toDouble()),
      duration: AppDurations.coinCount,
      curve: Curves.easeOut,
      builder: (context, value, _) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CoinIcon(size: 22),
          const SizedBox(width: 8),
          Text(
            '+${value.round()}',
            style: Theme.of(context).textTheme.titleLarge!.copyWith(
                  fontWeight: FontWeight.w900,
                  color: AppColors.coin,
                ),
          ),
        ],
      ),
    );
  }
}
