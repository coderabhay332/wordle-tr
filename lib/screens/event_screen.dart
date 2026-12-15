import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../core/events.dart';
import '../core/models.dart';
import '../core/seeded.dart';
import '../game/game_state.dart';
import '../theme/app_theme.dart';
import '../widgets/coin_display.dart';
import '../widgets/screen_header.dart';

/// Seasonal "door calendar". One door per day; past doors stay playable so
/// late joiners can catch up (that's what brings them back daily).
class EventScreen extends StatelessWidget {
  const EventScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameState>();
    final c = context.colors;
    final s = context.s;
    final now = DateTime.now();
    final event = activeEvent(now);
    return Scaffold(
      backgroundColor: c.background,
      body: Column(
        children: [
          ScreenHeader(
            title: event?.name(game.language) ?? s.modeEvent,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            actions: [
              CoinDisplay(
                coins: game.coins,
                onTap: () => Navigator.pushNamed(context, '/shop'),
              ),
              const SizedBox(width: 8),
            ],
          ),
          Expanded(
            child: event == null
                ? _NoEvent(next: nextEvent(now))
                : _Calendar(event: event, today: now),
          ),
        ],
      ),
    );
  }
}

class _Calendar extends StatelessWidget {
  const _Calendar({required this.event, required this.today});

  final SeasonalEvent event;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameState>();
    final s = context.s;
    final text = Theme.of(context).textTheme;
    final accent = Color(event.color);
    final statuses = [
      for (var i = 0; i < event.days; i++) game.eventDayStatus(event, i),
    ];
    final won = statuses.where((x) => x == DailyStatus.completed).length;
    final todayIndex = event.dayIndexOf(today);

    void open(int day) {
      if (!event.isDoorOpen(day, today)) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(s.doorLocked)));
        return;
      }
      if (game.startEvent(event, day)) Navigator.of(context).pushNamed('/game');
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [accent, Color.lerp(accent, Colors.black, 0.35)!],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Text(event.emoji, style: const TextStyle(fontSize: 44)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(event.blurb(game.language),
                        style: text.bodyLarge!.copyWith(
                            color: Colors.white, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: won / event.days),
                        duration: const Duration(milliseconds: 700),
                        curve: Curves.easeOutCubic,
                        builder: (_, v, __) => LinearProgressIndicator(
                          value: v,
                          minHeight: 8,
                          backgroundColor: Colors.white24,
                          valueColor: const AlwaysStoppedAnimation(Colors.white),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(s.eventCollected(won, event.days),
                        style: text.labelMedium!.copyWith(color: Colors.white70)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: event.days,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 5,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
          ),
          itemBuilder: (context, i) => _Door(
            day: i + 1,
            status: statuses[i],
            open: event.isDoorOpen(i, today),
            isToday: i == todayIndex,
            accent: accent,
            onTap: () => open(i),
          ).animate().fadeIn(delay: (18 * i).ms, duration: 250.ms).scaleXY(
              begin: 0.9, end: 1, delay: (18 * i).ms, duration: 250.ms),
        ),
      ],
    );
  }
}

class _Door extends StatelessWidget {
  const _Door({
    required this.day,
    required this.status,
    required this.open,
    required this.isToday,
    required this.accent,
    required this.onTap,
  });

  final int day;
  final DailyStatus? status;
  final bool open;
  final bool isToday;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final Color fill;
    final Color fg;
    Widget? badge;
    if (status == DailyStatus.completed) {
      fill = accent;
      fg = Colors.white;
      badge = const Icon(Icons.check_rounded, size: 14, color: Colors.white);
    } else if (status == DailyStatus.lost) {
      fill = c.wrong;
      fg = Colors.white;
      badge = const Icon(Icons.close_rounded, size: 14, color: Colors.white);
    } else if (open) {
      fill = c.surface;
      fg = c.text;
    } else {
      fill = c.background;
      fg = c.subtleText;
      badge = Icon(Icons.lock_rounded, size: 12, color: c.subtleText);
    }
    Widget door = GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isToday
                ? accent
                : status == DailyStatus.hasProgress
                    ? accent.withOpacity(0.6)
                    : c.emptyOutline,
            width: isToday ? 3 : 1.5,
          ),
        ),
        child: Stack(
          children: [
            Center(
              child: Text('$day',
                  style: TextStyle(
                      color: fg, fontSize: 18, fontWeight: FontWeight.w900)),
            ),
            if (badge != null) Positioned(top: 5, right: 5, child: badge),
          ],
        ),
      ),
    );
    // Today's unplayed door nudges for attention.
    if (isToday && status == null) {
      door = door
          .animate(onPlay: (ctl) => ctl.repeat(reverse: true))
          .scaleXY(begin: 1, end: 1.06, duration: 800.ms, curve: Curves.easeInOut);
    }
    return door;
  }
}

class _NoEvent extends StatelessWidget {
  const _NoEvent({required this.next});
  final SeasonalEvent? next;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final lang = context.read<GameState>().language;
    final text = Theme.of(context).textTheme;
    final c = context.colors;
    final n = next;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(n?.emoji ?? '📅', style: const TextStyle(fontSize: 56)),
            const SizedBox(height: 12),
            Text(
              n == null
                  ? s.noEvent
                  : s.eventComing(
                      n.name(lang), calendarDaysBetween(DateTime.now(), n.start)),
              textAlign: TextAlign.center,
              style: text.titleMedium!
                  .copyWith(fontWeight: FontWeight.w800, color: c.subtleText),
            ),
          ],
        ),
      ),
    );
  }
}
