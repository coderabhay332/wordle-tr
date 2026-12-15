import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordle_tr/core/models.dart';
import 'package:wordle_tr/core/strings.dart';
import 'package:wordle_tr/data/nakama_service.dart';
import 'package:wordle_tr/data/save_manager.dart';
import 'package:wordle_tr/data/word_repository.dart';
import 'package:wordle_tr/game/game_state.dart';
import 'package:wordle_tr/main.dart';

Future<GameState> makeState({bool hard = false}) async {
  SharedPreferences.setMockInitialValues({'hardMode': hard, 'onboarded': true});
  final save = SaveManager(await SharedPreferences.getInstance());
  final repo = WordRepository(['kalem', 'masal', 'kitap', 'bahar']);
  final game = GameState(repo: repo, save: save);
  await game.init();
  return game;
}

void typeWord(GameState g, String w) {
  for (final ch in w.split('')) {
    g.typeLetter(ch);
  }
  g.submitGuess();
}

Future<void> advance(WidgetTester tester, Duration total) async {
  for (var t = 0; t < total.inMilliseconds; t += 50) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('state: validation, hard mode persistence, key never degrades', () async {
    final g = await makeState(hard: true);
    expect(g.hardMode, isTrue);
    g.startFriends('masal');
    g.typeLetter('K');
    g.submitGuess();
    expect(g.guesses, isEmpty); // not enough letters
    g.backspace();
    typeWord(g, 'KALEM');
    g.completeReveal();
    expect(g.keyStates['A'], LetterState.correct);
    typeWord(g, 'BAHAR');
    expect(g.guesses.length, 1); // hard mode: must contain L
    for (var i = 0; i < 5; i++) {
      g.backspace();
    }
    typeWord(g, 'MASAL');
    g.completeReveal();
    expect(g.status, GameStatus.won);
    expect(g.keyStates['A'], LetterState.correct);
    final app = S.of(g.language).appTitle;
    expect(g.shareText(), startsWith('$app · Arkadaşlarla 2/6\n\n'));
    expect(g.shareText(), endsWith('#${app.replaceAll(' ', '')}'));
  });

  test('economy: hint, dart, coin cap', () async {
    final g = await makeState();
    await g.startClassic();
    expect(g.coins, 500);
    expect(g.useHint(), BoosterResult.done);
    expect(g.coins, 350);
    expect(g.hints.length, 1);
    g.typeLetter('K');
    expect(g.useDart(), BoosterResult.done);
    expect(g.coins, 225);
    expect(g.addCoins(5000), 1000);
    expect(g.addCoins(10), 0);
    expect(g.addCoins(10, capped: false), 10);
  });

  testWidgets('board flips, keyboard colours and win overlay appear',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final game = await makeState();
    game.startFriends('kalem');
    await tester.pumpWidget(WordleApp(game: game, nakama: MockNakamaService(game.save)));
    await tester.pump();
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.pushNamed('/game');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Z').first);
    await tester.pump();
    expect(game.slots.first, 'Z');
    await tester.tap(find.byIcon(Icons.backspace_outlined));
    await tester.pump();
    expect(game.slots.first, isNull);

    await tester.tap(find.byIcon(Icons.check_rounded));
    await tester.pump();
    expect(find.text('Yeterli harf yok'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));

    typeWord(game, 'MASAL');
    await tester.pump();
    expect(game.revealing, isTrue);
    expect(game.keyStates, isEmpty); // keys update after the last flip
    await advance(tester, const Duration(milliseconds: 1600));
    expect(game.revealing, isFalse);
    expect(game.keyStates['M'], LetterState.inWord);

    typeWord(game, 'KALEM');
    await advance(tester, const Duration(milliseconds: 1600));
    expect(game.status, GameStatus.won);
    expect(game.overlayVisible, isFalse);
    await advance(tester, const Duration(milliseconds: 2400));
    expect(game.overlayVisible, isTrue);
    await advance(tester, const Duration(milliseconds: 400));
    expect(find.text('Tebrikler! 🎉'), findsOneWidget);
    expect(find.text('Kelime: KALEM'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
