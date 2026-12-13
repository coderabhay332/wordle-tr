import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../core/constants.dart';
import '../core/models.dart';
import '../theme/app_theme.dart';

const List<String> turkishMonths = [
  'Ocak',
  'Şubat',
  'Mart',
  'Nisan',
  'Mayıs',
  'Haziran',
  'Temmuz',
  'Ağustos',
  'Eylül',
  'Ekim',
  'Kasım',
  'Aralık',
];

const List<String> turkishWeekdays = [
  'Pzt',
  'Sal',
  'Çar',
  'Per',
  'Cum',
  'Cmt',
  'Paz'
];

/// Status of one calendar day.
DailyStatus dailyStatusFor({
  required DateTime day,
  required DateTime today,
  required Map<int, DailyStatus> saved,
}) {
  final d = DateTime(day.year, day.month, day.day);
  final t = DateTime(today.year, today.month, today.day);
  if (d.isAfter(t) || d.isBefore(GameConstants.dailyEpoch)) {
    return DailyStatus.unavailable;
  }
  final s = saved[day.day];
  if (s != null) return s;
  return d == t ? DailyStatus.currentDay : DailyStatus.available;
}

/// Monthly grid (Monday first). Green = won, red = lost, yellow = in progress,
/// gray = unavailable, blue outline = today.
class DailyCalendar extends StatelessWidget {
  const DailyCalendar({
    super.key,
    required this.year,
    required this.month,
    required this.today,
    required this.saved,
    required this.onDayTap,
  });

  final int year;
  final int month;
  final DateTime today;
  final Map<int, DailyStatus> saved;
  final ValueChanged<DateTime> onDayTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final first = DateTime(year, month, 1);
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final offset = first.weekday - 1; // Monday = 0
    final cells = offset + daysInMonth;
    final rows = (cells / 7).ceil();
    return Column(
      children: [
        Row(
          children: [
            for (final d in turkishWeekdays)
              Expanded(
                child: Center(
                  child: Text(
                    d,
                    style: Theme.of(context).textTheme.labelMedium!.copyWith(
                          color: c.subtleText,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        for (var r = 0; r < rows; r++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                for (var col = 0; col < 7; col++)
                  Expanded(
                    child: _cell(context, r * 7 + col - offset + 1, daysInMonth),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _cell(BuildContext context, int day, int daysInMonth) {
    if (day < 1 || day > daysInMonth) return const SizedBox(height: 44);
    final date = DateTime(year, month, day);
    final status = dailyStatusFor(day: date, today: today, saved: saved);
    final isToday =
        date == DateTime(today.year, today.month, today.day);
    final c = context.colors;

    Color fill;
    Color textColor = Colors.white;
    Color? outline;
    switch (status) {
      case DailyStatus.completed:
        fill = c.correct;
        break;
      case DailyStatus.lost:
        fill = AppColors.lost;
        break;
      case DailyStatus.hasProgress:
        fill = c.inWord;
        break;
      case DailyStatus.unavailable:
        fill = c.wrong.withOpacity(0.45);
        textColor = c.text.withOpacity(0.6);
        break;
      case DailyStatus.currentDay:
      case DailyStatus.available:
        fill = c.surface;
        textColor = c.text;
        outline = c.emptyOutline;
        break;
    }
    if (isToday) outline = AppColors.today;

    final index = day;
    return Center(
      child: GestureDetector(
        onTap: status == DailyStatus.unavailable ? null : () => onDayTap(date),
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: fill,
            shape: BoxShape.circle,
            border: outline == null
                ? null
                : Border.all(color: outline, width: isToday ? 3 : 1.5),
          ),
          child: Text(
            '$day',
            style: Theme.of(context).textTheme.titleSmall!.copyWith(
                  color: textColor,
                  fontWeight: FontWeight.w800,
                ),
          ),
        )
            .animate(key: ValueKey('$year-$month-$day-${status.name}'))
            .scale(
              begin: const Offset(0.4, 0.4),
              end: const Offset(1, 1),
              delay: Duration(milliseconds: 12 * index),
              duration: 250.ms,
              curve: Curves.easeOutBack,
            )
            .fadeIn(duration: 200.ms),
      ),
    );
  }
}
