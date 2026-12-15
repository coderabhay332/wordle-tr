import 'package:flutter/services.dart';

import '../game/game_state.dart';

/// Maps game moments to physical feedback. Each pattern is meant to be felt,
/// not noticed: a tick for typing, a thud for a mistake, a little drumroll
/// for a win.
class Haptics {
  Haptics._();

  static bool enabled = true;

  /// Keyboard taps. Called straight from the key widget for zero latency.
  static void key() {
    if (enabled) HapticFeedback.selectionClick();
  }

  static void play(HapticEvent event) {
    if (!enabled) return;
    switch (event) {
      case HapticEvent.reveal:
        HapticFeedback.lightImpact();
        break;
      case HapticEvent.invalid:
        HapticFeedback.heavyImpact();
        break;
      case HapticEvent.lose:
        HapticFeedback.mediumImpact();
        break;
      case HapticEvent.win:
        // Three rising taps, timed with the tile dance.
        HapticFeedback.lightImpact();
        Future.delayed(const Duration(milliseconds: 200), HapticFeedback.mediumImpact);
        Future.delayed(const Duration(milliseconds: 400), HapticFeedback.heavyImpact);
        break;
    }
  }
}
