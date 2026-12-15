import 'models.dart';
import 'seeded.dart';

/// One stop on the journey across Türkiye.
class StoryChapter {
  const StoryChapter({
    required this.id,
    required this.emoji,
    required this.nameTr,
    required this.nameEn,
    required this.taglineTr,
    required this.taglineEn,
    required this.color,
    this.levels = 6,
  });

  final String id;
  final String emoji;
  final String nameTr;
  final String nameEn;
  final String taglineTr;
  final String taglineEn;

  /// ARGB accent used by the map for this chapter.
  final int color;
  final int levels;

  String name(AppLanguage l) => l == AppLanguage.english ? nameEn : nameTr;
  String tagline(AppLanguage l) =>
      l == AppLanguage.english ? taglineEn : taglineTr;
}

/// The route: west to east, ending in the capital.
const List<StoryChapter> storyChapters = [
  StoryChapter(
    id: 'istanbul',
    emoji: '🕌',
    nameTr: 'İstanbul',
    nameEn: 'Istanbul',
    taglineTr: 'Boğaz’da ilk çayını iç, ilk kelimeni bul.',
    taglineEn: 'First tea on the Bosphorus, first word.',
    color: 0xFFE0565B,
  ),
  StoryChapter(
    id: 'izmir',
    emoji: '🌊',
    nameTr: 'İzmir',
    nameEn: 'Izmir',
    taglineTr: 'Kordon’da gün batımı seni bekliyor.',
    taglineEn: 'Sunset on the Kordon is waiting.',
    color: 0xFF3B82C4,
  ),
  StoryChapter(
    id: 'antalya',
    emoji: '☀️',
    nameTr: 'Antalya',
    nameEn: 'Antalya',
    taglineTr: 'Turkuaz koylar, sıcak harfler.',
    taglineEn: 'Turquoise bays, warm letters.',
    color: 0xFFF29E38,
  ),
  StoryChapter(
    id: 'kapadokya',
    emoji: '🎈',
    nameTr: 'Kapadokya',
    nameEn: 'Cappadocia',
    taglineTr: 'Balonlar havalanmadan çöz.',
    taglineEn: 'Solve it before the balloons take off.',
    color: 0xFFC9774B,
  ),
  StoryChapter(
    id: 'trabzon',
    emoji: '🌲',
    nameTr: 'Trabzon',
    nameEn: 'Trabzon',
    taglineTr: 'Yaylada sis var, kelimeler saklı.',
    taglineEn: 'Mist on the plateau hides the words.',
    color: 0xFF3E9B6A,
  ),
  StoryChapter(
    id: 'mardin',
    emoji: '🏛️',
    nameTr: 'Mardin',
    nameEn: 'Mardin',
    taglineTr: 'Taş sokaklarda her harf bir iz.',
    taglineEn: 'Every letter leaves a mark on stone streets.',
    color: 0xFFB08A5A,
  ),
  StoryChapter(
    id: 'ankara',
    emoji: '🏙️',
    nameTr: 'Ankara',
    nameEn: 'Ankara',
    taglineTr: 'Yolculuğun son durağı: başkent.',
    taglineEn: 'Last stop of the journey: the capital.',
    color: 0xFF7A63C9,
    levels: 8,
  ),
];

int get storyTotalLevels =>
    storyChapters.fold(0, (sum, c) => sum + c.levels);

/// Where a global level number sits on the map.
class StoryPosition {
  const StoryPosition(this.chapterIndex, this.levelInChapter);
  final int chapterIndex;
  final int levelInChapter;

  StoryChapter get chapter => storyChapters[chapterIndex];
  bool get isChapterFinale => levelInChapter == chapter.levels - 1;
}

StoryPosition storyPosition(int globalLevel) {
  var remaining = globalLevel.clamp(0, storyTotalLevels - 1);
  for (var i = 0; i < storyChapters.length; i++) {
    final n = storyChapters[i].levels;
    if (remaining < n) return StoryPosition(i, remaining);
    remaining -= n;
  }
  final last = storyChapters.length - 1;
  return StoryPosition(last, storyChapters[last].levels - 1);
}

/// First global level of [chapterIndex].
int chapterStart(int chapterIndex) {
  var start = 0;
  for (var i = 0; i < chapterIndex; i++) {
    start += storyChapters[i].levels;
  }
  return start;
}

/// Word for a level. [retry] moves to a fresh word after a loss, so the
/// player never replays an answer they have already been shown.
String storyWord(List<String> words, int globalLevel, {int retry = 0}) =>
    deckWord(words, 'story-v1', globalLevel + retry * storyTotalLevels);

/// Extra coins for closing out a city.
const int storyChapterBonus = 250;
