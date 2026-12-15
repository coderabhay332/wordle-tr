import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../core/crossword.dart';
import '../core/events.dart';
import '../core/story.dart';
import '../core/models.dart';
import '../core/turkish_utils.dart';
import '../core/strings.dart';
import '../core/word_checker.dart';
import '../data/save_manager.dart';
import '../data/word_repository.dart';

enum BoosterResult { done, notEnoughCoins, unavailable }

/// Moments that deserve a physical response. The UI layer maps these to
/// platform haptics; tests leave [GameState.onHaptic] null.
enum HapticEvent { reveal, invalid, win, lose }

/// Main provider: settings, coins, stats and the board of the current game.
class GameState extends ChangeNotifier {
  GameState({
    required this.repo,
    required this.save,
    DateTime Function()? clock,
    Random? random,
  })  : _now = clock ?? DateTime.now,
        _random = random ?? Random();

  WordRepository repo;
  final SaveManager save;
  final DateTime Function() _now;
  final Random _random;

  /// Set by main.dart to the platform haptics bridge.
  void Function(HapticEvent event)? onHaptic;

  // ---- Persistent player data -------------------------------------------
  bool hardMode = false;
  bool darkMode = true;
  bool colorBlind = false;
  AppLanguage language = AppLanguage.turkish;
  int coins = GameConstants.startingCoins;
  PlayerStats stats = const PlayerStats();
  Set<String> _unlocked = {};
  String _earnedDate = '';
  int _earnedToday = 0;
  bool haptics = true;
  bool onboarded = false;
  int storyProgress = 0;
  int _storyRetry = 0;

  /// Incremented whenever daily data changes so calendars can reload.
  int dailyRevision = 0;

  // ---- Current game -------------------------------------------------------
  GameMode mode = GameMode.classic;
  GameStatus status = GameStatus.playing;
  String answer = '';
  DateTime? dailyDate;
  final List<String> guesses = [];
  final List<List<LetterResult>> results = [];
  List<String?> slots = List.filled(GameConstants.wordLength, null);
  final Set<int> hints = {};
  final List<LetterResult> darts = [];
  final Map<String, LetterState> keyStates = {};

  bool revealing = false;
  int shakeSeq = 0;
  int danceSeq = 0;
  int danceRow = -1;
  bool overlayVisible = false;
  int boostersUsed = 0;
  int coinsEarned = 0;
  bool shareClaimed = false;
  int feverRemaining = GameConstants.feverSeconds;

  // Mode-specific context for the current game.
  int storyLevel = 0;
  bool storyFirstClear = false;
  int bonusEarned = 0;
  SeasonalEvent? event;
  int eventDay = -1;
  CrossPuzzle? crossPuzzle;
  int crossIndex = 0;

  Timer? _overlayTimer;
  Timer? _feverTimer;
  final StreamController<String> _messages = StreamController.broadcast();
  bool _disposed = false;

  Stream<String> get messages => _messages.stream;

  bool get isPlaying => status == GameStatus.playing;
  bool get isFinished => !isPlaying;
  bool get canAct => isPlaying && !revealing && answer.isNotEmpty;
  bool get hasActiveGame => answer.isNotEmpty;
  int get maxAttempts =>
      mode == GameMode.secret ? secretMaxAttempts : GameConstants.maxAttempts;
  bool get boostersAllowed => mode != GameMode.secret;
  bool get storyFinished => storyProgress >= storyTotalLevels;

  /// True between two words of a crossword chain (no results panel then).
  bool get crossAdvancing =>
      mode == GameMode.cross &&
      status == GameStatus.won &&
      crossPuzzle != null &&
      crossIndex < crossPuzzle!.words.length - 1;
  int get wordLength => GameConstants.wordLength;
  int get currentRow => guesses.length;

