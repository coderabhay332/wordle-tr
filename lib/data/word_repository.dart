import 'dart:math';

import 'package:flutter/services.dart' show rootBundle;

import '../core/constants.dart';
import '../core/models.dart';
import '../core/turkish_utils.dart';

class WordRepository {
  WordRepository(Iterable<String> words, {this.language = AppLanguage.turkish}) {
    final seen = <String>{};
    for (final raw in words) {
      final w = turkishToUpper(raw.trim());
      if (w.runes.length == GameConstants.wordLength && seen.add(w)) {
        _words.add(w);
      }
    }
    _set = seen;
  }

  static const String assetPath = 'assets/words/turkish_5letter.txt';
  static const String englishAssetPath = 'assets/words/english_5letter.txt';

  final List<String> _words = [];
  late final Set<String> _set;
  final AppLanguage language;

  static Future<WordRepository> load({AppLanguage language = AppLanguage.turkish}) async {
    final path = language == AppLanguage.english ? englishAssetPath : assetPath;
    final text = await rootBundle.loadString(path);
    return WordRepository(text.split('\n'), language: language);
  }

  int get length => _words.length;
  List<String> get words => List.unmodifiable(_words);

  bool hasWord(String word) => _set.contains(turkishToUpper(word));

  /// Random word (uppercase). Words in [exclude] are avoided when possible.
  String getRandomWord({Random? random, Set<String> exclude = const {}}) {
    final rng = random ?? Random();
    final pool = exclude.isEmpty
        ? _words
        : _words.where((w) => !exclude.contains(w)).toList();
    final source = pool.isEmpty ? _words : pool;
    return source[rng.nextInt(source.length)];
  }

  static int dailySeed(DateTime date) =>
      date.year * 10000 + date.month * 100 + date.day;

  static int daysSinceEpoch(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day)
          .difference(DateTime.utc(GameConstants.dailyEpoch.year,
              GameConstants.dailyEpoch.month, GameConstants.dailyEpoch.day))
          .inDays;

  /// Deterministic LCG shuffle (a=1664525, c=1013904223, modulo 2^32).
  static List<T> lcgShuffle<T>(List<T> input, int seed) {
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

  /// Same word for every user on the same calendar day.
  String getDailyWord(DateTime date) {
    final shuffled = lcgShuffle(_words, dailySeed(date));
    final index = daysSinceEpoch(date) % shuffled.length;
    return shuffled[index < 0 ? index + shuffled.length : index];
  }
}
