import 'package:flutter/material.dart';

/// Game rules, economy values, colors and animation durations.
/// Tuned for this game; adjust freely after looking at retention data.
class GameConstants {
  GameConstants._();

  static const int maxAttempts = 6;
  static const int wordLength = 5;

  // Economy
  static const int startingCoins = 500;
  static const int shareBonusCoins = 200;
  static const int hintCost = 150;
  static const int dartCost = 125;
  static const int skipCost = 200;
  static const int modeUnlockCost = 250;
  static const int dailyCoinCap = 1000;
  static const int dailyLoginReward = 50;
  static const int minWinReward = 50;
  static const int maxWinReward = 150;

  /// Word Fever: seconds available for each word.
  static const int feverSeconds = 120;

  /// First day of the daily puzzle calendar.
  static final DateTime dailyEpoch = DateTime(2024, 1, 1);

  // Turkish keyboard (exact layout). '⌫' = backspace, '✓' = enter.
  static const List<List<String>> keyboardRows = [
    ['E', 'R', 'T', 'Y', 'U', 'I', 'O', 'P', 'Ğ', 'Ü'],
    ['A', 'S', 'D', 'F', 'G', 'H', 'J', 'K', 'L', 'Ş', 'İ'],
    ['⌫', 'Z', 'X', 'C', 'V', 'B', 'N', 'M', 'Ö', 'Ç', '✓'],
  ];

  // English QWERTY keyboard layout.
  static const List<List<String>> englishKeyboardRows = [
    ['Q', 'W', 'E', 'R', 'T', 'Y', 'U', 'I', 'O', 'P'],
    ['A', 'S', 'D', 'F', 'G', 'H', 'J', 'K', 'L'],
    ['⌫', 'Z', 'X', 'C', 'V', 'B', 'N', 'M', '✓'],
  ];

  static const String backspaceKey = '⌫';
  static const String enterKey = '✓';

  /// Reward for winning in [guessCount] guesses: 150 for 1 guess down to 50 for 6.
  static int winReward(int guessCount) {
    const step = (maxWinReward - minWinReward) / (maxAttempts - 1);
    final value = maxWinReward - ((guessCount - 1) * step).round();
    return value.clamp(minWinReward, maxWinReward);
  }
}

/// Nakama endpoints (see data/nakama_service.dart).
class NakamaEndpoints {
  NakamaEndpoints._();
  static String leaderboard(String id) => '/v2/leaderboard/$id';
  static const String tournament = '/v2/tournament';
  static const String pendingRewards = '/pending-rewards';
  static const String ackRewards = '/players/ack-rewards';
}

class AppColors {
  AppColors._();

  static const Color correct = Color(0xFF538D4E);
  static const Color inWord = Color(0xFFB59F3B);
  static const Color wrongDark = Color(0xFF3A3A3C);
  static const Color wrongLight = Color(0xFF787C7E);

  static const Color correctBlind = Color(0xFFF5793A);
  static const Color inWordBlind = Color(0xFF85C0F9);

  static const Color emptyTileDark = Color(0xFF121213);
  static const Color emptyTileLight = Color(0xFFFFFFFF);
  static const Color emptyOutlineDark = Color(0xFF565758);
  static const Color emptyOutlineLight = Color(0xFFD3D6DA);
  static const Color filledOutline = Color(0xFF878A8C);

  static const Color keyDark = Color(0xFF818384);
  static const Color keyLight = Color(0xFFD3D6DA);

  static const Color backgroundDark = Color(0xFF121213);
  static const Color backgroundLight = Color(0xFFFFFFFF);
  static const Color textDark = Color(0xFFFFFFFF);
  static const Color textLight = Color(0xFF1A1A1B);
  static const Color headerDark = Color(0xFF121213);
  static const Color headerLight = Color(0xFFF9F9F9);

  static const Color coin = Color(0xFFF5C518);
  static const Color lost = Color(0xFFD9534F);
  static const Color today = Color(0xFF3B82F6);
}

class AppDurations {
  AppDurations._();

  static const Duration flipHalf = Duration(milliseconds: 125);
  static const Duration flip = Duration(milliseconds: 250);
  static const Duration flipStagger = Duration(milliseconds: 250);
  static const Duration shakeStep = Duration(milliseconds: 50);
  static const Duration shake = Duration(milliseconds: 250);
  static const Duration keyPressHalf = Duration(milliseconds: 80);
  static const Duration keyPress = Duration(milliseconds: 160);
  static const Duration keyColor = Duration(milliseconds: 150);
  static const Duration tilePop = Duration(milliseconds: 100);
  static const Duration danceStagger = Duration(milliseconds: 200);
  static const Duration danceJump = Duration(milliseconds: 600);
  static const Duration panelFade = Duration(milliseconds: 300);
  static const Duration panelDelay = Duration(seconds: 1);
  static const Duration toast = Duration(milliseconds: 1600);
  static const Duration coinCount = Duration(milliseconds: 600);

  /// Time the win dance needs to finish for a row of [letters] tiles.
  static Duration danceTotal(int letters) =>
      danceStagger * (letters - 1) + danceJump;
}