  // ---- Init & settings ----------------------------------------------------
  Future<void> init() async {
    hardMode = save.hardMode;
    darkMode = save.darkMode;
    colorBlind = save.colorBlind;
    language = save.language;
    final savedCoins = save.coins;
    if (savedCoins == null) {
      await save.setCoins(coins);
    } else {
      coins = savedCoins;
    }
    stats = save.loadStats();
    _unlocked = save.unlockedModes;
    _earnedDate = save.earnedDate;
    _earnedToday = save.earnedToday;
    haptics = save.haptics;
    onboarded = save.onboarded;
    storyProgress = save.storyProgress;
    _storyRetry = save.storyRetry;
    notifyListeners();
  }

  Future<void> setHardMode(bool v) async {
    hardMode = v;
    notifyListeners();
    await save.setHardMode(v);
  }

  Future<void> setDarkMode(bool v) async {
    darkMode = v;
    notifyListeners();
    await save.setDarkMode(v);
  }

  Future<void> setColorBlind(bool v) async {
    colorBlind = v;
    notifyListeners();
    await save.setColorBlind(v);
  }

  Future<void> setHaptics(bool v) async {
    haptics = v;
    notifyListeners();
    await save.setHaptics(v);
  }

  Future<void> completeOnboarding() async {
    onboarded = true;
    notifyListeners();
    await save.setOnboarded(true);
  }

  void _buzz(HapticEvent e) {
    if (haptics) onHaptic?.call(e);
  }

  Future<void> setLanguage(AppLanguage v) async {
    if (v == language) return;
    language = v;
    await save.setLanguage(v);
    // Reload the word repository for the new language, then start a fresh game.
    repo = await WordRepository.load(language: v);
    _resetBoard(GameMode.classic, repo.getRandomWord(random: _random));
    notifyListeners();
  }

  void _toast(String message) {
    if (!_messages.isClosed) _messages.add(message);
  }

  /// Shows a message in the game toast layer.
  void showMessage(String message) => _toast(message);

  // ---- Coins ----------------------------------------------------------------
  int get earnedToday {
    _rollEarnedDay();
    return _earnedToday;
  }

  void _rollEarnedDay() {
    final today = dateKey(_now());
    if (_earnedDate != today) {
      _earnedDate = today;
      _earnedToday = 0;
    }
  }

  /// Adds coins. Gameplay rewards are limited by the daily cap; purchases
  /// and server rewards use `capped: false`. Returns the amount granted.
  int addCoins(int amount, {bool capped = true}) {
    if (amount <= 0) return 0;
    _rollEarnedDay();
    var granted = amount;
    if (capped) {
      granted = min(amount, max(0, GameConstants.dailyCoinCap - _earnedToday));
      _earnedToday += granted;
    }
    if (granted > 0) {
      coins += granted;
      save.setCoins(coins);
      save.setEarned(_earnedDate, _earnedToday);
      notifyListeners();
    }
    return granted;
  }

  bool spendCoins(int amount) {
    if (coins < amount) return false;
    coins -= amount;
    save.setCoins(coins);
    notifyListeners();
    return true;
  }

  // ---- Mode unlocking -------------------------------------------------------
  static const Set<GameMode> lockedModes = {GameMode.friends, GameMode.secret};

  bool isUnlocked(GameMode m) =>
      !lockedModes.contains(m) || _unlocked.contains(m.name);

  bool unlockMode(GameMode m) {
    if (isUnlocked(m)) return true;
    if (!spendCoins(GameConstants.modeUnlockCost)) return false;
    _unlocked.add(m.name);
    save.setUnlockedModes(_unlocked);
    notifyListeners();
    return true;
  }

  // ---- Starting games ---------------------------------------------------------
  void _resetBoard(GameMode newMode, String word, {DateTime? date}) {
    _overlayTimer?.cancel();
    _stopFever();
    mode = newMode;
    answer = word;
    dailyDate = date;
    status = GameStatus.playing;
    guesses.clear();
    results.clear();
    hints.clear();
    darts.clear();
    keyStates.clear();
    slots = List.filled(wordLength, null);
    revealing = false;
    overlayVisible = false;
    boostersUsed = 0;
    coinsEarned = 0;
    shareClaimed = false;
    danceRow = -1;
    feverRemaining = GameConstants.feverSeconds;
    bonusEarned = 0;
    storyFirstClear = false;
    if (newMode != GameMode.cross) {
      crossPuzzle = null;
      crossIndex = 0;
    }
    if (newMode != GameMode.event) {
      event = null;
      eventDay = -1;
    }
  }

