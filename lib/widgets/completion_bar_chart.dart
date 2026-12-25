import 'package:material_ui/material_ui.dart';
import '../data/habit_icons.dart';
import '../l10n/app_strings.dart';
import '../models/habit.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

/// Habit360-style vertical capsule completion bar chart with habit icons below.
class CompletionBarChart extends StatefulWidget {
  const CompletionBarChart({
    super.key,
    required this.habits,
    required this.state,
    this.onOpenHabit,
  });

  final List<Habit> habits;
  final AppState state;
  final ValueChanged<Habit>? onOpenHabit;

  @override
  State<CompletionBarChart> createState() => _CompletionBarChartState();
}

class _CompletionBarChartState extends State<CompletionBarChart> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);

    if (widget.habits.isEmpty) {
      return const SizedBox.shrink();
    }

    final safeIndex = _selectedIndex.clamp(0, widget.habits.length - 1);
    final selectedHabit = widget.habits[safeIndex];
    final selectedRate =
        (widget.state.statsForHabit(selectedHabit).completionRate * 100)
            .round();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                s.habitsCompletionGraph,
                style: TextStyle(
                  color: palette.textSecondary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (widget.onOpenHabit != null)
                GestureDetector(
                  onTap: () => widget.onOpenHabit!(selectedHabit),
                  child: Icon(
                    Icons.open_in_new_rounded,
                    size: 16,
                    color: palette.textMuted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          // Highlighted habit header (matching "Meditation 87%" in Habit360)
          Text(
            selectedHabit.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '$selectedRate%',
            style: TextStyle(
              color: selectedHabit.color,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 170,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(widget.habits.length, (i) {
                  final h = widget.habits[i];
                  final rate = widget.state.statsForHabit(h).completionRate;
                  final isSelected = i == safeIndex;

                  return GestureDetector(
                    onTap: () => setState(() => _selectedIndex = i),
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      width: 58,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          SizedBox(
                            height: 124,
                            width: 14,
                            child: Stack(
                              alignment: Alignment.bottomCenter,
                              children: [
                                // Background pill track
                                Container(
                                  width: isSelected ? 12 : 9,
                                  height: 124,
                                  decoration: BoxDecoration(
                                    color: palette.divider.withValues(alpha: 0.65),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                // Filled colored bar
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 350),
                                  curve: Curves.easeOutCubic,
                                  width: isSelected ? 12 : 9,
                                  height: (124 * rate).clamp(8.0, 124.0),
                                  decoration: BoxDecoration(
                                    color: h.color,
                                    borderRadius: BorderRadius.circular(10),
                                    boxShadow: isSelected
                                        ? [
                                            BoxShadow(
                                              color: h.color
                                                  .withValues(alpha: 0.45),
                                              blurRadius: 10,
                                            ),
                                          ]
                                        : null,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? h.color.withValues(alpha: 0.18)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              iconDataForKey(h.iconKey),
                              size: 20,
                              color: isSelected
                                  ? h.color
                                  : h.color.withValues(alpha: 0.72),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
