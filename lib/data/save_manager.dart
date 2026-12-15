import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/models.dart';

String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Persistence: SharedPreferences for settings, coins and stats; one JSON
/// file per day under `<app dir>/daily/{YYYY-MM-DD}.json` for daily puzzles.
/// When no file system is available the daily data falls back to preferences.
class SaveManager {
  SaveManager(this._prefs, {Directory? dailyDirectory})
      : _dailyDir = dailyDirectory;

  final SharedPreferences _prefs;
  final Directory? _dailyDir;

  static Future<SaveManager> create() async {
    final prefs = await SharedPreferences.getInstance();
    Directory? dir;
    try {
      final base = await getApplicationDocumentsDirectory();
      dir = Directory('${base.path}/daily');
      await dir.create(recursive: true);
    } catch (_) {
      dir = null;
    }
    return SaveManager(prefs, dailyDirectory: dir);
  }

  // Settings
  bool get hardMode => _prefs.getBool('hardMode') ?? false;
  Future<void> setHardMode(bool v) => _prefs.setBool('hardMode', v);

  bool get darkMode => _prefs.getBool('darkMode') ?? true;
  Future<void> setDarkMode(bool v) => _prefs.setBool('darkMode', v);

  bool get colorBlind => _prefs.getBool('colorBlind') ?? false;
  Future<void> setColorBlind(bool v) => _prefs.setBool('colorBlind', v);

  AppLanguage get language {
    final s = _prefs.getString('language') ?? 'turkish';
    return s == 'english' ? AppLanguage.english : AppLanguage.turkish;
  }
  Future<void> setLanguage(AppLanguage v) =>
      _prefs.setString('language', v == AppLanguage.english ? 'english' : 'turkish');

  bool get haptics => _prefs.getBool('haptics') ?? true;
  Future<void> setHaptics(bool v) => _prefs.setBool('haptics', v);

  bool get onboarded => _prefs.getBool('onboarded') ?? false;
  Future<void> setOnboarded(bool v) => _prefs.setBool('onboarded', v);

  // Story: highest unlocked level (0-based) and retries on that level.
  int get storyProgress => _prefs.getInt('storyProgress') ?? 0;
  Future<void> setStoryProgress(int v) => _prefs.setInt('storyProgress', v);
  int get storyRetry => _prefs.getInt('storyRetry') ?? 0;
  Future<void> setStoryRetry(int v) => _prefs.setInt('storyRetry', v);

  /// Keyed puzzle records for events and the secret word
  /// (e.g. `event_yilbasi-2026_12`, `secret_2026-12-13`).
  DailyData? loadRecord(String key) {
    final s = _prefs.getString('rec_$key');
    if (s == null) return null;
    try {
      return DailyData.decode(s);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveRecord(String key, DailyData data) =>
      _prefs.setString('rec_$key', data.encode());

  // Coins
  int? get coins => _prefs.getInt('coins');
  Future<void> setCoins(int v) => _prefs.setInt('coins', v);

  String get earnedDate => _prefs.getString('earnedDate') ?? '';
  int get earnedToday => _prefs.getInt('earnedToday') ?? 0;
  Future<void> setEarned(String date, int amount) async {
    await _prefs.setString('earnedDate', date);
    await _prefs.setInt('earnedToday', amount);
  }

  String get lastRewardDate => _prefs.getString('lastRewardDate') ?? '';
  Future<void> setLastRewardDate(String v) =>
      _prefs.setString('lastRewardDate', v);

  // Stats
  PlayerStats loadStats() {
    final s = _prefs.getString('stats');
    if (s == null) return const PlayerStats();
    try {
      return PlayerStats.fromJson(
          Map<String, dynamic>.from(jsonDecode(s) as Map));
    } catch (_) {
      return const PlayerStats();
    }
  }

  Future<void> saveStats(PlayerStats s) =>
      _prefs.setString('stats', jsonEncode(s.toJson()));

  // Unlocked modes
  Set<String> get unlockedModes =>
      (_prefs.getStringList('unlockedModes') ?? const []).toSet();
  Future<void> setUnlockedModes(Set<String> v) =>
      _prefs.setStringList('unlockedModes', v.toList());

  // Classic progress & word history
  GameProgress? loadClassicProgress() {
    final s = _prefs.getString('classicProgress');
    if (s == null) return null;
    try {
      return GameProgress.fromJson(
          Map<String, dynamic>.from(jsonDecode(s) as Map));
    } catch (_) {
      return null;
    }
  }

  Future<void> saveClassicProgress(GameProgress? p) async {
    if (p == null) {
      await _prefs.remove('classicProgress');
    } else {
      await _prefs.setString('classicProgress', jsonEncode(p.toJson()));
    }
  }

  List<String> get playedWords => _prefs.getStringList('playedWords') ?? [];
  Future<void> setPlayedWords(List<String> v) =>
      _prefs.setStringList('playedWords', v);

  // Daily
  File? _dailyFile(String key) =>
      _dailyDir == null ? null : File('${_dailyDir.path}/$key.json');

  Future<DailyData?> loadDaily(DateTime date) async {
    final key = dateKey(date);
    try {
      final file = _dailyFile(key);
      String? source;
      if (file != null && await file.exists()) {
        source = await file.readAsString();
      } else {
        source = _prefs.getString('daily_$key');
      }
      return source == null ? null : DailyData.decode(source);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveDaily(DailyData data) async {
    final file = _dailyFile(data.date);
    if (file != null) {
      try {
        await file.writeAsString(data.encode(), flush: true);
        return;
      } catch (_) {
        // fall through to preferences
      }
    }
    await _prefs.setString('daily_${data.date}', data.encode());
  }

  /// Status of each day of [year]/[month] that has saved data, keyed by day.
  Future<Map<int, DailyStatus>> loadMonth(int year, int month) async {
    final result = <int, DailyStatus>{};
    final days = DateTime(year, month + 1, 0).day;
    for (var d = 1; d <= days; d++) {
      final data = await loadDaily(DateTime(year, month, d));
      if (data != null) result[d] = data.status;
    }
    return result;
  }
}