  void _resetSlots() {
    slots = List.generate(wordLength, (i) => hints.contains(i) ? answer[i] : null);
  }

  void _restore(GameProgress p) {
    for (final g in p.wordsGuessed) {
      guesses.add(g);
      results.add(checkWord(g, answer));
    }
    hints.addAll(p.usedHints);
    darts.addAll(p.darts);
    boostersUsed = p.boostersUsed;
    coinsEarned = p.currentScore;
    shareClaimed = p.shareClaimed;
    for (final row in results) {
      for (final r in row) {
        _upgradeKey(r.letter, r.state);
      }
    }
    if (results.isNotEmpty && isAllCorrect(results.last)) {
      status = GameStatus.won;
    } else if (guesses.length >= maxAttempts) {
      status = GameStatus.lost;
    } else {
      status = GameStatus.playing;
    }
    _resetSlots();
    overlayVisible = isFinished;
  }

  Set<String> _recentWords() {
    final played = save.playedWords;
    final keep = max(0, repo.length ~/ 2);
    return played.skip(max(0, played.length - keep)).toSet();
  }

  String _pickWord() {
    final word = repo.getRandomWord(random: _random, exclude: _recentWords());
    final played = [...save.playedWords, word];
    save.setPlayedWords(
        played.length > 1000 ? played.sublist(played.length - 1000) : played);
    return word;
  }

  /// Starts (or resumes) a classic game. [forceNew] discards saved progress.
  Future<void> startClassic({bool forceNew = false}) async {
    final saved = forceNew ? null : save.loadClassicProgress();
    if (saved != null && repo.hasWord(saved.word)) {
      _resetBoard(GameMode.classic, saved.word);
      _restore(saved);
      if (isFinished) {
        _resetBoard(GameMode.classic, _pickWord());
        await save.saveClassicProgress(_buildProgress());
      }
    } else {
      _resetBoard(GameMode.classic, _pickWord());
      await save.saveClassicProgress(_buildProgress());
    }
    notifyListeners();
  }

  Future<void> startFever() async {
    _resetBoard(GameMode.wordFever, _pickWord());
    _startFeverTimer();
    notifyListeners();
  }

  /// Plays a custom word chosen by a friend. Returns false for invalid words.
  bool startFriends(String word) {
    final upper = turkishToUpper(word.trim());
    if (!repo.hasWord(upper)) return false;
    _resetBoard(GameMode.friends, upper);
    notifyListeners();
    return true;
  }

  /// Starts the daily puzzle of [date]. Returns false for future days.
  Future<bool> startDaily(DateTime date) async {
    final day = DateTime(date.year, date.month, date.day);
    final today = _now();
    final todayDay = DateTime(today.year, today.month, today.day);
    if (day.isAfter(todayDay) || day.isBefore(GameConstants.dailyEpoch)) {
      return false;
    }
    final data = await save.loadDaily(day);
    final word = data?.progress.word ?? repo.getDailyWord(day);
    _resetBoard(GameMode.daily, word, date: day);
    if (data != null) _restore(data.progress);
    notifyListeners();
    return true;
  }

  // ---- Story ------------------------------------------------------------------
  /// Plays [level] (0-based). Only levels up to [storyProgress] are open.
  bool startStory(int level) {
    if (level < 0 || level > storyProgress || level >= storyTotalLevels) {
      return false;
    }
    final retry = level == storyProgress ? _storyRetry : 0;
    _resetBoard(GameMode.story, storyWord(repo.words, level, retry: retry));
    storyLevel = level;
    notifyListeners();
    return true;
  }

