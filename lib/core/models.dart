import 'dart:convert';

/// Letter states. Numeric values are what we persist in save files.
enum LetterState {
  correct(0),
  inWord(1),
  wrong(2),
  none(4);

  const LetterState(this.value);
  final int value;

  static LetterState fromValue(int v) =>
      LetterState.values.firstWhere((e) => e.value == v, orElse: () => none);

  /// Priority used by the keyboard: a key never degrades.
  int get rank {
    switch (this) {
      case LetterState.correct:
        return 3;
      case LetterState.inWord:
        return 2;
      case LetterState.wrong:
        return 1;
      case LetterState.none:
        return 0;
    }
  }
}

class LetterResult {
  const LetterResult(this.letter, this.state, this.index);

  final String letter;
  final LetterState state;
  final int index;

  Map<String, dynamic> toJson() =>
      {'letter': letter, 'state': state.value, 'index': index};

  factory LetterResult.fromJson(Map<String, dynamic> j) => LetterResult(
        j['letter'] as String,
        LetterState.fromValue(j['state'] as int),
        j['index'] as int,
      );

  @override
  bool operator ==(Object other) =>
      other is LetterResult &&
      other.letter == letter &&
      other.state == state &&
      other.index == index;

  @override
  int get hashCode => Object.hash(letter, state, index);

  @override
  String toString() => 'LetterResult($letter, ${state.name}, $index)';
}

class KeyState {
  const KeyState(this.letter, this.state);
  final String letter;
  final LetterState state;

  Map<String, dynamic> toJson() => {'letter': letter, 'state': state.value};

  factory KeyState.fromJson(Map<String, dynamic> j) =>
      KeyState(j['letter'] as String, LetterState.fromValue(j['state'] as int));
}

enum AppLanguage { turkish, english }

enum GameMode { classic, daily, wordFever, friends, story, event, secret, cross }

enum GameStatus { playing, won, lost }

enum DailyStatus { completed, lost, hasProgress, unavailable, currentDay, available }

/// Snapshot of a game in progress, saved so the player can resume.
class GameProgress {
  const GameProgress({
    required this.word,
    this.currentScore = 0,
    this.currentPlacements = const [],
    this.totalPlacements = const [],
    this.totalCorrectPlacements = const [],
    this.previousKeyStates = const [],
    this.darts = const [],
    this.usedHints = const [],
    this.wordsGuessed = const [],
    this.boostersUsed = 0,
    this.showContinue = false,
    this.usedContinue = 0,
    this.status = GameStatus.playing,
    this.shareClaimed = false,
  });

  final String word;
  final int currentScore;
  final List<LetterResult> currentPlacements;
  final List<LetterResult> totalPlacements;
  final List<LetterResult> totalCorrectPlacements;
  final List<KeyState> previousKeyStates;
  final List<LetterResult> darts;
  final List<int> usedHints;
  final List<String> wordsGuessed;
  final int boostersUsed;
  final bool showContinue;
  final int usedContinue;
  final GameStatus status;
  final bool shareClaimed;

  Map<String, dynamic> toJson() => {
        'word': word,
        'currentScore': currentScore,
        'currentPlacements': currentPlacements.map((e) => e.toJson()).toList(),
        'totalPlacements': totalPlacements.map((e) => e.toJson()).toList(),
        'totalCorrectPlacements':
            totalCorrectPlacements.map((e) => e.toJson()).toList(),
        'previousKeyStates': previousKeyStates.map((e) => e.toJson()).toList(),
        'darts': darts.map((e) => e.toJson()).toList(),
        'usedHints': usedHints,
        'wordsGuessed': wordsGuessed,
        'boostersUsed': boostersUsed,
        'showContinue': showContinue,
        'usedContinue': usedContinue,
        'status': status.name,
        'shareClaimed': shareClaimed,
      };

