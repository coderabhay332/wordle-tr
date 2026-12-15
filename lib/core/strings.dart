import 'models.dart';

/// All UI strings in one place. Access via S.of(language).
class S {
  const S._(this._lang);

  final AppLanguage _lang;

  static S of(AppLanguage lang) => S._(lang);

  bool get _en => _lang == AppLanguage.english;

  // ── App / nav ──────────────────────────────────────────────────────────────
  String get appTitle => _en ? 'Wordle EN' : 'Wordle TR';
  String get appVersion => _en ? 'Wordle EN 1.0.0' : 'Wordle TR 1.0.0';
  String get navHome => _en ? 'Home' : 'Ana Sayfa';
  String get navDaily => _en ? 'Daily' : 'Günlük';
  String get navStats => _en ? 'Stats' : 'İstatistikler';
  String get navSettings => _en ? 'Settings' : 'Ayarlar';

  // ── Mode names ─────────────────────────────────────────────────────────────
  String get modeClassic => _en ? 'Classic' : 'Klasik';
  String get modeDaily => _en ? 'Daily Puzzle' : 'Günlük Bulmaca';
  String get modeWordFever => _en ? 'Word Fever' : 'Sözcük Ateşi';
  String get modeFriends => _en ? 'With Friends' : 'Arkadaşlarla';

  // ── Mode subtitles ─────────────────────────────────────────────────────────
  String get classicSubtitle => _en ? 'Unlimited words, 6 tries' : 'Sınırsız kelime, 6 deneme';
  String get dailySubtitle => _en ? 'Same word for everyone' : 'Herkes için aynı kelime';
  String feverSubtitle(int minutes) =>
      _en ? '$minutes min per word' : 'Her kelime için $minutes dakika';
  String get friendsUnlocked => _en ? 'Friend picks the word' : 'Arkadaşın kelime seçsin';
  String friendsLocked(int cost) =>
      _en ? 'Unlock for $cost coins' : '$cost coin ile aç';

  // ── Main menu dialogs ──────────────────────────────────────────────────────
  String get dailyRewardTitle => _en ? 'Daily reward 🎁' : 'Günlük ödül 🎁';
  String get claimButton => _en ? 'Claim' : 'Al';
  String get cancelButton => _en ? 'Cancel' : 'Vazgeç';
  String get unlockButton => _en ? 'Unlock' : 'Aç';
  String get startButton => _en ? 'Start' : 'Başla';
  String get settingsTooltip => _en ? 'Settings' : 'Ayarlar';
  String unlockBody(int cost) =>
      _en ? 'Unlock this mode for $cost coins.' : 'Bu modu $cost coin ile açabilirsin.';
  String get notEnoughCoins => _en ? 'Not enough coins' : 'Yeterli coin yok';
  String get friendsDialogTitle => _en ? 'Pick a word for your friend' : 'Arkadaşın için kelime seç';
  String get fiveLetterHint => _en ? '5-letter word' : '5 harfli kelime';
  String get notEnoughLetters => _en ? 'Not enough letters' : 'Yeterli harf yok';
  String get wordNotFound => _en ? 'Word not found' : 'Kelime bulunamadı';

  // ── Game screen ────────────────────────────────────────────────────────────
  String get skipDialogTitle => _en ? 'Skip word' : 'Kelimeyi atla';
  String skipDialogBody(int cost) =>
      _en ? 'Skip this word and get a new one. Cost: $cost coins.'
          : 'Bu kelime atlanacak ve yeni bir kelime gelecek. Bedel: $cost coin.';
  String get skipButton => _en ? 'Skip' : 'Atla';
  String get showResultsButton => _en ? 'Show Results' : 'Sonuçları Göster';

  // ── Booster bar ────────────────────────────────────────────────────────────
  String get hintLabel => _en ? 'Hint' : 'İpucu';
  String get dartLabel => _en ? 'Dart' : 'Ok';

  // ── Win overlay ────────────────────────────────────────────────────────────
  String get congratulations => _en ? 'Brilliant! 🎉' : 'Tebrikler! 🎉';
  String get ohWell => _en ? 'Oh well 😕' : 'Olmadı 😕';
  String theWord(String word) => _en ? 'The word: $word' : 'Kelime: $word';
  String get lookUpDefinition => _en ? 'Look up definition' : 'Anlamına bak';
  String get guessDistribution => _en ? 'GUESS DISTRIBUTION' : 'TAHMİN DAĞILIMI';
  String get shareButton => _en ? 'Share' : 'Paylaş';
  String get nextWordButton => _en ? 'Next Word' : 'Sonraki Kelime';
  String get backToCalendar => _en ? 'Back to Calendar' : 'Takvime Dön';
  String get backToMenu => _en ? 'Main Menu' : 'Ana Menü';
  String get closeTooltip => _en ? 'Close' : 'Kapat';

