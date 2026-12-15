import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../core/constants.dart';
import '../core/events.dart';
import '../core/models.dart';
import '../core/seeded.dart';
import '../core/story.dart';
import '../core/strings.dart';
import '../core/turkish_utils.dart';
import '../game/game_controller.dart';
import '../game/game_state.dart';
import '../theme/app_theme.dart';
import '../widgets/coin_display.dart';
import '../widgets/screen_header.dart';
import 'daily_screen.dart';
import 'settings_screen.dart';
import 'stats_screen.dart';

/// Home shell: mode cards plus bottom navigation (Home, Daily, Stats, Settings).
class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({super.key});

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkRewards());
  }

  /// Daily reward from the (mock) Nakama `/pending-rewards` endpoint.
  Future<void> _checkRewards() async {
    final controller = context.read<GameController>();
    final rewards = await controller.pendingRewards();
    if (!mounted || rewards.isEmpty) return;
    final total = rewards.fold<int>(0, (sum, r) => sum + r.coins);
    final s = S.of(context.read<GameState>().language);
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(s.dailyRewardTitle),
        content: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CoinIcon(size: 28),
            const SizedBox(width: 10),
            Text('+$total coin',
                style: Theme.of(ctx).textTheme.titleLarge!.copyWith(
                    fontWeight: FontWeight.w900, color: AppColors.coin)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await controller.claimRewards(rewards);
            },
            child: Text(s.claimButton),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.s;
    return Scaffold(
      backgroundColor: c.background,
      body: IndexedStack(
        index: _index,
        children: [
          _HomeTab(onOpenSettings: () => setState(() => _index = 3)),
          const DailyScreen(),
          const StatsScreen(),
          const SettingsScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home_rounded),
              label: s.navHome),
          NavigationDestination(
              icon: const Icon(Icons.calendar_month_outlined),
              selectedIcon: const Icon(Icons.calendar_month_rounded),
              label: s.navDaily),
          NavigationDestination(
              icon: const Icon(Icons.bar_chart_outlined),
              selectedIcon: const Icon(Icons.bar_chart_rounded),
              label: s.navStats),
          NavigationDestination(
              icon: const Icon(Icons.settings_outlined),
              selectedIcon: const Icon(Icons.settings_rounded),
              label: s.navSettings),
        ],
      ),
    );
  }
}

class _HomeTab extends StatelessWidget {
  const _HomeTab({required this.onOpenSettings});
  final VoidCallback onOpenSettings;

  Future<void> _play(BuildContext context, GameMode mode) async {
    final controller = context.read<GameController>();
    final game = context.read<GameState>();
    final navigator = Navigator.of(context);
    switch (mode) {
      case GameMode.classic:
        await controller.startClassic();
        break;
      case GameMode.daily:
        final now = DateTime.now();
        await controller.startDaily(DateTime(now.year, now.month, now.day));
        break;
      case GameMode.wordFever:
        await controller.startFever();
        break;
      case GameMode.story:
        navigator.pushNamed('/story');
        return;
      case GameMode.event:
        navigator.pushNamed('/event');
        return;
      case GameMode.cross:
        if (!controller.startCross()) return;
        break;
      case GameMode.secret:
        if (!game.isUnlocked(GameMode.secret)) {
          final unlocked = await _askUnlock(context, GameMode.secret);
          if (!unlocked) return;
        }
        if (!controller.startSecret()) return;
        break;
      case GameMode.friends:
        if (!game.isUnlocked(GameMode.friends)) {
          final unlocked = await _askUnlock(context, GameMode.friends);
          if (!unlocked) return;
        }
        if (!context.mounted) return;
        final word = await _askSecretWord(context);
        if (word == null) return;
        if (!controller.startFriends(word)) return;
        break;
    }
    navigator.pushNamed('/game');
  }

