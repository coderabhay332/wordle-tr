import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants.dart';
import '../core/models.dart';
import '../game/game_state.dart';
import 'key_widget.dart';

/// Full keyboard — Turkish QWERTY or English QWERTY depending on game language.
class KeyboardWidget extends StatelessWidget {
  const KeyboardWidget({super.key, required this.onKey});

  final ValueChanged<String> onKey;

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameState>();
    final rows = game.language == AppLanguage.english
        ? GameConstants.englishKeyboardRows
        : GameConstants.keyboardRows;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final row in rows)
            Row(
              children: [
                for (final label in row)
                  KeyWidget(
                    key: ValueKey(label),
                    label: label,
                    state: game.keyStates[label],
                    flex: (label == GameConstants.backspaceKey ||
                            label == GameConstants.enterKey)
                        ? 3
                        : 2,
                    onPressed: onKey,
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
