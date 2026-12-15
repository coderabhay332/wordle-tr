import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/haptics.dart';
import '../core/models.dart';
import '../core/word_checker.dart';
import '../game/game_state.dart';
import '../theme/app_theme.dart';
import '../widgets/tile_widget.dart';

/// First-launch practice round. Three scripted guesses, each one teaching a
/// single idea, so a new player understands the colours by *seeing* them
/// flip rather than reading rules. Takes about 20 seconds.
///
/// Answer: KALEM.
///  1. KUZEY → two greens            → "green = right spot"
///  2. MASAL → yellow, green, gray   → "yellow = elsewhere", "gray = not in"
///  3. KALEM → all green + dance     → "you've got it"
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.replay = false});

  /// Opened again from settings: finishing just closes the screen.
  final bool replay;

  static const answer = 'KALEM';
  static const script = ['KUZEY', 'MASAL', 'KALEM'];

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  /// Number of rows submitted so far.
  int _submitted = 0;

  /// Number of rows whose flip has finished (captions follow this).
  int _revealed = 0;
  int _danceSeq = 0;

  bool get _busy => _submitted != _revealed;
  bool get _done => _revealed == OnboardingScreen.script.length;

  void _try() {
    if (_busy || _done) return;
    Haptics.key();
    setState(() => _submitted++);
  }

  void _onRowRevealed() {
    if (!mounted) return;
    final last = _submitted == OnboardingScreen.script.length;
    setState(() {
      _revealed = _submitted;
      if (last) _danceSeq++;
    });
    Haptics.play(last ? HapticEvent.win : HapticEvent.reveal);
  }

  Future<void> _finish() async {
    final game = context.read<GameState>();
    final navigator = Navigator.of(context);
    if (widget.replay) {
      navigator.pop();
      return;
    }
    await game.completeOnboarding();
    navigator.pushReplacementNamed('/');
  }

  List<String> _captions() {
    final s = context.s;
    switch (_revealed) {
      case 0:
        return [s.onbIntro];
      case 1:
        return [s.onbGreen];
      case 2:
        return [s.onbYellow, s.onbGray];
      default:
        return [s.onbWin];
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.s;
    final text = Theme.of(context).textTheme;
    final pad = MediaQuery.of(context).padding;
    return Scaffold(
      backgroundColor: c.background,
      body: Padding(
        padding: EdgeInsets.fromLTRB(24, pad.top + 8, 24, pad.bottom + 20),
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _finish,
                child: Text(s.onbSkip,
                    style: TextStyle(color: c.subtleText, fontWeight: FontWeight.w700)),
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
            Text(
              s.onbTitle,
              textAlign: TextAlign.center,
              style: text.headlineSmall!.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 28),
            for (var r = 0; r < OnboardingScreen.script.length; r++)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: _PracticeRow(
                  word: OnboardingScreen.script[r],
                  submitted: r < _submitted,
                  dance: r == OnboardingScreen.script.length - 1,
                  danceSeq: _danceSeq,
                  onRevealed: _onRowRevealed,
                ),
              ),
            const SizedBox(height: 24),
            // Fixed minimum height so the tiles don't jump when the
            // caption changes; grows if a translation wraps.
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 72),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                switchInCurve: Curves.easeOutCubic,
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween(begin: const Offset(0, 0.25), end: Offset.zero)
                        .animate(anim),
                    child: child,
                  ),
                ),
                child: Column(
                  key: ValueKey(_revealed),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final line in _captions())
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          line,
                          textAlign: TextAlign.center,
                          style: text.titleMedium!.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                  ],
                ),
              ),
            ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _BigButton(
              label: _done ? s.onbPlay : s.onbTry,
              color: _done ? c.correct : c.text,
              textColor: _done ? Colors.white : c.background,
              enabled: !_busy,
              onTap: _done ? _finish : _try,
            ),
          ],
        ),
      ),
    );
  }
}

class _PracticeRow extends StatelessWidget {
  const _PracticeRow({
    required this.word,
    required this.submitted,
    required this.dance,
    required this.danceSeq,
    required this.onRevealed,
  });

  final String word;
  final bool submitted;
  final bool dance;
  final int danceSeq;
  final VoidCallback onRevealed;

  @override
  Widget build(BuildContext context) {
    final results = checkWord(word, OnboardingScreen.answer);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < word.length; i++)
          Padding(
            padding: EdgeInsets.only(right: i == word.length - 1 ? 0 : 6),
            child: TileWidget(
              // Letters appear only when the row is played, so each tap
              // feels like typing a guess.
              letter: submitted ? word[i] : '',
              state: submitted ? results[i].state : null,
              col: i,
              size: 54,
              animateReveal: true,
              danceSeq: danceSeq,
              danceActive: dance,
              onFlipDone: i == word.length - 1 ? onRevealed : null,
            ),
          ),
      ],
    );
  }
}

class _BigButton extends StatelessWidget {
  const _BigButton({
    required this.label,
    required this.color,
    required this.textColor,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final Color color;
  final Color textColor;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 150),
      opacity: enabled ? 1 : 0.4,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          height: 56,
          width: double.infinity,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }
}

/// Kept for tests: what each scripted row teaches.
List<List<LetterState>> onboardingStates() => [
      for (final w in OnboardingScreen.script)
        checkWord(w, OnboardingScreen.answer).map((r) => r.state).toList(),
    ];