  Future<bool> _askUnlock(BuildContext context, GameMode mode) async {
    final game = context.read<GameState>();
    final s = S.of(game.language);
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.modeTitle(mode)),
        content: Row(
          children: [
            const CoinIcon(size: 22),
            const SizedBox(width: 8),
            Expanded(child: Text(s.unlockBody(GameConstants.modeUnlockCost))),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(s.cancelButton)),
          TextButton(
            onPressed: () {
              if (game.unlockMode(mode)) {
                Navigator.pop(ctx, true);
              } else {
                Navigator.pop(ctx, false);
                ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(s.notEnoughCoins)));
              }
            },
            child: Text(s.unlockButton),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<String?> _askSecretWord(BuildContext context) {
    final game = context.read<GameState>();
    final s = S.of(game.language);
    final textController = TextEditingController();
    String? error;
    return showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(s.friendsDialogTitle),
          content: TextField(
            controller: textController,
            autofocus: true,
            obscureText: true,
            maxLength: GameConstants.wordLength,
            decoration: InputDecoration(
              hintText: s.fiveLetterHint,
              errorText: error,
            ),
            textCapitalization: TextCapitalization.characters,
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(s.cancelButton)),
            TextButton(
              onPressed: () {
                final word = turkishToUpper(textController.text.trim());
                if (word.length != GameConstants.wordLength) {
                  setState(() => error = s.notEnoughLetters);
                } else if (!game.repo.hasWord(word)) {
                  setState(() => error = s.wordNotFound);
                } else {
                  Navigator.pop(ctx, word);
                }
              },
              child: Text(s.startButton),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameState>();
    final s = context.s;
    final c = context.colors;
    final now = DateTime.now();
    final event = activeEvent(now);
    final upcoming = nextEvent(now);
    String eventSubtitle() {
      if (event != null) {
        var open = 0;
        for (var i = 0; i < event.days; i++) {
          if (event.isDoorOpen(i, now) && game.eventDayStatus(event, i) == null) open++;
        }
        return '${event.name(game.language)} · ${s.eventDoorsLeft(open)}';
      }
      if (upcoming != null) {
        return s.eventComing(
            upcoming.name(game.language), calendarDaysBetween(now, upcoming.start));
      }
      return s.noEvent;
    }

    final secretLocked = !game.isUnlocked(GameMode.secret);
    final secretPlayed = !secretLocked && game.secretStatusToday != null &&
        game.secretStatusToday != DailyStatus.hasProgress;
    final eventCard = _ModeCardData(
      mode: GameMode.event,
      title: event == null ? s.modeEvent : '${event.emoji}  ${s.modeEvent}',
      subtitle: eventSubtitle(),
      icon: Icons.celebration_rounded,
      colors: [c.inWord, c.inWord, c.correct, c.inWord, c.correct],
    );
    final cards = <_ModeCardData>[
      if (event != null) eventCard,
      _ModeCardData(
        mode: GameMode.classic,
        title: s.modeClassic,
        subtitle: s.classicSubtitle,
        icon: Icons.grid_view_rounded,
        colors: [c.correct, c.inWord, c.wrong, c.correct, c.wrong],
      ),
      _ModeCardData(
        mode: GameMode.daily,
        title: s.modeDaily,
        subtitle: s.dailySubtitle,
        icon: Icons.calendar_today_rounded,
        colors: [c.inWord, c.correct, c.correct, c.wrong, c.inWord],
      ),
      _ModeCardData(
        mode: GameMode.wordFever,
        title: s.modeWordFever,
        subtitle: s.feverSubtitle(GameConstants.feverSeconds ~/ 60),
        icon: Icons.local_fire_department_rounded,
        colors: [c.wrong, c.inWord, c.inWord, c.correct, c.correct],
      ),
      _ModeCardData(
        mode: GameMode.friends,
        title: s.modeFriends,
        subtitle: game.isUnlocked(GameMode.friends)
            ? s.friendsUnlocked
            : s.friendsLocked(GameConstants.modeUnlockCost),
        icon: Icons.people_alt_rounded,
        colors: [c.correct, c.wrong, c.wrong, c.inWord, c.wrong],
        locked: !game.isUnlocked(GameMode.friends),
      ),
      _ModeCardData(
        mode: GameMode.story,
        title: s.modeStory,
        subtitle: s.storySubtitle(
            game.storyProgress.clamp(0, storyTotalLevels), storyTotalLevels),
        icon: Icons.map_rounded,
        colors: [c.correct, c.correct, c.inWord, c.wrong, c.correct],
      ),
      _ModeCardData(
        mode: GameMode.cross,
        title: s.modeCross,
        subtitle: s.crossSubtitle,
        icon: Icons.grid_4x4_rounded,
        colors: [c.wrong, c.correct, c.wrong, c.correct, c.correct],
      ),
      _ModeCardData(
        mode: GameMode.secret,
        title: s.modeSecret,
        subtitle: secretLocked
            ? s.friendsLocked(GameConstants.modeUnlockCost)
            : secretPlayed
                ? s.secretDoneToday
                : s.secretSubtitle(secretMaxAttempts),
        icon: Icons.visibility_off_rounded,
        colors: [c.wrong, c.wrong, c.inWord, c.wrong, c.wrong],
        locked: secretLocked,
      ),
      if (event == null) eventCard,
    ];
    // Live event first, then daily habits, then the bigger modes; an idle
    // event card sinks to the bottom.
    const order = [
      GameMode.event, GameMode.daily, GameMode.story, GameMode.classic,
      GameMode.cross, GameMode.wordFever, GameMode.secret, GameMode.friends,
    ];
    int rank(GameMode m) =>
        m == GameMode.event && event == null ? order.length : order.indexOf(m);
    cards.sort((a, b) => rank(a.mode).compareTo(rank(b.mode)));
    return Column(
      children: [
        ScreenHeader(
          title: s.appTitle,
          actions: [
            CoinDisplay(
              coins: game.coins,
              onTap: () => Navigator.pushNamed(context, '/shop'),
            ),
            IconButton(
              icon: const Icon(Icons.settings_outlined),
              tooltip: s.settingsTooltip,
              onPressed: onOpenSettings,
            ),
          ],
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: cards.length,
            separatorBuilder: (_, __) => const SizedBox(height: 14),
            itemBuilder: (context, i) => _ModeCard(
              data: cards[i],
              onTap: () => _play(context, cards[i].mode),
            )
                .animate()
                .fadeIn(delay: (80 * i).ms, duration: 350.ms)
                .slideY(
                    begin: 0.15,
                    end: 0,
                    delay: (80 * i).ms,
                    duration: 350.ms,
                    curve: Curves.easeOutCubic),
          ),
        ),
      ],
    );
  }
}

