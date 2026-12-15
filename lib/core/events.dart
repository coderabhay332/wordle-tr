import 'models.dart';
import 'seeded.dart';

/// A limited-time calendar: one door (word) per day between [start] and [end].
class SeasonalEvent {
  const SeasonalEvent({
    required this.id,
    required this.emoji,
    required this.nameTr,
    required this.nameEn,
    required this.blurbTr,
    required this.blurbEn,
    required this.start,
    required this.end,
    required this.color,
  });

  final String id;
  final String emoji;
  final String nameTr;
  final String nameEn;
  final String blurbTr;
  final String blurbEn;
  final DateTime start;

  /// Inclusive.
  final DateTime end;
  final int color;

  String name(AppLanguage l) => l == AppLanguage.english ? nameEn : nameTr;
  String blurb(AppLanguage l) => l == AppLanguage.english ? blurbEn : blurbTr;

  int get days => calendarDaysBetween(start, end) + 1;

  DateTime dayDate(int index) =>
      DateTime(start.year, start.month, start.day + index);

  /// Index of [date] inside the event, or -1 when outside.
  int dayIndexOf(DateTime date) {
    final i = calendarDaysBetween(start, date);
    return (i < 0 || i >= days) ? -1 : i;
  }

  bool isActiveOn(DateTime date) => dayIndexOf(date) != -1;

  /// Doors open up to and including today.
  bool isDoorOpen(int index, DateTime today) =>
      index >= 0 && index < days && !dayDate(index).isAfter(_day(today));

  String saveKey(int index) => '${id}_$index';
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// Calendar of events. Religious dates move every year: confirm Ramazan
/// with Diyanet's official calendar before each release.
final List<SeasonalEvent> seasonalEvents = [
  SeasonalEvent(
    id: 'yilbasi-2026',
    emoji: '🎄',
    nameTr: 'Yılbaşı Geri Sayımı',
    nameEn: 'New Year Countdown',
    blurbTr: 'Her gün bir kapı açılıyor. 31 Aralık’a kadar hepsini topla.',
    blurbEn: 'A new door opens every day. Collect them all by Dec 31.',
    start: DateTime(2026, 12, 1),
    end: DateTime(2026, 12, 31),
    color: 0xFFD8434B,
  ),
  SeasonalEvent(
    id: 'ramazan-2027',
    emoji: '🌙',
    nameTr: 'Ramazan Bulmacası',
    nameEn: 'Ramadan Puzzles',
    blurbTr: 'İftardan sonra bir kelime. Bayrama kadar her akşam.',
    blurbEn: 'One word after iftar, every evening until Eid.',
    start: DateTime(2027, 2, 8),
    end: DateTime(2027, 3, 9),
    color: 0xFF3A6FB0,
  ),
  SeasonalEvent(
    id: '23nisan-2027',
    emoji: '🎈',
    nameTr: '23 Nisan Şenliği',
    nameEn: 'Children’s Day Festival',
    blurbTr: 'Bir hafta boyunca neşeli kelimeler.',
    blurbEn: 'A week of cheerful words.',
    start: DateTime(2027, 4, 17),
    end: DateTime(2027, 4, 23),
    color: 0xFFE89B2E,
  ),
  SeasonalEvent(
    id: 'yilbasi-2027',
    emoji: '🎄',
    nameTr: 'Yılbaşı Geri Sayımı',
    nameEn: 'New Year Countdown',
    blurbTr: 'Her gün bir kapı açılıyor. 31 Aralık’a kadar hepsini topla.',
    blurbEn: 'A new door opens every day. Collect them all by Dec 31.',
    start: DateTime(2027, 12, 1),
    end: DateTime(2027, 12, 31),
    color: 0xFFD8434B,
  ),
];

SeasonalEvent? activeEvent(DateTime now, [List<SeasonalEvent>? events]) {
  for (final e in events ?? seasonalEvents) {
    if (e.isActiveOn(now)) return e;
  }
  return null;
}

SeasonalEvent? nextEvent(DateTime now, [List<SeasonalEvent>? events]) {
  SeasonalEvent? best;
  for (final e in events ?? seasonalEvents) {
    if (e.start.isAfter(_day(now)) &&
        (best == null || e.start.isBefore(best.start))) {
      best = e;
    }
  }
  return best;
}

String eventWord(List<String> words, SeasonalEvent event, int dayIndex) =>
    deckWord(words, 'event-${event.id}', dayIndex);

/// Extra coins on top of the normal win reward for opening a door.
const int eventDoorBonus = 100;

// ---- Secret word -------------------------------------------------------------

/// One secret word per day: fewer guesses, no boosters, bigger reward.
const int secretMaxAttempts = 4;
const int secretReward = 300;

String secretWord(List<String> words, DateTime date, DateTime epoch) =>
    deckWord(words, 'secret-v1', calendarDaysBetween(epoch, date));
