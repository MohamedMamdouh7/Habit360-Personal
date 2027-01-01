import 'package:material_ui/material_ui.dart';
import '../l10n/app_strings.dart';
import '../models/habit.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

/// Habit360-style 7-day calendar strip:
/// - Filled teal circle for 100% completed days
/// - Teal outline ring for partially completed days
/// - Small horizontal indicator pill underneath the currently selected date
/// - Supports both left/right arrow navigation AND horizontal swipe/scroll between weeks
class WeekStrip extends StatefulWidget {
  const WeekStrip({
    super.key,
    required this.state,
    required this.onLightSky,
  });

  final AppState state;
  final bool onLightSky;

  @override
  State<WeekStrip> createState() => _WeekStripState();
}

class _WeekStripState extends State<WeekStrip> {
  static const int _centerPage = 5200; // ±100 years
  late final PageController _pageController;
  late DateTime _anchorWeekStart;
  late int _anchorFirstDay;
  int _lastPage = _centerPage;
  bool _programmaticScroll = false;

  int _weekDiff(DateTime a, DateTime b) {
    final ua = DateTime.utc(a.year, a.month, a.day);
    final ub = DateTime.utc(b.year, b.month, b.day);
    return (ub.difference(ua).inDays / 7).round();
  }

  int _pageForDate(DateTime date) {
    final ws = startOfWeek(date, firstDayOfWeek: widget.state.firstDayOfWeek);
    return _centerPage + _weekDiff(_anchorWeekStart, ws);
  }

  @override
  void initState() {
    super.initState();
    _anchorFirstDay = widget.state.firstDayOfWeek;
    _anchorWeekStart = startOfWeek(
      widget.state.selectedDate,
      firstDayOfWeek: _anchorFirstDay,
    );
    _lastPage = _centerPage;
    _pageController = PageController(initialPage: _centerPage);
  }

  @override
  void didUpdateWidget(covariant WeekStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state.firstDayOfWeek != _anchorFirstDay) {
      _anchorFirstDay = widget.state.firstDayOfWeek;
      _anchorWeekStart = startOfWeek(
        widget.state.selectedDate,
        firstDayOfWeek: _anchorFirstDay,
      );
      _lastPage = _centerPage;
      if (_pageController.hasClients) {
        _programmaticScroll = true;
        _pageController.jumpToPage(_centerPage);
        _programmaticScroll = false;
      }
      return;
    }

    final targetPage = _pageForDate(widget.state.selectedDate);
    if (targetPage != _lastPage && _pageController.hasClients) {
      _lastPage = targetPage;
      _programmaticScroll = true;
      _pageController
          .animateToPage(
            targetPage,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
          )
          .whenComplete(() => _programmaticScroll = false);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int page) {
    if (_programmaticScroll || page == _lastPage) return;
    final deltaWeeks = page - _lastPage;
    _lastPage = page;
    final targetDate =
        widget.state.selectedDate.add(Duration(days: deltaWeeks * 7));
    widget.state.selectDate(targetDate);
  }

  void _shiftWeek(int deltaWeeks) {
    final targetDate =
        widget.state.selectedDate.add(Duration(days: deltaWeeks * 7));
    widget.state.selectDate(targetDate);
  }

  Widget _buildWeekRow(
    BuildContext context,
    DateTime weekStart,
    DateTime selected,
    DateTime today,
    AppPalette palette,
    AppStrings s,
    Color labelColor,
    Color numberColor,
  ) {
    final useWhiteHeaderText = widget.onLightSky;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: List.generate(7, (i) {
        final day = weekStart.add(Duration(days: i));
        final isSelected = formatDateKey(day) == formatDateKey(selected);
        final isToday = formatDateKey(day) == formatDateKey(today);
        final isFuture = day.isAfter(today);
        final status = widget.state.dayStatus(day);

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
            onTap: () => widget.state.selectDate(day),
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
                      fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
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
                    color:
                        useWhiteHeaderText ? Colors.white : palette.textPrimary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final selected = widget.state.selectedDate;
    final today = dateOnly(DateTime.now());

    // When Starry Night is active on Light theme, header text should stay bright white
    final useWhiteHeaderText = widget.onLightSky;
    final labelColor = useWhiteHeaderText
        ? Colors.white.withValues(alpha: 0.78)
        : palette.textSecondary;
    final numberColor =
        useWhiteHeaderText ? Colors.white : palette.textPrimary;
    final stripHeight =
        (MediaQuery.textScalerOf(context).scale(17) + 54).clamp(70.0, 96.0);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: [
          _WeekNavButton(
            icon: Icons.chevron_left_rounded,
            color: labelColor,
            onTap: () => _shiftWeek(-1),
          ),
          Expanded(
            child: SizedBox(
              height: stripHeight,
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: _onPageChanged,
                itemBuilder: (context, index) {
                  final offsetWeeks = index - _centerPage;
                  final weekStart = _anchorWeekStart.add(
                    Duration(days: offsetWeeks * 7),
                  );
                  return Center(
                    child: _buildWeekRow(
                      context,
                      weekStart,
                      selected,
                      today,
                      palette,
                      s,
                      labelColor,
                      numberColor,
                    ),
                  );
                },
              ),
            ),
          ),
          _WeekNavButton(
            icon: Icons.chevron_right_rounded,
            color: labelColor,
            onTap: () => _shiftWeek(1),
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
