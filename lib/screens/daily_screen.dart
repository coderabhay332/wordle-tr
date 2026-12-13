import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants.dart';
import '../core/models.dart';
import '../game/game_controller.dart';
import '../game/game_state.dart';
import '../theme/app_theme.dart';
import '../widgets/coin_display.dart';
import '../widgets/daily_calendar.dart';
import '../widgets/screen_header.dart';

class DailyScreen extends StatefulWidget {
  const DailyScreen({super.key});

  @override
  State<DailyScreen> createState() => _DailyScreenState();
}

class _DailyScreenState extends State<DailyScreen> {
  late DateTime _month;
  Map<int, DailyStatus> _saved = {};
  int _loadedRevision = -1;
  DateTime? _loadedMonth;
  int _direction = 1;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
  }

  Future<void> _load(GameState game) async {
    final month = _month;
    final revision = game.dailyRevision;
    final data = await game.save.loadMonth(month.year, month.month);
    if (!mounted || month != _month) return;
    setState(() {
      _saved = data;
      _loadedRevision = revision;
      _loadedMonth = month;
    });
  }

  void _changeMonth(int delta) {
    final epoch = GameConstants.dailyEpoch;
    final now = DateTime.now();
    final next = DateTime(_month.year, _month.month + delta);
    if (next.isBefore(DateTime(epoch.year, epoch.month)) ||
        next.isAfter(DateTime(now.year, now.month))) {
      return;
    }
    setState(() {
      _direction = delta;
      _month = next;
      _saved = {};
    });
  }

  Future<void> _play(DateTime date) async {
    final controller = context.read<GameController>();
    final navigator = Navigator.of(context);
    final ok = await controller.startDaily(date);
    if (ok) navigator.pushNamed('/game');
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameState>();
    final s = context.s;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    if (_loadedRevision != game.dailyRevision || _loadedMonth != _month) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            (_loadedRevision != game.dailyRevision || _loadedMonth != _month)) {
          _load(game);
        }
      });
    }

    final epoch = GameConstants.dailyEpoch;
    final canPrev = DateTime(_month.year, _month.month)
        .isAfter(DateTime(epoch.year, epoch.month));
    final canNext =
        DateTime(_month.year, _month.month).isBefore(DateTime(now.year, now.month));
    final wins =
        _saved.values.where((s) => s == DailyStatus.completed).length;
    final monthEnd = DateTime(_month.year, _month.month + 1, 0).day;
    final elapsed = (_month.year == now.year && _month.month == now.month)
        ? now.day
        : monthEnd;

    return Column(
      children: [
        ScreenHeader(
          title: s.dailyTitle,
          actions: [
            CoinDisplay(
              coins: game.coins,
              onTap: () => Navigator.pushNamed(context, '/shop'),
            ),
          ],
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: canPrev ? () => _changeMonth(-1) : null,
                          icon: const Icon(Icons.chevron_left_rounded),
                        ),
                        Text(
                          s.monthYear(_month),
                          style: text.titleLarge!
                              .copyWith(fontWeight: FontWeight.w900),
                        ),
                        IconButton(
                          onPressed: canNext ? () => _changeMonth(1) : null,
                          icon: const Icon(Icons.chevron_right_rounded),
                        ),
                      ],
                    ),
                    Text(
                      s.monthSummary(wins, elapsed),
                      style: text.titleSmall!.copyWith(color: c.subtleText),
                    ),
                    const SizedBox(height: 16),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: Offset(0.1 * _direction, 0),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      ),
                      child: DailyCalendar(
                        key: ValueKey('${_month.year}-${_month.month}'),
                        year: _month.year,
                        month: _month.month,
                        today: today,
                        saved: _saved,
                        onDayTap: _play,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 14,
                      runSpacing: 6,
                      alignment: WrapAlignment.center,
                      children: [
                        _Legend(color: c.correct, label: s.legendWon),
                        _Legend(color: AppColors.lost, label: s.legendLost),
                        _Legend(color: c.inWord, label: s.legendInProgress),
                        _Legend(
                            color: AppColors.today, label: s.legendToday, outline: true),
                      ],
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => _play(today),
                        style: FilledButton.styleFrom(
                          backgroundColor: c.correct,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24)),
                        ),
                        child: Text(
                          s.todaysPuzzle,
                          style: text.titleSmall!.copyWith(
                              color: Colors.white, fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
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

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label, this.outline = false});
  final Color color;
  final String label;
  final bool outline;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: outline ? null : color,
              border: outline ? Border.all(color: color, width: 2.5) : null,
            ),
          ),
          const SizedBox(width: 6),
          Text(label, style: Theme.of(context).textTheme.labelMedium),
        ],
      );
}