  // ---- Events -----------------------------------------------------------------
  String _eventKey(SeasonalEvent e, int day) => 'event_${e.saveKey(day)}';

  DailyStatus? eventDayStatus(SeasonalEvent e, int day) =>
      save.loadRecord(_eventKey(e, day))?.status;

  bool startEvent(SeasonalEvent e, int day) {
    if (!e.isDoorOpen(day, _now())) return false;
    final record = save.loadRecord(_eventKey(e, day));
    _resetBoard(GameMode.event, record?.progress.word ?? eventWord(repo.words, e, day));
    event = e;
    eventDay = day;
    if (record != null) _restore(record.progress);
    notifyListeners();
    return true;
  }

  // ---- Secret word --------------------------------------------------------------
  String get _secretKey => 'secret_${dateKey(_now())}';

  DailyStatus? get secretStatusToday => save.loadRecord(_secretKey)?.status;

  bool startSecret() {
    if (!isUnlocked(GameMode.secret)) return false;
    final record = save.loadRecord(_secretKey);
    _resetBoard(GameMode.secret,
        record?.progress.word ?? secretWord(repo.words, _now(), GameConstants.dailyEpoch));
    if (record != null) _restore(record.progress);
    notifyListeners();
    return true;
  }

  // ---- Crossword ----------------------------------------------------------------
  bool startCross() {
    final puzzle = buildCrossPuzzle(repo.words, _random);
    if (puzzle == null) return false;
    crossPuzzle = puzzle;
    crossIndex = 0;
    _startCrossWord();
    notifyListeners();
    return true;
  }

  void _startCrossWord() {
    final puzzle = crossPuzzle!;
    final placement = puzzle.words[crossIndex];
    _resetBoard(GameMode.cross, placement.word);
    final given = placement.givenIndex;
    if (given != null) {
      hints.add(given);
      _resetSlots();
    }
  }

  /// Called when the player leaves the game screen.
  void leaveGame() {
    if (revealing) completeReveal();
    _overlayTimer?.cancel();
    _stopFever();
    overlayVisible = false;
    notifyListeners();
  }

  // ---- Input -----------------------------------------------------------------
  String letterAt(int row, int col) {
    if (row < guesses.length) return guesses[row][col];
    if (row == guesses.length && isPlaying) return slots[col] ?? '';
    return '';
  }

  LetterState? stateAt(int row, int col) =>
      row < results.length ? results[row][col].state : null;

  bool isHintAt(int row, int col) =>
      row == guesses.length && isPlaying && hints.contains(col);

  LetterState? dartAt(int row, int col) {
    if (row != guesses.length || !isPlaying) return null;
    final letter = slots[col];
    if (letter == null) return null;
    for (final d in darts) {
      if (d.index == col && d.letter == letter) return d.state;
    }
    return null;
  }

  void typeLetter(String letter) {
    if (!canAct) return;
    final upper = language == AppLanguage.english
        ? letter.toUpperCase()
        : turkishToUpper(letter);
    if (!isValidKeyboardLetter(upper, english: language == AppLanguage.english)) return;
    final at = slots.indexOf(null);
    if (at == -1) return;
    slots[at] = upper;
    notifyListeners();
  }

  void backspace() {
    if (!canAct) return;
    for (var i = wordLength - 1; i >= 0; i--) {
      if (slots[i] != null && !hints.contains(i)) {
        slots[i] = null;
        notifyListeners();
        return;
      }
    }
  }

  void _invalid(String message) {
    shakeSeq++;
    _buzz(HapticEvent.invalid);
    _toast(message);
    notifyListeners();
  }

