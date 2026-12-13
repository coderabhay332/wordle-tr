import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../game/game_state.dart';
import '../theme/app_theme.dart';
import '../widgets/coin_display.dart';
import '../widgets/guess_distribution.dart';
import '../widgets/screen_header.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameState>();
    final s = context.s;
    final stats = game.stats;
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        ScreenHeader(
          title: s.statsTitle,
          actions: [
            CoinDisplay(
              coins: game.coins,
              onTap: () => Navigator.pushNamed(context, '/shop'),
            ),
          ],
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _StatNumber(value: '${stats.played}', label: s.statPlayed),
                        _StatNumber(value: '${stats.winPercent}', label: s.statWinPct),
                        _StatNumber(value: '${stats.currentStreak}', label: s.statStreak),
                        _StatNumber(value: '${stats.maxStreak}', label: s.statMaxStreak),
                      ],
                    ),
                    const SizedBox(height: 28),
                    Text(
                      s.guessDistribution,
                      style: text.labelLarge!.copyWith(
                          fontWeight: FontWeight.w900, letterSpacing: 1),
                    ),
                    const SizedBox(height: 10),
                    GuessDistribution(distribution: stats.distribution),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StatNumber extends StatelessWidget {
  const _StatNumber({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        children: [
          Text(value,
              style: text.headlineMedium!.copyWith(fontWeight: FontWeight.w900)),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: text.labelSmall!
                .copyWith(color: c.subtleText, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
