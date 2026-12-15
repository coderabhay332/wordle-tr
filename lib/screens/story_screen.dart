import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../core/story.dart';
import '../game/game_controller.dart';
import '../game/game_state.dart';
import '../theme/app_theme.dart';
import '../widgets/coin_display.dart';
import '../widgets/screen_header.dart';

/// The journey map: cities top to bottom, each with a winding trail of stops.
class StoryScreen extends StatefulWidget {
  const StoryScreen({super.key});

  @override
  State<StoryScreen> createState() => _StoryScreenState();
}

class _StoryScreenState extends State<StoryScreen> {
  final GlobalKey _currentKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    // Bring the player straight to where they left off.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _currentKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(ctx,
            alignment: 0.5,
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic);
      }
    });
  }

  void _open(int level) {
    final game = context.read<GameState>();
    if (level > game.storyProgress) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(context.s.storyLocked)));
      return;
    }
    if (context.read<GameController>().startStory(level)) {
      Navigator.of(context).pushNamed('/game');
    }
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameState>();
    final c = context.colors;
    final s = context.s;
    return Scaffold(
      backgroundColor: c.background,
      body: Column(
        children: [
          ScreenHeader(
            title: s.storyTitle,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            actions: [
              CoinDisplay(
                coins: game.coins,
                onTap: () => Navigator.pushNamed(context, '/shop'),
              ),
              const SizedBox(width: 8),
            ],
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
              child: Column(
                children: [
                  for (var i = 0; i < storyChapters.length; i++)
                    _ChapterSection(
                      index: i,
                      progress: game.storyProgress,
                      currentKey: _currentKey,
                      onTapLevel: _open,
                    )
                        .animate()
                        .fadeIn(delay: (60 * i).ms, duration: 300.ms),
                  if (game.storyFinished)
                    Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: Text('🏁  ${s.storyComplete}',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium!
                              .copyWith(fontWeight: FontWeight.w900)),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChapterSection extends StatelessWidget {
  const _ChapterSection({
    required this.index,
    required this.progress,
    required this.currentKey,
    required this.onTapLevel,
  });

  final int index;
  final int progress;
  final GlobalKey currentKey;
  final ValueChanged<int> onTapLevel;

  static const double nodeSize = 54;
  static const double rowHeight = 78;

  @override
  Widget build(BuildContext context) {
    final chapter = storyChapters[index];
    final lang = context.read<GameState>().language;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final accent = Color(chapter.color);
    final first = chapterStart(index);
    final done = (progress - first).clamp(0, chapter.levels);
    final locked = progress < first;

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        children: [
          // City card.
          AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: locked ? 0.55 : 1,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: accent.withOpacity(0.14),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: accent.withOpacity(0.5)),
              ),
              child: Row(
                children: [
                  Text(chapter.emoji, style: const TextStyle(fontSize: 34)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(chapter.name(lang),
                            style: text.titleLarge!
                                .copyWith(fontWeight: FontWeight.w900)),
                        const SizedBox(height: 2),
                        Text(chapter.tagline(lang),
                            style: text.bodyMedium!.copyWith(color: c.subtleText)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('$done/${chapter.levels}',
                      style: text.titleSmall!.copyWith(
                          fontWeight: FontWeight.w900, color: accent)),
                ],
              ),
            ),
          ),
          // Winding trail of stops.
          LayoutBuilder(builder: (context, box) {
            final w = box.maxWidth;
            Offset center(int i) => Offset(
                  w / 2 + sin(i * 1.15 + index) * w * 0.26,
                  rowHeight * i + rowHeight / 2 + 6,
                );
            final centers = [for (var i = 0; i < chapter.levels; i++) center(i)];
            return SizedBox(
              height: rowHeight * chapter.levels + 12,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _TrailPainter(
                        centers: centers,
                        doneUpTo: done,
                        doneColor: accent,
                        todoColor: c.emptyOutline,
                      ),
                    ),
                  ),
                  for (var i = 0; i < chapter.levels; i++)
                    Positioned(
                      left: centers[i].dx - nodeSize / 2,
                      top: centers[i].dy - nodeSize / 2,
                      child: _StopNode(
                        key: first + i == progress ? currentKey : null,
                        number: first + i + 1,
                        state: first + i < progress
                            ? _StopState.done
                            : first + i == progress
                                ? _StopState.current
                                : _StopState.locked,
                        finale: i == chapter.levels - 1,
                        accent: accent,
                        onTap: () => onTapLevel(first + i),
                      ),
                    ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

enum _StopState { done, current, locked }

class _StopNode extends StatelessWidget {
  const _StopNode({
    super.key,
    required this.number,
    required this.state,
    required this.finale,
    required this.accent,
    required this.onTap,
  });

  final int number;
  final _StopState state;
  final bool finale;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final size = _ChapterSection.nodeSize;
    final Widget label;
    final Color fill;
    final Color border;
    switch (state) {
      case _StopState.done:
        fill = accent;
        border = accent;
        label = const Icon(Icons.check_rounded, color: Colors.white, size: 26);
        break;
      case _StopState.current:
        fill = c.background;
        border = accent;
        label = Text('$number',
            style: TextStyle(
                color: accent, fontSize: 18, fontWeight: FontWeight.w900));
        break;
      case _StopState.locked:
        fill = c.surface;
        border = c.emptyOutline;
        label = finale
            ? Icon(Icons.star_rounded, color: c.subtleText, size: 22)
            : Icon(Icons.lock_rounded, color: c.subtleText, size: 18);
        break;
    }
    Widget node = GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: fill,
          shape: BoxShape.circle,
          border: Border.all(color: border, width: state == _StopState.current ? 4 : 2),
          boxShadow: state == _StopState.locked
              ? null
              : [
                  BoxShadow(
                      color: accent.withOpacity(0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 4)),
                ],
        ),
        child: label,
      ),
    );
    // The current stop breathes gently so the eye finds it without a label.
    if (state == _StopState.current) {
      node = node
          .animate(onPlay: (ctl) => ctl.repeat(reverse: true))
          .scaleXY(begin: 1, end: 1.08, duration: 900.ms, curve: Curves.easeInOut);
    }
    return node;
  }
}

/// Dashed curve linking the stops; the travelled part is drawn solid.
class _TrailPainter extends CustomPainter {
  _TrailPainter({
    required this.centers,
    required this.doneUpTo,
    required this.doneColor,
    required this.todoColor,
  });

  final List<Offset> centers;
  final int doneUpTo;
  final Color doneColor;
  final Color todoColor;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < centers.length - 1; i++) {
      final a = centers[i];
      final b = centers[i + 1];
      final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
      final ctrl = Offset(mid.dx + (b.dy - a.dy) * 0.25, mid.dy);
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy, b.dx, b.dy);
      final travelled = i < doneUpTo;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = travelled ? doneColor.withOpacity(0.7) : todoColor;
      if (travelled) {
        canvas.drawPath(path, paint);
      } else {
        for (final metric in path.computeMetrics()) {
          for (double d = 0; d < metric.length; d += 12) {
            canvas.drawPath(metric.extractPath(d, min(d + 5, metric.length)), paint);
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(_TrailPainter old) =>
      old.doneUpTo != doneUpTo ||
      old.doneColor != doneColor ||
      old.todoColor != todoColor ||
      old.centers.length != centers.length;
}
