import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/constants.dart';
import '../core/models.dart';
import '../core/turkish_utils.dart';
import '../core/strings.dart';
import '../data/nakama_service.dart';
import 'game_state.dart';

/// Wraps [GameState] and implements the flows the screens trigger.
class GameController {
  GameController(this.game, this.nakama);

  final GameState game;
  final NakamaService nakama;

  // ---- Starting modes ----------------------------------------------------------
  Future<void> startClassic() => game.startClassic();
  Future<void> startFever() => game.startFever();
  Future<bool> startDaily(DateTime date) => game.startDaily(date);
  bool startFriends(String word) => game.startFriends(word);

  /// Handles "next word". Returns true when a new game started in place and
  /// false when the player should return to the previous screen.
  Future<bool> nextWord() async {
    switch (game.mode) {
      case GameMode.classic:
        await game.startClassic(forceNew: true);
        return true;
      case GameMode.wordFever:
        await game.startFever();
        return true;
      case GameMode.story:
        // Won: on to the next stop. Lost: same stop, fresh word.
        final level = game.status == GameStatus.won
            ? game.storyLevel + 1
            : game.storyLevel;
        return game.startStory(level);
      case GameMode.cross:
        return game.startCross();
      case GameMode.daily:
      case GameMode.friends:
      case GameMode.event:
      case GameMode.secret:
        return false;
    }
  }

  bool startStory(int level) => game.startStory(level);
  bool startCross() => game.startCross();
  bool startSecret() => game.startSecret();

  void leave() => game.leaveGame();

  // ---- Input -------------------------------------------------------------------
  void onKey(String key) {
    if (key == GameConstants.backspaceKey) {
      game.backspace();
    } else if (key == GameConstants.enterKey) {
      game.submitGuess();
    } else {
      game.typeLetter(key);
    }
  }

  /// Hardware keyboard input.
  void onCharacter(String character) {
    final isEnglish = game.language == AppLanguage.english;
    final upper = isEnglish ? character.toUpperCase() : turkishToUpper(character);
    if (isValidKeyboardLetter(upper, english: isEnglish)) game.typeLetter(upper);
  }

  // ---- Boosters ----------------------------------------------------------------
  /// Returns the booster outcome; shows the "not enough coins" message itself.
  BoosterResult hint() => _report(game.useHint());
  BoosterResult dart() => _report(game.useDart());
  Future<BoosterResult> skip() async => _report(await game.skipWord());

  BoosterResult _report(BoosterResult r) {
    if (r == BoosterResult.notEnoughCoins) {
      game.showMessage(S.of(game.language).toastNotEnoughCoins);
    }
    return r;
  }

  // ---- Sharing -------------------------------------------------------------------
  /// Copies the result to the clipboard, opens the share sheet and grants the
  /// one-time share bonus. Returns the bonus granted.
  Future<int> share() async {
    final text = game.shareText();
    await Clipboard.setData(ClipboardData(text: text));
    game.showMessage(S.of(game.language).toastCopied);
    try {
      await Share.share(text);
    } catch (_) {
      // Share sheet unavailable; the clipboard copy already succeeded.
    }
    return game.claimShareBonus();
  }

  /// Opens the TDK dictionary entry of the answer.
  Future<void> openDefinition() async {
    final uri = Uri.https(
        'sozluk.gov.tr', '/', {'kelime': turkishToLower(game.answer)});
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      game.showMessage(S.of(game.language).toastLinkFailed);
    }
  }

  // ---- Backend rewards -----------------------------------------------------------
  /// Fetches pending rewards from the (mock) Nakama service.
  Future<List<PendingReward>> pendingRewards() => nakama.getPendingRewards();

  /// Credits [rewards] and acknowledges them on the backend.
  Future<int> claimRewards(List<PendingReward> rewards) async {
    var total = 0;
    for (final r in rewards) {
      total += r.coins;
    }
    game.addCoins(total, capped: false);
    await nakama.ackRewards(rewards.map((e) => e.id).toList());
    return total;
  }
}
