import 'package:material_ui/material_ui.dart';
import '../l10n/app_strings.dart';
import '../models/habit.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

/// Habit360-style 7-day calendar strip:
/// - Filled teal circle for 100% completed days
/// - Teal outline ring for partially completed days
/// - Small horizontal indicator pill underneath the currently selected date
class WeekStrip extends StatelessWidget {
  const WeekStrip({
    super.key,
    required this.state,
    required this.onLightSky,
  });

  final AppState state;
  final bool onLightSky;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final selected = state.selectedDate;
    final weekStart = startOfWeek(selected, firstDayOfWeek: state.firstDayOfWeek);
    final today = dateOnly(DateTime.now());

    // When Starry Night is active on Light theme, header text should stay bright white
    final useWhiteHeaderText = onLightSky;
    final labelColor = useWhiteHeaderText
        ? Colors.white.withValues(alpha: 0.78)
        : palette.textSecondary;
    final numberColor =
        useWhiteHeaderText ? Colors.white : palette.textPrimary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: [
          _WeekNavButton(
            icon: Icons.chevron_left_rounded,
            color: labelColor,
            onTap: () => state.selectDate(selected.subtract(const Duration(days: 7))),
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(7, (i) {
                final day = weekStart.add(Duration(days: i));
                final isSelected = formatDateKey(day) == formatDateKey(selected);
                final isToday = formatDateKey(day) == formatDateKey(today);
                final isFuture = day.isAfter(today);
                final status = state.dayStatus(day);

                BoxDecoration? circleDecoration;
                Color dayTextColor = isFuture
                    ? labelColor.withValues(alpha: 0.6)
                    : numberColor;

                if (status == DayStatus.full) {
                  circleDecoration = BoxDecoration(
                    color: palette.tealAccent,
                    shape: BoxShape.circle,
                  );
                  dayTextColor = palette.isLight
                      ? Colors.white
                      : const Color(0xFF0A141E);
                } else if (status == DayStatus.skipped) {
                  circleDecoration = BoxDecoration(
                    color: const Color(0xFF56CCF2).withValues(alpha: 0.22),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFF56CCF2),
                      width: 1.8,
                    ),
                  );
                } else if (status == DayStatus.partial) {
                  circleDecoration = BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: palette.tealAccent,
                      width: 1.8,
                    ),
                  );
                } else if (isSelected) {
                  circleDecoration = BoxDecoration(
                    shape: BoxShape.circle,
                    color: (useWhiteHeaderText
                            ? Colors.white
                            : palette.primaryAccent)
                        .withValues(alpha: 0.16),
                  );
                }

                return Expanded(
                  child: GestureDetector(
                    onTap: () => state.selectDate(day),
                    behavior: HitTestBehavior.opaque,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            s.weekdayShort(day.weekday),
                            style: TextStyle(
                              color: isToday ? palette.tealAccent : labelColor,
                              fontSize: 11.5,
                              fontWeight:
                                  isToday ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: circleDecoration,
                          child: Text(
                            '${day.day}',
                            style: TextStyle(
                              color: dayTextColor,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: isSelected ? 14 : 0,
                          height: 3,
                          decoration: BoxDecoration(
                            color: useWhiteHeaderText
                                ? Colors.white
                                : palette.textPrimary,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
          _WeekNavButton(
            icon: Icons.chevron_right_rounded,
            color: labelColor,
            onTap: () => state.selectDate(selected.add(const Duration(days: 7))),
          ),
        ],
      ),
    );
  }
}

class _WeekNavButton extends StatelessWidget {
  const _WeekNavButton({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Icon(icon, size: 20, color: color),
      ),
    );
  }
}
