import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../game/game_state.dart';
import 'tile_widget.dart';

/// The 6x5 grid of tiles.
class BoardWidget extends StatelessWidget {
  const BoardWidget({super.key});

  static const double maxTile = 60;
  static const double gap = 5;
  static const double maxWidth = 350;

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameState>();
    final rows = game.maxAttempts;
    final cols = game.wordLength;
    return LayoutBuilder(builder: (context, constraints) {
      final w = min(constraints.maxWidth, maxWidth);
      final h = constraints.maxHeight.isFinite ? constraints.maxHeight : 1000.0;
      final size = max(
        20.0,
        min(maxTile, min((h - gap * (rows - 1)) / rows, (w - gap * (cols - 1)) / cols)),
      );
      final revealRow = game.revealing ? game.results.length - 1 : -1;
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var r = 0; r < rows; r++)
              Padding(
                padding: EdgeInsets.only(bottom: r == rows - 1 ? 0 : gap),
                child: ShakeWidget(
                  trigger: game.shakeSeq,
                  active: r == game.currentRow,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var c = 0; c < cols; c++)
                        Padding(
                          padding: EdgeInsets.only(right: c == cols - 1 ? 0 : gap),
                          child: TileWidget(
                            letter: game.letterAt(r, c),
                            state: game.stateAt(r, c),
                            col: c,
                            size: size,
                            animateReveal: r == revealRow,
                            isHint: game.isHintAt(r, c),
                            dart: game.dartAt(r, c),
                            danceSeq: game.danceSeq,
                            danceActive: r == game.danceRow,
                            onFlipDone: c == cols - 1 ? game.completeReveal : null,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
    });
  }
}
