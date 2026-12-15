/// Deterministic helpers shared by every mode that needs "the same word for
/// everyone" (daily, story, events, secret word). Pure Dart, no Flutter.

/// Fisher–Yates shuffle driven by a 32-bit linear congruential generator.
/// The same [seed] always produces the same order on every device.
List<T> seededShuffle<T>(List<T> input, int seed) {
  final list = List<T>.from(input);
  var state = seed & 0xFFFFFFFF;
  for (var i = list.length - 1; i > 0; i--) {
    state = (1664525 * state + 1013904223) & 0xFFFFFFFF;
    final j = (state >> 8) % (i + 1);
    final tmp = list[i];
    list[i] = list[j];
    list[j] = tmp;
  }
  return list;
}

/// Stable 32-bit FNV-1a hash, used to turn ids like "story-v1" into seeds.
int stringSeed(String s) {
  var h = 0x811C9DC5;
  for (final unit in s.codeUnits) {
    h ^= unit;
    h = (h * 0x01000193) & 0xFFFFFFFF;
  }
  return h;
}

/// Picks the [index]-th word of a deck shuffled with [salt]. Wraps around.
String deckWord(List<String> words, String salt, int index) {
  if (words.isEmpty) return '';
  final deck = seededShuffle(words, stringSeed(salt));
  final i = index % deck.length;
  return deck[i < 0 ? i + deck.length : i];
}

/// Whole days between two calendar dates, ignoring time of day and DST.
int calendarDaysBetween(DateTime from, DateTime to) =>
    DateTime.utc(to.year, to.month, to.day)
        .difference(DateTime.utc(from.year, from.month, from.day))
        .inDays;
