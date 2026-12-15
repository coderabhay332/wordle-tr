import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/constants.dart';
import '../core/models.dart';
import '../core/strings.dart';
import '../game/game_controller.dart';
import '../game/game_state.dart';
import '../theme/app_theme.dart';
import '../widgets/board_widget.dart';
import '../widgets/booster_bar.dart';
import '../widgets/coin_display.dart';
import '../widgets/cross_grid.dart';
import '../widgets/keyboard_widget.dart';
import '../widgets/screen_header.dart';
import '../widgets/win_overlay.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  StreamSubscription<String>? _sub;
  Timer? _toastTimer;
  String _toastText = '';
  bool _toastVisible = false;
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _sub = context.read<GameState>().messages.listen(_showToast);
  }

  @override
  void dispose() {
    _sub?.cancel();
    _toastTimer?.cancel();
    _focus.dispose();
    super.dispose();
  }

  void _showToast(String message) {
    if (!mounted) return;
    _toastTimer?.cancel();
    setState(() {
      _toastText = message;
      _toastVisible = true;
    });
    _toastTimer = Timer(AppDurations.toast, () {
      if (mounted) setState(() => _toastVisible = false);
    });
  }

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final controller = context.read<GameController>();
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter) {
      controller.onKey(GameConstants.enterKey);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.backspace) {
      controller.onKey(GameConstants.backspaceKey);
      return KeyEventResult.handled;
    }
    final ch = event.character;
    if (ch != null && ch.isNotEmpty) {
      controller.onCharacter(ch);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _confirmSkip() async {
    final controller = context.read<GameController>();
    final game = context.read<GameState>();
    final s = S.of(game.language);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.skipDialogTitle),
        content: Text(s.skipDialogBody(GameConstants.skipCost)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.cancelButton),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.skipButton),
          ),
        ],
      ),
    );
    if (ok == true && game.canAct) await controller.skip();
  }

  Future<void> _next() async {
    final controller = context.read<GameController>();
    final navigator = Navigator.of(context);
    final stay = await controller.nextWord();
    if (!stay && mounted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameState>();
    final controller = context.read<GameController>();
    final c = context.colors;
    final bottom = MediaQuery.of(context).padding.bottom;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) controller.leave();
      },
      child: Focus(
        focusNode: _focus,
        autofocus: true,
        onKeyEvent: _onKeyEvent,
        child: Scaffold(
          backgroundColor: c.background,
          body: Stack(
            children: [
              Column(
                children: [
                  ScreenHeader(
                    title: context.s.modeTitle(game.mode),
                    leading: IconButton(
                      icon: const Icon(Icons.arrow_back_rounded),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    actions: [
                      CoinDisplay(
                        coins: game.coins,
                        onTap: () => Navigator.pushNamed(context, '/shop'),
                      ),
                      IconButton(
                        icon: const Icon(Icons.settings_outlined),
                    tooltip: context.s.settingsTooltip,
                        onPressed: () =>
                            Navigator.pushNamed(context, '/settings'),
                      ),
                    ],
                  ),
                  if (game.mode == GameMode.wordFever) _FeverTimer(game: game),
                  if (game.mode == GameMode.cross && game.crossPuzzle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: CrossGrid(
                        puzzle: game.crossPuzzle!,
                        activeIndex: game.crossIndex,
                        solvedCurrent: game.status == GameStatus.won,
                      ),
                    ),
                  if (game.mode == GameMode.story)
                    _ModeChip(text: context.s.levelLabel(game.storyLevel + 1)),
                  if (game.mode == GameMode.event && game.event != null)
                    _ModeChip(
                        text: '${game.event!.emoji}  ${context.s.eventDayLabel(game.eventDay + 1)}'),
                  const SizedBox(height: 8),
                  const Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: BoardWidget(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (game.crossAdvancing)
                    const SizedBox(height: 56)
                  else if (game.isFinished)
                    _FinishedBar(
                      onShowResult: game.showOverlay,
                    )
                  else
                    BoosterBar(
                      coins: game.coins,
                      enabled: game.canAct && game.boostersAllowed,
                      skipEnabled: game.canSkip,
                      onHint: controller.hint,
                      onDart: controller.dart,
                      onSkip: _confirmSkip,
                    ),
                  KeyboardWidget(onKey: controller.onKey),
                  SizedBox(height: 8 + bottom),
                ],
              ),
              Positioned(
                top: MediaQuery.of(context).padding.top + ScreenHeader.height + 16,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: AnimatedOpacity(
                    opacity: _toastVisible ? 1 : 0,
                    duration: const Duration(milliseconds: 150),
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: c.text,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          _toastText,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleSmall!.copyWith(
                                color: c.background,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (game.hasActiveGame && game.isFinished && !game.crossAdvancing)
                Positioned.fill(
                  child: WinOverlay(
                    visible: game.overlayVisible,
                    won: game.status == GameStatus.won,
                    word: game.answer,
                    mode: game.mode,
                    guessCount: game.guesses.length,
                    coinsEarned: game.coinsEarned,
                    distribution: game.stats.distribution,
                    shareAvailable:
                        !game.shareClaimed && game.mode != GameMode.friends,
                    onShare: controller.share,
                    onNext: _next,
                    onClose: game.hideOverlay,
                    onDefinition: controller.openDefinition,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeverTimer extends StatelessWidget {
  const _FeverTimer({required this.game});
  final GameState game;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = game.feverRemaining;
    final low = s <= 15 && game.isPlaying;
    final text = '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: AnimatedContainer(
        duration: AppDurations.keyColor,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(
          color: low ? AppColors.lost : c.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.local_fire_department_rounded,
                size: 18, color: low ? Colors.white : AppColors.coin),
            const SizedBox(width: 6),
            Text(
              text,
              style: Theme.of(context).textTheme.titleSmall!.copyWith(
                    fontWeight: FontWeight.w900,
                    color: low ? Colors.white : c.text,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small pill under the header that says where you are (stop, door).
class _ModeChip extends StatelessWidget {
  const _ModeChip({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(text,
            style: Theme.of(context)
                .textTheme
                .titleSmall!
                .copyWith(fontWeight: FontWeight.w900)),
      ),
    );
  }
}

class _FinishedBar extends StatelessWidget {
  const _FinishedBar({required this.onShowResult});
  final VoidCallback onShowResult;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: onShowResult,
          icon: const Icon(Icons.bar_chart_rounded),
          label: Text(context.s.showResultsButton),
          style: OutlinedButton.styleFrom(
            foregroundColor: c.text,
            side: BorderSide(color: c.emptyOutline),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            padding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
      ),
    );
  }
}
