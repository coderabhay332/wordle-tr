import 'dart:math';

/// One word placed on the mini grid.
class CrossPlacement {
  const CrossPlacement({
    required this.word,
    required this.row,
    required this.col,
    required this.across,
    this.givenIndex,
  });

  final String word;
  final int row;
  final int col;
  final bool across;

  /// Index (inside [word]) of the letter shared with the previous word.
  /// The player gets it for free once the previous word is solved.
  final int? givenIndex;

  int rowOf(int i) => across ? row : row + i;
  int colOf(int i) => across ? col + i : col;
}

/// A small chain of crossing words: across, down, across, ...
/// Each word shares exactly one letter with the word before it.
class CrossPuzzle {
  CrossPuzzle(this.words)
      : rows = words.fold(0, (m, w) => max(m, w.rowOf(w.word.length - 1) + 1)),
        cols = words.fold(0, (m, w) => max(m, w.colOf(w.word.length - 1) + 1));

  final List<CrossPlacement> words;
  final int rows;
  final int cols;

  /// Letter at a cell, or null for an empty cell.
  String? letterAt(int r, int c) {
    for (final w in words) {
      for (var i = 0; i < w.word.length; i++) {
        if (w.rowOf(i) == r && w.colOf(i) == c) return w.word[i];
      }
    }
    return null;
  }

  /// Indices of words that cover a cell.
  List<int> wordsAt(int r, int c) => [
        for (var k = 0; k < words.length; k++)
          for (var i = 0; i < words[k].word.length; i++)
            if (words[k].rowOf(i) == r && words[k].colOf(i) == c) k,
      ];
}

/// Builds a puzzle of [count] words (2 or 3) from [words]. Returns null when
/// the list is too small to find crossings.
CrossPuzzle? buildCrossPuzzle(List<String> words, Random rng,
    {int count = 3, int attempts = 400}) {
  if (words.length < count) return null;

  // Index: letter -> words containing it, for fast crossing lookups.
  final byLetter = <String, List<String>>{};
  for (final w in words) {
    for (final ch in w.split('').toSet()) {
      (byLetter[ch] ??= []).add(w);
    }
  }

  for (var attempt = 0; attempt < attempts; attempt++) {
    final first = words[rng.nextInt(words.length)];
    final placed = <({String word, int row, int col, bool across, int? given})>[
      (word: first, row: 0, col: 0, across: true, given: null),
    ];
    var ok = true;
    for (var k = 1; k < count && ok; k++) {
      final prev = placed.last;
      ok = false;
      for (var tries = 0; tries < 30 && !ok; tries++) {
        // Pick a crossing letter on the previous word.
        final i = rng.nextInt(prev.word.length);
        // Keep the new word away from the one two steps back so cells never
        // touch: the crossing on the previous word must be >= 2 cells from
        // where the previous word itself was crossed.
        if (prev.given != null && (i - prev.given!).abs() < 2) continue;
        final letter = prev.word[i];
        final pool = byLetter[letter];
        if (pool == null || pool.isEmpty) continue;
        final next = pool[rng.nextInt(pool.length)];
        if (placed.any((p) => p.word == next)) continue;
        final js = [
          for (var j = 0; j < next.length; j++)
            if (next[j] == letter) j,
        ];
        final j = js[rng.nextInt(js.length)];
        final crossRow = prev.across ? prev.row : prev.row + i;
        final crossCol = prev.across ? prev.col + i : prev.col;
        final across = !prev.across;
        final row = across ? crossRow : crossRow - j;
        final col = across ? crossCol - j : crossCol;
        final candidate =
            (word: next, row: row, col: col, across: across, given: j);
        if (_fits(placed, candidate)) {
          placed.add(candidate);
          ok = true;
        }
      }
    }
    if (!ok) continue;

    // Shift so the top-left cell is (0, 0).
    var minR = 0, minC = 0;
    for (final p in placed) {
      minR = min(minR, p.row);
      minC = min(minC, p.col);
    }
    return CrossPuzzle([
      for (final p in placed)
        CrossPlacement(
          word: p.word,
          row: p.row - minR,
          col: p.col - minC,
          across: p.across,
          givenIndex: p.given,
        ),
    ]);
  }
  return null;
}

typedef _P = ({String word, int row, int col, bool across, int? given});

Iterable<(int, int, String)> _cells(_P p) sync* {
  for (var i = 0; i < p.word.length; i++) {
    yield (
      p.across ? p.row : p.row + i,
      p.across ? p.col + i : p.col,
      p.word[i],
    );
  }
}

/// A candidate fits when every shared cell has the same letter and it only
/// touches the grid through its single crossing.
bool _fits(List<_P> placed, _P candidate) {
  final occupied = <(int, int), String>{};
  for (final p in placed) {
    for (final (r, c, ch) in _cells(p)) {
      occupied[(r, c)] = ch;
    }
  }
  var shared = 0;
  for (final (r, c, ch) in _cells(candidate)) {
    final existing = occupied[(r, c)];
    if (existing != null) {
      if (existing != ch) return false;
      shared++;
      continue;
    }
    // No side-by-side neighbours outside the crossing.
    final sides = candidate.across
        ? [(r - 1, c), (r + 1, c)]
        : [(r, c - 1), (r, c + 1)];
    for (final s in sides) {
      if (occupied.containsKey(s)) return false;
    }
  }
  // Nothing directly before the first or after the last letter.
  final (fr, fc, _) = _cells(candidate).first;
  final (lr, lc, _) = _cells(candidate).last;
  final before = candidate.across ? (fr, fc - 1) : (fr - 1, fc);
  final after = candidate.across ? (lr, lc + 1) : (lr + 1, lc);
  if (occupied.containsKey(before) || occupied.containsKey(after)) return false;
  return shared == 1;
}

/// Coins for completing the whole chain.
const int crossCompleteBonus = 250;
