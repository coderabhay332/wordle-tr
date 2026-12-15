import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:wordle_tr/data/nakama_service.dart';
import 'package:wordle_tr/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordle_tr/core/crossword.dart';
import 'package:wordle_tr/core/events.dart';
import 'package:wordle_tr/core/models.dart';
import 'package:wordle_tr/core/story.dart';
import 'package:wordle_tr/data/save_manager.dart';
import 'package:wordle_tr/data/word_repository.dart';
import 'package:wordle_tr/game/game_state.dart';
import 'package:wordle_tr/screens/onboarding_screen.dart';

final today = DateTime(2026, 12, 13, 10);
final words = File('assets/words/turkish_5letter.txt').readAsLinesSync();

Future<GameState> makeState([Map<String, Object> prefs = const {}]) async {
  SharedPreferences.setMockInitialValues(prefs);
  final save = SaveManager(await SharedPreferences.getInstance());
  final game = GameState(
    repo: WordRepository(words),
    save: save,
    clock: () => today,
    random: Random(7),
  );
  await game.init();
  return game;
}

/// Types [word] like a player: pre-filled (given/hint) cells are skipped.
void play(GameState g, String word) {
  for (var i = 0; i < word.length; i++) {
    if (!g.hints.contains(i)) g.typeLetter(word[i]);
  }
  g.submitGuess();
  g.completeReveal();
}

/// Valid guesses that are not the answer.
List<String> wrongWords(GameState g, int n) =>
    g.repo.words.where((w) => w != g.answer).take(n).toList();

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('onboarding script teaches one idea per row', () {
    const c = LetterState.correct, i = LetterState.inWord, w = LetterState.wrong;
    final rows = onboardingStates();
    expect(rows[0], [c, w, w, c, w]); // greens only
    expect(rows[1], [i, c, w, w, i]); // yellow + gray appear
    expect(rows[2], [c, c, c, c, c]); // win
  });

  test('story: progress, chapter bonus, fresh word after a loss', () async {
    final g = await makeState();
    expect(g.startStory(1), isFalse, reason: 'locked');
    expect(g.startStory(0), isTrue);
    play(g, g.answer);
    expect(g.status, GameStatus.won);
    expect(g.storyProgress, 1);

    // Finale of Istanbul (level 5) pays the chapter bonus.
    final g2 = await makeState({'storyProgress': 5});
    g2.startStory(5);
    final before = g2.coins;
    play(g2, g2.answer);
    expect(g2.bonusEarned, storyChapterBonus);
    expect(g2.coins - before, 150 + storyChapterBonus);
    expect(storyPosition(g2.storyProgress).chapter.id, 'izmir');

    // Losing gives a different word on retry.
    final g3 = await makeState();
    g3.startStory(0);
    final first = g3.answer;
    for (final w in wrongWords(g3, 6)) {
      play(g3, w);
    }
    expect(g3.status, GameStatus.lost);
    expect(g3.storyProgress, 0);
    g3.startStory(0);
    expect(g3.answer, isNot(first));
  });

  test('event: doors open up to today, wins are saved with bonus', () async {
    final g = await makeState();
    final e = activeEvent(today)!;
    expect(e.id, 'yilbasi-2026');
    expect(g.startEvent(e, 13), isFalse, reason: 'Dec 14 is tomorrow');
    expect(g.startEvent(e, 12), isTrue);
    final before = g.coins;
    play(g, g.answer);
    await Future<void>.delayed(Duration.zero);
    expect(g.eventDayStatus(e, 12), DailyStatus.completed);
    expect(g.coins - before, 150 + eventDoorBonus);
    // Re-opening restores the finished door instead of a new word.
    final answer = g.answer;
    g.startEvent(e, 12);
    expect(g.answer, answer);
    expect(g.isFinished, isTrue);
  });

  test('secret word: locked, 4 tries, no boosters', () async {
    final g = await makeState();
    expect(g.startSecret(), isFalse);
    expect(g.unlockMode(GameMode.secret), isTrue);
    expect(g.startSecret(), isTrue);
    expect(g.maxAttempts, secretMaxAttempts);
    expect(g.useHint(), BoosterResult.unavailable);
    for (final w in wrongWords(g, 4)) {
      play(g, w);
    }
    expect(g.status, GameStatus.lost);
    expect(g.secretStatusToday, DailyStatus.lost);
  });

  testWidgets('crossword: shared letter is given, chain advances', (tester) async {
    final g = await makeState();
    expect(g.startCross(), isTrue);
    final puzzle = g.crossPuzzle!;
    expect(puzzle.words.length, 3);
    expect(g.hints, isEmpty);

    play(g, g.answer);
    expect(g.crossAdvancing, isTrue);
    await tester.pump(const Duration(seconds: 3));
    expect(g.crossIndex, 1);
    expect(g.answer, puzzle.words[1].word);
    final given = puzzle.words[1].givenIndex!;
    expect(g.hints, {given});
    expect(g.slots[given], g.answer[given]);

    play(g, g.answer);
    expect(g.crossAdvancing, isTrue);
    await tester.pump(const Duration(seconds: 3));
    expect(g.crossIndex, 2);
    final before = g.coins;
    play(g, g.answer);
    expect(g.crossAdvancing, isFalse);
    expect(g.status, GameStatus.won);
    expect(g.coins - before, crossCompleteBonus);
    await tester.pump(const Duration(seconds: 5));
    g.dispose();
  });

  test('crossword generator never produces touching words', () {
    final repo = WordRepository(words);
    for (var seed = 0; seed < 200; seed++) {
      final p = buildCrossPuzzle(repo.words, Random(seed))!;
      var filled = 0;
      for (var r = 0; r < p.rows; r++) {
        for (var c = 0; c < p.cols; c++) {
          if (p.letterAt(r, c) != null) filled++;
        }
      }
      // 3 words x 5 letters, minus 2 shared cells.
      expect(filled, 13, reason: 'seed $seed');
    }
  });

  test('haptics fire through the hook and respect the setting', () async {
    final g = await makeState();
    final events = <HapticEvent>[];
    g.onHaptic = events.add;
    g.startStory(0);
    g.typeLetter('A');
    g.submitGuess(); // too short
    expect(events, [HapticEvent.invalid]);
    await g.setHaptics(false);
    g.submitGuess();
    expect(events.length, 1);
  });

  testWidgets('first launch: onboarding plays through and lands on home',
      (tester) async {
    tester.view.physicalSize = const Size(720, 1280); // small phone
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final g = await makeState();
    await tester.pumpWidget(WordleApp(game: g, nakama: MockNakamaService(g.save)));
    await tester.pumpAndSettle();
    expect(find.text('Kelimeyi 6 denemede bul'), findsOneWidget);
    for (var row = 0; row < 3; row++) {
      await tester.tap(find.text('Dene'));
      for (var t = 0; t < 2000; t += 50) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }
    await tester.pumpAndSettle();
    expect(find.text('İşte bu. Kaptın işi.'), findsOneWidget);
    await tester.tap(find.text('Hadi oynayalım'));
    await tester.pumpAndSettle();
    expect(g.onboarded, isTrue);
    expect(find.text('Yolculuk'), findsWidgets); // story card on home
    expect(tester.takeException(), isNull);
  });
}
