import 'package:flutter_test/flutter_test.dart';
import 'package:wordle_tr/core/constants.dart';
import 'package:wordle_tr/core/models.dart';
import 'package:wordle_tr/core/turkish_utils.dart';
import 'package:wordle_tr/core/word_checker.dart';
import 'package:wordle_tr/data/word_repository.dart';

List<LetterState> states(String g, String a) =>
    checkWord(g, a).map((e) => e.state).toList();

void main() {
  test('Turkish case conversion', () {
    expect(turkishToUpper('ılık iş'), 'ILIK İŞ');
    expect(turkishToLower('ILIK İŞ'), 'ılık iş');
    expect(turkishToUpper('çğöşü'), 'ÇĞÖŞÜ');
  });

  test('checkWord handles duplicates with two passes', () {
    const c = LetterState.correct, i = LetterState.inWord, w = LetterState.wrong;
    expect(states('KALEM', 'KALEM'), [c, c, c, c, c]);
    expect(states('ALLAH', 'KALEM'), [i, w, c, w, w]);
    expect(states('ELMAS', 'KALEM'), [i, i, i, i, w]);
    expect(states('AAAAA', 'KALEM'), [w, c, w, w, w]);
  });

  test('hard mode', () {
    final prev = [checkWord('KALEM', 'MASAL')];
    expect(hardModeViolation(prev, 'BALIM', AppLanguage.turkish), isNull);
    expect(hardModeViolation(prev, 'BOLUM', AppLanguage.turkish),
        'Zor mod ihlali: 2. konum A olmalı');
    expect(hardModeViolation(prev, 'BANAL', AppLanguage.turkish),
        'Zor mod ihlali: Tahmin M içermeli');
    expect(isHardModeValid([], 'ANYTH', AppLanguage.turkish), isTrue);
  });

  test('win reward and constants', () {
    expect(GameConstants.winReward(1), 150);
    expect(GameConstants.winReward(6), 50);
  });

  test('daily word is deterministic and LCG shuffle is stable', () {
    final repo = WordRepository(
        List.generate(100, (i) => String.fromCharCodes([65 + i % 26, 65 + i ~/ 26, 66, 67, 68])));
    final d = DateTime(2025, 3, 14);
    expect(repo.getDailyWord(d), repo.getDailyWord(DateTime(2025, 3, 14, 18)));
    expect(WordRepository.dailySeed(d), 20250314);
    expect(WordRepository.daysSinceEpoch(DateTime(2024, 1, 2)), 1);
    final a = WordRepository.lcgShuffle([1, 2, 3, 4, 5, 6], 42);
    expect(a, WordRepository.lcgShuffle([1, 2, 3, 4, 5, 6], 42));
    expect([...a]..sort(), [1, 2, 3, 4, 5, 6]);
  });
}
