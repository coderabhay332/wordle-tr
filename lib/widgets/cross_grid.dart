import 'dart:math';

import 'package:flutter/material.dart';

import '../core/crossword.dart';
import '../theme/app_theme.dart';

/// Mini map of the crossword chain shown above the board. Solved words fill
/// in green; the word you're on is outlined, so it's always clear how the
/// pieces connect and which shared letter you got for free.
class CrossGrid extends StatelessWidget {
  const CrossGrid({
    super.key,
    required this.puzzle,
    required this.activeIndex,
    required this.solvedCurrent,
  });

  final CrossPuzzle puzzle;
  final int activeIndex;
  final bool solvedCurrent;

  static const double maxCell = 22;
  static const double gap = 2;
  static const double maxWidth = 260;

  bool _solved(int k) => k < activeIndex || (k == activeIndex && solvedCurrent);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LayoutBuilder(builder: (context, box) {
      final width = min(box.maxWidth - 24, maxWidth);
      final cell = min(maxCell, (width - gap * (puzzle.cols - 1)) / puzzle.cols);
      return SizedBox(
        width: cell * puzzle.cols + gap * (puzzle.cols - 1),
        height: cell * puzzle.rows + gap * (puzzle.rows - 1),
        child: Stack(
          children: [
            for (var r = 0; r < puzzle.rows; r++)
              for (var col = 0; col < puzzle.cols; col++)
                if (puzzle.letterAt(r, col) != null)
                  Positioned(
                    left: col * (cell + gap),
                    top: r * (cell + gap),
                    child: _cell(context, c, r, col, cell),
                  ),
          ],
        ),
      );
    });
  }

  Widget _cell(BuildContext context, WordleColors c, int r, int col, double size) {
    final owners = puzzle.wordsAt(r, col);
    final solved = owners.any(_solved);
    final active = owners.contains(activeIndex);
    final letter = puzzle.letterAt(r, col)!;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: solved ? c.correct : c.surface,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: active && !solved ? c.text : (solved ? c.correct : c.emptyOutline),
          width: active && !solved ? 1.5 : 1,
        ),
      ),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 250),
        opacity: solved ? 1 : 0,
        child: Text(
          letter,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: size * 0.55,
            height: 1,
          ),
        ),
      ),
    );
  }
}