  // ── Stats screen ───────────────────────────────────────────────────────────
  String get statsTitle => _en ? 'Statistics' : 'İstatistikler';
  String get statPlayed => _en ? 'Played' : 'Oynanış';
  String get statWinPct => _en ? 'Win %' : 'Kazanma %';
  String get statStreak => _en ? 'Current Streak' : 'Mevcut seri';
  String get statMaxStreak => _en ? 'Max Streak' : 'En uzun seri';

  // ── Daily screen ───────────────────────────────────────────────────────────
  String get dailyTitle => _en ? 'Daily Puzzle' : 'Günlük Bulmaca';
  String monthSummary(int wins, int elapsed) =>
      _en ? 'This month: $wins / $elapsed' : 'Bu ay: $wins / $elapsed';
  String get legendWon => _en ? 'Won' : 'Kazandın';
  String get legendLost => _en ? 'Lost' : 'Kaybettin';
  String get legendInProgress => _en ? 'In Progress' : 'Devam ediyor';
  String get legendToday => _en ? 'Today' : 'Bugün';
  String get todaysPuzzle => _en ? "Today's Puzzle" : 'Bugünün Bulmacası';

  // ── Settings screen ────────────────────────────────────────────────────────
  String get settingsTitle => _en ? 'Settings' : 'Ayarlar';
  String get hardModeTitle => _en ? 'Hard Mode' : 'Zor Mod';
  String get hardModeSubtitle =>
      _en ? 'Hints must be used in subsequent guesses'
          : 'Bulunan ipuçları sonraki tahminlerde kullanılmalı';
  String get darkModeTitle => _en ? 'Dark Mode' : 'Karanlık Mod';
  String get colorBlindTitle => _en ? 'Color Blind Mode' : 'Renk Körü Modu';
  String get colorBlindSubtitle =>
      _en ? 'High contrast colors (blue / orange)'
          : 'Yüksek karşıtlıklı renkler (mavi / turuncu)';
  String get languageTitle => 'Dil / Language';
  String get languageSubtitle => 'Kelime listesi ve klavye / Word list & keyboard';

  // ── Shop screen ────────────────────────────────────────────────────────────
  String get shopTitle => _en ? 'Shop' : 'Mağaza';
  String get coinPacksSection => _en ? 'Coin Packs' : 'Coin Paketleri';
  String get hintBundlesSection => _en ? 'Hint Bundles' : 'İpucu Paketleri';
  String get confirmPurchase => _en ? 'Confirm purchase' : 'Satın almayı onayla';
  String purchaseBody(int coins, String price) =>
      _en ? '$coins coins, $price\n(Test purchase: no charge)'
          : '$coins coin, $price\n(Test satın alması: ödeme alınmaz)';
  String get buyButton => _en ? 'Buy' : 'Satın Al';
  String coinGranted(int coins) => '+$coins coins';

  // ── Game toasts & messages ─────────────────────────────────────────────────
  String get toastNotEnoughLetters => _en ? 'Not enough letters' : 'Yeterli harf yok';
  String get toastWordNotFound => _en ? 'Not in word list' : 'Kelime bulunamadı';
  String get toastNoHintsLeft => _en ? 'No hints left' : 'Açılacak harf kalmadı';
  String hintReveal(int pos, String letter) =>
      _en ? 'Letter ${pos + 1}: $letter' : '${pos + 1}. harf: $letter';
  String get toastNoDartTarget => _en ? 'Type a letter first' : 'Önce bir harf yazın';
  String get toastDartUsed => _en ? 'Already used dart here' : 'Bu harfler için ok zaten kullanıldı';
  String dartRevealCorrect(int pos, String letter) =>
      _en ? 'Letter $letter at position ${pos + 1}: correct spot'
          : '${pos + 1}. konumdaki $letter: doğru yerde';
  String dartRevealInWord(int pos, String letter) =>
      _en ? 'Letter $letter at position ${pos + 1}: in word, wrong spot'
          : '${pos + 1}. konumdaki $letter: kelimede başka yerde';
  String dartRevealWrong(int pos, String letter) =>
      _en ? 'Letter $letter at position ${pos + 1}: not in word'
          : '${pos + 1}. konumdaki $letter: kelimede yok';
  String wordSkipped(String word) =>
      _en ? 'Word was: $word' : 'Kelime: $word';
  String get toastTimesUp => _en ? 'Time\'s up!' : 'Süre doldu!';
  String get toastCopied => _en ? 'Copied to clipboard' : 'Panoya kopyalandı';
  String get toastNotEnoughCoins => _en ? 'Not enough coins' : 'Yeterli coin yok';
  String get toastLinkFailed => _en ? 'Could not open link' : 'Bağlantı açılamadı';

  // ── Hard mode violations ───────────────────────────────────────────────────
  String hardModePosition(int pos, String letter) =>
      _en ? 'Hard mode: position ${pos + 1} must be $letter'
          : 'Zor mod ihlali: ${pos + 1}. konum $letter olmalı';
  String hardModeContains(String letter) =>
      _en ? 'Hard mode: guess must contain $letter'
          : 'Zor mod ihlali: Tahmin $letter içermeli';