class _ModeCardData {
  const _ModeCardData({
    required this.mode,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.colors,
    this.locked = false,
  });

  final GameMode mode;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> colors;
  final bool locked;
}

class _ModeCard extends StatefulWidget {
  const _ModeCard({required this.data, required this.onTap});
  final _ModeCardData data;
  final VoidCallback onTap;

  @override
  State<_ModeCard> createState() => _ModeCardState();
}

class _ModeCardState extends State<_ModeCard> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final d = widget.data;
    final text = Theme.of(context).textTheme;
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.97 : 1,
        duration: const Duration(milliseconds: 100),
        child: Opacity(
          opacity: d.locked ? 0.75 : 1,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: c.emptyOutline),
            ),
            child: Row(
              children: [
                Column(
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final color in d.colors.take(3))
                          Container(
                            width: 18,
                            height: 18,
                            margin: const EdgeInsets.only(right: 3),
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final color in d.colors.skip(2).take(3))
                          Container(
                            width: 18,
                            height: 18,
                            margin: const EdgeInsets.only(right: 3),
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(d.title,
                          style: text.titleLarge!
                              .copyWith(fontWeight: FontWeight.w900)),
                      const SizedBox(height: 2),
                      Text(d.subtitle,
                          style: text.bodyMedium!
                              .copyWith(color: c.subtleText)),
                    ],
                  ),
                ),
                Icon(d.locked ? Icons.lock_rounded : d.icon, color: c.text),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
