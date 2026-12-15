import 'models.dart';
import 'strings.dart';

/// Scores a guess in two passes: exact matches first, then letters that are
/// elsewhere in the word, so repeated letters are never over-counted.
/// Callers uppercase with Turkish rules; here letters are compared as given.
List<LetterResult> checkWord(String guess, String answer) {
  final g = guess.split('');
  final pool = answer.split('');
  final states = List<LetterState>.filled(g.length, LetterState.wrong);

  // Pass 1: exact matches.
  for (var i = 0; i < g.length; i++) {
    if (i < pool.length && g[i] == pool[i]) {
      states[i] = LetterState.correct;
      pool[i] = '#';
    }
  }
  // Pass 2: letters elsewhere in the word, each pool letter consumed once.
  for (var i = 0; i < g.length; i++) {
    if (states[i] == LetterState.correct) continue;
    final at = pool.indexOf(g[i]);
    if (at != -1) {
      states[i] = LetterState.inWord;
      pool[at] = '#';
    }
  }
  return [for (var i = 0; i < g.length; i++) LetterResult(g[i], states[i], i)];
}

bool isCorrect(String guess, String answer) => guess == answer;

bool isAllCorrect(List<LetterResult> results) =>
    results.isNotEmpty && results.every((r) => r.state == LetterState.correct);

/// Returns null when [guess] respects hard mode, otherwise the Turkish
/// violation message. [previous] holds the evaluated earlier guesses.
String? hardModeViolation(List<List<LetterResult>> previous, String guess, AppLanguage language) {
  final s = S.of(language);
  // Green letters must stay in place.
  for (final row in previous) {
    for (final r in row) {
      if (r.state == LetterState.correct && guess[r.index] != r.letter) {
        return s.hardModePosition(r.index, r.letter);
      }
    }
  }
  // Yellow letters must appear somewhere.
  for (final row in previous) {
    for (final r in row) {
      if (r.state == LetterState.inWord && !guess.contains(r.letter)) {
        return s.hardModeContains(r.letter);
      }
    }
  }
  return null;
}

bool isHardModeValid(List<List<LetterResult>> previous, String guess, AppLanguage language) =>
    hardModeViolation(previous, guess, language) == null;