  factory GameProgress.fromJson(Map<String, dynamic> j) {
    List<LetterResult> results(String key) => ((j[key] as List?) ?? const [])
        .map((e) => LetterResult.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    return GameProgress(
      word: j['word'] as String,
      currentScore: (j['currentScore'] as int?) ?? 0,
      currentPlacements: results('currentPlacements'),
      totalPlacements: results('totalPlacements'),
      totalCorrectPlacements: results('totalCorrectPlacements'),
      previousKeyStates: ((j['previousKeyStates'] as List?) ?? const [])
          .map((e) => KeyState.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      darts: results('darts'),
      usedHints: ((j['usedHints'] as List?) ?? const []).cast<int>(),
      wordsGuessed: ((j['wordsGuessed'] as List?) ?? const []).cast<String>(),
      boostersUsed: (j['boostersUsed'] as int?) ?? 0,
      showContinue: (j['showContinue'] as bool?) ?? false,
      usedContinue: (j['usedContinue'] as int?) ?? 0,
      status: GameStatus.values.firstWhere(
        (e) => e.name == j['status'],
        orElse: () => GameStatus.playing,
      ),
      shareClaimed: (j['shareClaimed'] as bool?) ?? false,
    );
  }
}

/// Contents of daily/{YYYY-MM-DD}.json.
class DailyData {
  const DailyData({
    required this.date,
    required this.status,
    required this.progress,
  });

  final String date;
  final DailyStatus status;
  final GameProgress progress;

  Map<String, dynamic> toJson() =>
      {'date': date, 'status': status.name, 'progress': progress.toJson()};

  String encode() => jsonEncode(toJson());

  factory DailyData.fromJson(Map<String, dynamic> j) => DailyData(
        date: j['date'] as String,
        status: DailyStatus.values.firstWhere(
          (e) => e.name == j['status'],
          orElse: () => DailyStatus.hasProgress,
        ),
        progress: GameProgress.fromJson(
            Map<String, dynamic>.from(j['progress'] as Map)),
      );

  factory DailyData.decode(String source) =>
      DailyData.fromJson(Map<String, dynamic>.from(jsonDecode(source) as Map));
}

class PlayerStats {
  const PlayerStats({
    this.played = 0,
    this.wins = 0,
    this.currentStreak = 0,
    this.maxStreak = 0,
    this.distribution = const [0, 0, 0, 0, 0, 0],
  });

  final int played;
  final int wins;
  final int currentStreak;
  final int maxStreak;

  /// distribution[i] = wins in i+1 guesses.
  final List<int> distribution;

  int get winPercent => played == 0 ? 0 : ((wins * 100) / played).round();

  PlayerStats recordWin(int guesses) {
    final dist = List<int>.from(distribution);
    dist[(guesses - 1).clamp(0, dist.length - 1)]++;
    final streak = currentStreak + 1;
    return PlayerStats(
      played: played + 1,
      wins: wins + 1,
      currentStreak: streak,
      maxStreak: streak > maxStreak ? streak : maxStreak,
      distribution: dist,
    );
  }

  PlayerStats recordLoss() => PlayerStats(
        played: played + 1,
        wins: wins,
        currentStreak: 0,
        maxStreak: maxStreak,
        distribution: distribution,
      );

  Map<String, dynamic> toJson() => {
        'played': played,
        'wins': wins,
        'currentStreak': currentStreak,
        'maxStreak': maxStreak,
        'distribution': distribution,
      };

  factory PlayerStats.fromJson(Map<String, dynamic> j) => PlayerStats(
        played: (j['played'] as int?) ?? 0,
        wins: (j['wins'] as int?) ?? 0,
        currentStreak: (j['currentStreak'] as int?) ?? 0,
        maxStreak: (j['maxStreak'] as int?) ?? 0,
        distribution: ((j['distribution'] as List?) ?? const [0, 0, 0, 0, 0, 0])
            .cast<int>(),
      );
}

extension GameModeText on GameMode {
  String get title {
    switch (this) {
      case GameMode.classic:
        return 'Klasik';
      case GameMode.daily:
        return 'Günlük Bulmaca';
      case GameMode.wordFever:
        return 'Sözcük Ateşi';
      case GameMode.friends:
        return 'Arkadaşlarla';
      case GameMode.story:
        return 'Hikâye';
      case GameMode.event:
        return 'Etkinlik';
      case GameMode.secret:
        return 'Gizli Kelime';
      case GameMode.cross:
        return 'Çapraz';
    }
  }
}