  void submitGuess() {
    if (!canAct) return;
    if (slots.contains(null)) {
      _invalid(S.of(language).toastNotEnoughLetters);
      return;
    }
    final guess = slots.join();
    if (!repo.hasWord(guess)) {
      _invalid(S.of(language).toastWordNotFound);
      return;
    }
    if (hardMode) {
      final violation = hardModeViolation(results, guess, language);
      if (violation != null) {
        _invalid(violation);
        return;
      }
    }
    guesses.add(guess);
    results.add(checkWord(guess, answer));
    revealing = true;
    _resetSlots();
    _persist();
    notifyListeners();
  }

  void _upgradeKey(String letter, LetterState state) {
    final old = keyStates[letter];
    if (old == null || state.rank > old.rank) keyStates[letter] = state;
  }

  /// Called by the last tile of a row once its flip animation is finished.
  void completeReveal() {
    if (!revealing) return;
    revealing = false;
    final row = results.last;
    for (final r in row) {
      _upgradeKey(r.letter, r.state);
    }
    if (isAllCorrect(row)) {
      status = GameStatus.won;
    } else if (guesses.length >= maxAttempts) {
      status = GameStatus.lost;
    }
    if (isFinished) {
      _finish();
    } else {
      _buzz(HapticEvent.reveal);
      _persist();
    }
    notifyListeners();
  }

  void _finish() {
    _stopFever();
    final won = status == GameStatus.won;
    _buzz(won ? HapticEvent.win : HapticEvent.lose);

    // Crossword: a solved word that isn't the last one leads to the next.
    final puzzle = crossPuzzle;
    if (mode == GameMode.cross &&
        won &&
        puzzle != null &&
        crossIndex < puzzle.words.length - 1) {
      danceRow = guesses.length - 1;
      danceSeq++;
      _overlayTimer?.cancel();
      _overlayTimer = Timer(
          AppDurations.danceTotal(wordLength) + AppDurations.panelFade, () {
        if (_disposed) return;
        crossIndex++;
        _startCrossWord();
        _toast(S.of(language).crossNextWord);
        notifyListeners();
      });
      return;
    }

    final counted = mode != GameMode.friends && mode != GameMode.cross;
    var delay = AppDurations.panelDelay;
    if (won) {
      if (counted) stats = stats.recordWin(guesses.length);
      coinsEarned = _winCoins();
      danceRow = guesses.length - 1;
      danceSeq++;
      delay += AppDurations.danceTotal(wordLength);
    } else {
      if (counted) stats = stats.recordLoss();
      if (mode == GameMode.story && storyLevel == storyProgress) {
        _storyRetry++;
        save.setStoryRetry(_storyRetry);
      }
    }
    if (counted) save.saveStats(stats);
    _persist();
    _overlayTimer?.cancel();
    _overlayTimer = Timer(delay, () {
      if (_disposed) return;
      overlayVisible = true;
      notifyListeners();
    });
  }

  /// Coins for a win, including mode bonuses. Also advances story progress.
  int _winCoins() {
    switch (mode) {
      case GameMode.friends:
        return 0;
      case GameMode.secret:
        return addCoins(secretReward);
      case GameMode.cross:
        return addCoins(crossCompleteBonus);
      case GameMode.event:
        bonusEarned = eventDoorBonus;
        return addCoins(GameConstants.winReward(guesses.length) + eventDoorBonus);
      case GameMode.story:
        if (storyLevel != storyProgress) {
          return addCoins(GameConstants.minWinReward);
        }
        storyFirstClear = true;
        storyProgress++;
        _storyRetry = 0;
        save.setStoryProgress(storyProgress);
        save.setStoryRetry(0);
        var amount = GameConstants.winReward(guesses.length);
        if (storyPosition(storyLevel).isChapterFinale) {
          bonusEarned = storyChapterBonus;
          amount += storyChapterBonus;
          _toast(S.of(language).chapterBonus(storyChapterBonus));
        }
        return addCoins(amount);
      case GameMode.classic:
      case GameMode.daily:
      case GameMode.wordFever:
        return addCoins(GameConstants.winReward(guesses.length));
    }
  }

  void showOverlay() {
    overlayVisible = true;
    notifyListeners();
  }

