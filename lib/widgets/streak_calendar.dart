import 'package:material_ui/material_ui.dart';
import '../l10n/app_strings.dart';
import '../models/habit.dart';
import '../theme/app_theme.dart';

/// Monthly streak calendar matching Habit360's connected teal streak circles.
/// Consecutive completed days link horizontally with a smooth teal pill bar.
class StreakCalendar extends StatelessWidget {
  const StreakCalendar({
    super.key,
    required this.month,
    required this.onMonthChanged,
    required this.statusForDay,
    this.onTapDay,
    this.accentColor,
    this.firstDayOfWeek = DateTime.saturday,
  });

  final DateTime month;
  final ValueChanged<DateTime> onMonthChanged;
  final DayStatus Function(DateTime date) statusForDay;
  final ValueChanged<DateTime>? onTapDay;
  final Color? accentColor;
  final int firstDayOfWeek;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final accent = accentColor ?? palette.tealAccent;
    final today = dateOnly(DateTime.now());

    final firstOfMonth = DateTime(month.year, month.month, 1);
    final daysInMonth = DateUtils.getDaysInMonth(month.year, month.month);
    final leadingBlanks = (firstOfMonth.weekday - firstDayOfWeek + 7) % 7;
    final totalCells = leadingBlanks + daysInMonth;
    final rows = (totalCells / 7).ceil();

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: palette.isLight
              ? palette.divider
              : Colors.white.withValues(alpha: 0.04),
        ),
      ),
      child: Column(
        children: [
          // Month switcher header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () => onMonthChanged(
                  DateTime(month.year, month.month - 1, 1),
                ),
                icon: Icon(
                  Icons.chevron_left_rounded,
                  color: palette.textSecondary,
                ),
              ),
              Text(
                '${s.monthShort(month.month)} ${month.year}',
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              IconButton(
                onPressed: () => onMonthChanged(
                  DateTime(month.year, month.month + 1, 1),
                ),
                icon: Icon(
                  Icons.chevron_right_rounded,
                  color: palette.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Weekday header
          Row(
            children: List.generate(7, (i) {
              final wd = ((firstDayOfWeek - 1 + i) % 7) + 1;
              return Expanded(
                child: Center(
                  child: Text(
                    s.weekdayShort(wd),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 10),
          // Calendar grid rows
          Column(
            children: List.generate(rows, (row) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: List.generate(7, (col) {
                    final cellIndex = row * 7 + col;
                    final dayNum = cellIndex - leadingBlanks + 1;
                    if (dayNum < 1 || dayNum > daysInMonth) {
                      return const Expanded(child: SizedBox(height: 36));
                    }

                    final date = DateTime(month.year, month.month, dayNum);
                    final status = statusForDay(date);
                    final isToday = formatDateKey(date) == formatDateKey(today);
                    final isFuture = date.isAfter(today);

                    // Check neighbors in same row for horizontal streak connector
                    final prevCompleted = col > 0 &&
                        dayNum > 1 &&
                        status == DayStatus.full &&
                        statusForDay(DateTime(month.year, month.month, dayNum - 1)) ==
                            DayStatus.full;
                    final nextCompleted = col < 6 &&
                        dayNum < daysInMonth &&
                        status == DayStatus.full &&
                        statusForDay(DateTime(month.year, month.month, dayNum + 1)) ==
                            DayStatus.full;

                    return Expanded(
                      child: GestureDetector(
                        onTap: (onTapDay != null && !isFuture)
                            ? () => onTapDay!(date)
                            : null,
                        behavior: HitTestBehavior.opaque,
                        child: SizedBox(
                          height: 36,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // Streak chain connectors
                              if (prevCompleted)
                                PositionedDirectional(
                                  start: 0,
                                  end: null,
                                  child: Container(
                                    width: 22,
                                    height: 14,
                                    color: accent.withValues(alpha: 0.45),
                                  ),
                                ),
                              if (nextCompleted)
                                PositionedDirectional(
                                  start: null,
                                  end: 0,
                                  child: Container(
                                    width: 22,
                                    height: 14,
                                    color: accent.withValues(alpha: 0.45),
                                  ),
                                ),
                              // Day circle
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                width: 34,
                                height: 34,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: status == DayStatus.full
                                      ? accent
                                      : (status == DayStatus.skipped
                                          ? const Color(0xFF56CCF2)
                                              .withValues(alpha: 0.22)
                                          : Colors.transparent),
                                  border: status == DayStatus.partial
                                      ? Border.all(color: accent, width: 1.8)
                                      : (status == DayStatus.skipped
                                          ? Border.all(
                                              color: const Color(0xFF56CCF2),
                                              width: 1.8,
                                            )
                                          : (isToday && status != DayStatus.full
                                              ? Border.all(
                                                  color: palette.primaryAccent,
                                                  width: 1.5,
                                                )
                                              : null)),
                                ),
                                child: Text(
                                  '$dayNum',
                                  style: TextStyle(
                                    color: status == DayStatus.full
                                        ? (palette.isLight
                                            ? Colors.white
                                            : const Color(0xFF0A141E))
                                        : isFuture
                                            ? palette.textMuted
                                                .withValues(alpha: 0.5)
                                            : palette.textPrimary,
                                    fontSize: 12.5,
                                    fontWeight: status == DayStatus.full ||
                                            isToday
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