  // ── New modes ──────────────────────────────────────────────────────────────
  String get modeStory => _en ? 'Journey' : 'Yolculuk';
  String storySubtitle(int done, int total) =>
      _en ? 'Across Türkiye · $done/$total' : 'Türkiye turu · $done/$total';
  String get modeEvent => _en ? 'Event' : 'Etkinlik';
  String eventDoorsLeft(int open) =>
      _en ? '$open doors waiting' : '$open kapı seni bekliyor';
  String eventComing(String name, int days) =>
      _en ? '$name starts in $days days' : '$name $days gün sonra başlıyor';
  String get noEvent => _en ? 'No event right now' : 'Şu an etkinlik yok';
  String get modeSecret => _en ? 'Secret Word' : 'Gizli Kelime';
  String secretSubtitle(int tries) =>
      _en ? 'Once a day · only $tries tries' : 'Günde bir · sadece $tries deneme';
  String get secretDoneToday =>
      _en ? 'Come back tomorrow' : 'Yarın yeni gizli kelime';
  String get modeCross => _en ? 'Crossword' : 'Çapraz';
  String get crossSubtitle =>
      _en ? 'Three words that share letters' : 'Harf paylaşan üç kelime';
  String crossProgress(int i, int n) =>
      _en ? 'Word ${i + 1} of $n' : '$n kelimeden ${i + 1}.';
  String get crossNextWord =>
      _en ? 'Nice! The shared letter is yours.' : 'Güzel! Ortak harf senin.';
  String get noBoosters => _en ? 'No boosters in this mode' : 'Bu modda yardım yok';

  // Story screen
  String get storyTitle => _en ? 'Journey' : 'Yolculuk';
  String levelLabel(int n) => _en ? 'Level $n' : '$n. durak';
  String get storyLocked => _en ? 'Finish the previous stop first' : 'Önce önceki durağı bitir';
  String get storyComplete =>
      _en ? 'You crossed the whole country!' : 'Bütün ülkeyi gezdin!';
  String chapterBonus(int coins) =>
      _en ? 'City complete! +$coins coins' : 'Şehir tamam! +$coins coin';
  String get nextLevelButton => _en ? 'Next Stop' : 'Sonraki Durak';
  String get tryAgainButton => _en ? 'Try Again' : 'Tekrar Dene';

  // Event screen
  String eventDayLabel(int n) => _en ? 'Day $n' : '$n. gün';
  String get doorLocked => _en ? 'This door opens later' : 'Bu kapı daha açılmadı';
  String eventCollected(int won, int total) =>
      _en ? '$won of $total collected' : '$total kapıdan $won tanesi toplandı';

  // Onboarding
  String get onbSkip => _en ? 'Skip' : 'Geç';
  String get onbTitle => _en ? 'Find the word in 6 tries' : 'Kelimeyi 6 denemede bul';
  String get onbIntro =>
      _en ? 'Let’s play one together. Tap Try.' : 'Birlikte bir tane çözelim. Dene’ye dokun.';
  String get onbTry => _en ? 'Try' : 'Dene';
  String get onbGreen =>
      _en ? 'Green means right letter, right spot.' : 'Yeşil: harf doğru, yeri de doğru.';
  String get onbYellow =>
      _en ? 'Yellow means it’s in the word, just somewhere else.'
          : 'Sarı: harf kelimede var ama başka yerde.';
  String get onbGray =>
      _en ? 'Gray letters aren’t in the word at all.' : 'Gri: bu harf kelimede hiç yok.';
  String get onbWin => _en ? 'That’s it. You’ve got it.' : 'İşte bu. Kaptın işi.';
  String get onbPlay => _en ? 'Let’s play' : 'Hadi oynayalım';
  String get howToPlay => _en ? 'How to play' : 'Nasıl oynanır?';
  String get hapticsTitle => _en ? 'Vibration' : 'Titreşim';
  String get hapticsSubtitle =>
      _en ? 'Feel taps, mistakes and wins' : 'Dokunuşu, hatayı ve galibiyeti hisset';

  // ── Month names ────────────────────────────────────────────────────────────
  List<String> get monthNames => _en
      ? ['January','February','March','April','May','June',
         'July','August','September','October','November','December']
      : ['Ocak','Şubat','Mart','Nisan','Mayıs','Haziran',
         'Temmuz','Ağustos','Eylül','Ekim','Kasım','Aralık'];

  String monthYear(DateTime d) => '${monthNames[d.month - 1]} ${d.year}';

  // ── Game mode titles (for game screen header) ──────────────────────────────
  String modeTitle(GameMode mode) {
    switch (mode) {
      case GameMode.classic: return modeClassic;
      case GameMode.daily: return modeDaily;
      case GameMode.wordFever: return modeWordFever;
      case GameMode.friends: return modeFriends;
      case GameMode.story: return modeStory;
      case GameMode.event: return modeEvent;
      case GameMode.secret: return modeSecret;
      case GameMode.cross: return modeCross;
    }
  }
}