  void hideOverlay() {
    overlayVisible = false;
    notifyListeners();
  }

  // ---- Boosters ---------------------------------------------------------------
  bool get canSkip => mode == GameMode.classic || mode == GameMode.wordFever;

  BoosterResult useHint() {
    if (!canAct || !boostersAllowed) return BoosterResult.unavailable;
    final known = <int>{
      for (final row in results)
        for (final r in row)
          if (r.state == LetterState.correct) r.index,
    };
    final candidates = [
      for (var i = 0; i < wordLength; i++)
        if (!hints.contains(i) && !known.contains(i)) i,
    ];
    if (candidates.isEmpty) {
      _toast(S.of(language).toastNoHintsLeft);
      return BoosterResult.unavailable;
    }
    if (coins < GameConstants.hintCost) return BoosterResult.notEnoughCoins;
    spendCoins(GameConstants.hintCost);
    final i = candidates[_random.nextInt(candidates.length)];
    hints.add(i);
    slots[i] = answer[i];
    boostersUsed++;
    _toast(S.of(language).hintReveal(i, answer[i]));
    _persist();
    notifyListeners();
    return BoosterResult.done;
  }

  BoosterResult useDart() {
    if (!canAct || !boostersAllowed) return BoosterResult.unavailable;
    final typed = [
      for (var i = 0; i < wordLength; i++)
        if (slots[i] != null && !hints.contains(i)) i,
    ];
    if (typed.isEmpty) {
      _toast(S.of(language).toastNoDartTarget);
      return BoosterResult.unavailable;
    }
    final fresh = typed
        .where((i) => !darts.any((d) => d.index == i && d.letter == slots[i]))
        .toList();
    if (fresh.isEmpty) {
      _toast(S.of(language).toastDartUsed);
      return BoosterResult.unavailable;
    }
    if (coins < GameConstants.dartCost) return BoosterResult.notEnoughCoins;
    spendCoins(GameConstants.dartCost);
    final i = fresh[_random.nextInt(fresh.length)];
    final letter = slots[i]!;
    final LetterState state;
    final String toastText;
    if (answer[i] == letter) {
      state = LetterState.correct;
      toastText = S.of(language).dartRevealCorrect(i, letter);
    } else if (answer.contains(letter)) {
      state = LetterState.inWord;
      toastText = S.of(language).dartRevealInWord(i, letter);
    } else {
      state = LetterState.wrong;
      toastText = S.of(language).dartRevealWrong(i, letter);
    }
    darts.add(LetterResult(letter, state, i));
    boostersUsed++;
    _toast(toastText);
    _persist();
    notifyListeners();
    return BoosterResult.done;
  }

  /// Skips the current word (classic and Word Fever only). Stats stay untouched.
  Future<BoosterResult> skipWord() async {
    if (!canAct || !canSkip) return BoosterResult.unavailable;
    if (coins < GameConstants.skipCost) return BoosterResult.notEnoughCoins;
    spendCoins(GameConstants.skipCost);
    final skipped = answer;
    final skipMode = mode;
    if (skipMode == GameMode.classic) {
      await startClassic(forceNew: true);
    } else {
      await startFever();
    }
    boostersUsed = 1;
    _toast(S.of(language).wordSkipped(skipped));
    return BoosterResult.done;
  }

  // ---- Sharing ------------------------------------------------------------------
  String shareText() {
    final won = status == GameStatus.won;
    final attempts = won ? '${guesses.length}' : 'X';
    String emoji(LetterState s) {
      if (s == LetterState.correct) return colorBlind ? '🟧' : '🟩';
      if (s == LetterState.inWord) return colorBlind ? '🟦' : '🟨';
      return '⬜';
    }

    final lines = [
      for (final row in results) row.map((r) => emoji(r.state)).join(),
    ];
    final app = S.of(language).appTitle;
    final tag = '$app · ${S.of(language).modeTitle(mode)}';
    final hashtag = '#${app.replaceAll(' ', '')}';
    return '$tag $attempts/$maxAttempts\n\n${lines.join('\n')}\n$hashtag';
  }

  /// Grants the share bonus once per game. Returns coins granted.
  int claimShareBonus() {
    if (shareClaimed || isPlaying || mode == GameMode.friends) return 0;
    if (mode == GameMode.cross && crossPuzzle != null &&
        crossIndex < crossPuzzle!.words.length - 1) return 0;
    shareClaimed = true;
    final granted = addCoins(GameConstants.shareBonusCoins);
    coinsEarned += granted;
    _persist();
    notifyListeners();
    return granted;
  }

  // ---- Word Fever timer -----------------------------------------------------------
  void _startFeverTimer() {
    _feverTimer?.cancel();
    _feverTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!isPlaying || revealing) return;
      feverRemaining--;
      if (feverRemaining <= 0) {
        feverRemaining = 0;
        status = GameStatus.lost;
        _toast(S.of(language).toastTimesUp);
        _finish();
      }
      notifyListeners();
    });
  }

  void _stopFever() {
    _feverTimer?.cancel();
    _feverTimer = null;
  }

  // ---- Persistence ------------------------------------------------------------------
  GameProgress _buildProgress() {
    final flat = [for (final row in results) ...row];
    final correctByIndex = <int, LetterResult>{};
    for (final r in flat) {
      if (r.state == LetterState.correct) correctByIndex[r.index] = r;
    }
    return GameProgress(
      word: answer,
      currentScore: coinsEarned,
      currentPlacements: results.isEmpty ? const [] : results.last,
      totalPlacements: flat,
      totalCorrectPlacements: correctByIndex.values.toList(),
      previousKeyStates: [
        for (final e in keyStates.entries) KeyState(e.key, e.value),
      ],
      darts: List.of(darts),
      usedHints: hints.toList()..sort(),
      wordsGuessed: List.of(guesses),
      boostersUsed: boostersUsed,
      status: status,
      shareClaimed: shareClaimed,
    );
  }

  void _persist() {
    if (answer.isEmpty) return;
    switch (mode) {
      case GameMode.classic:
        save.saveClassicProgress(isFinished ? null : _buildProgress());
        break;
      case GameMode.daily:
        final date = dailyDate;
        if (date == null) return;
        final DailyStatus s;
        if (status == GameStatus.won) {
          s = DailyStatus.completed;
        } else if (status == GameStatus.lost) {
          s = DailyStatus.lost;
        } else if (guesses.isNotEmpty || hints.isNotEmpty) {
          s = DailyStatus.hasProgress;
        } else {
          return;
        }
        save
            .saveDaily(DailyData(
              date: dateKey(date),
              status: s,
              progress: _buildProgress(),
            ))
            .then((_) {
          dailyRevision++;
          if (!_disposed) notifyListeners();
        });
        break;
      case GameMode.event:
      case GameMode.secret:
        final e = event;
        final String key;
        if (mode == GameMode.event) {
          if (e == null || eventDay < 0) return;
          key = _eventKey(e, eventDay);
        } else {
          key = _secretKey;
        }
        final s = _recordStatus();
        if (s == null) return;
        save
            .saveRecord(key, DailyData(date: key, status: s, progress: _buildProgress()))
            .then((_) {
          dailyRevision++;
          if (!_disposed) notifyListeners();
        });
        break;
      case GameMode.wordFever:
      case GameMode.friends:
      case GameMode.story:
      case GameMode.cross:
        break;
    }
  }

  DailyStatus? _recordStatus() {
    if (status == GameStatus.won) return DailyStatus.completed;
    if (status == GameStatus.lost) return DailyStatus.lost;
    if (guesses.isNotEmpty || hints.isNotEmpty) return DailyStatus.hasProgress;
    return null;
  }

  @override
  void dispose() {
    _disposed = true;
    _overlayTimer?.cancel();
    _feverTimer?.cancel();
    _messages.close();
    super.dispose();
  }
}
