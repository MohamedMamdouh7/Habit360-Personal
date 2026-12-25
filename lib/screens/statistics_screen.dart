import 'package:material_ui/material_ui.dart';
import '../data/habit_icons.dart';
import '../l10n/app_strings.dart';
import '../models/habit.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/completion_bar_chart.dart';
import '../widgets/streak_calendar.dart';
import 'habit_detail_screen.dart';

/// Habit360-inspired Statistics Screen:
/// - Overall KPI strip (Completion %, Perfect days, Total check-ins)
/// - Week-over-week comparison card
/// - Monthly connected Streak Calendar
/// - Consistency Heatmap (last 16 weeks)
/// - Streak Milestones badges (7, 21, 30, 100 days)
/// - Vertical capsule "Habits completion graph" with habit icons
/// - Per-habit progress breakdown cards
class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key, required this.state});

  final AppState state;

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  DateTime _visibleMonth =
      DateTime(DateTime.now().year, DateTime.now().month, 1);

  void _openHabitDetail(Habit habit) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HabitDetailScreen(
          state: widget.state,
          habitId: habit.id,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final active = widget.state.activeHabits;
    final overallPct = (widget.state.overallCompletionRate * 100).round();
    final perfectDays = widget.state.perfectDaysInMonth(_visibleMonth);
    final totalCheckIns = widget.state.totalCheckInsAllHabits;
    final thisWeekPct = (widget.state.thisWeekCompletionRate * 100).round();
    final lastWeekPct = (widget.state.lastWeekCompletionRate * 100).round();
    final weekDelta = thisWeekPct - lastWeekPct;
    final bestOverall = widget.state.bestOverallStreak;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
        children: [
          Center(
            child: Text(
              s.statistics,
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 21,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Summary KPI row
          Row(
            children: [
              Expanded(
                child: _KpiTile(
                  value: '$overallPct%',
                  label: s.overallCompletion,
                  accent: palette.tealAccent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _KpiTile(
                  value: '$perfectDays',
                  label: s.perfectDays,
                  accent: palette.warning,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _KpiTile(
                  value: '$totalCheckIns',
                  label: s.totalCheckins,
                  accent: palette.primaryAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Week-over-week comparison card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: palette.cardBg,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      s.weeklyComparison,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: (weekDelta >= 0
                                ? palette.tealAccent
                                : palette.danger)
                            .withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            weekDelta >= 0
                                ? Icons.trending_up_rounded
                                : Icons.trending_down_rounded,
                            size: 14,
                            color: weekDelta >= 0
                                ? palette.tealAccent
                                : palette.danger,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${weekDelta >= 0 ? '+' : ''}$weekDelta%',
                            style: TextStyle(
                              color: weekDelta >= 0
                                  ? palette.tealAccent
                                  : palette.danger,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _WeekCompareBar(
                  label: s.thisWeek,
                  pct: thisWeekPct,
                  color: palette.tealAccent,
                ),
                const SizedBox(height: 8),
                _WeekCompareBar(
                  label: s.lastWeek,
                  pct: lastWeekPct,
                  color: palette.primaryAccent,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Weekly Review card (Top habit & habit needing focus)
          if (widget.state.topHabitForReview != null) ...[
            Builder(builder: (context) {
              final top = widget.state.topHabitForReview!;
              final weak = widget.state.weakestHabitForReview;
              final topPct =
                  (widget.state.statsForHabit(top).completionRate * 100).round();
              final weakPct = weak != null
                  ? (widget.state.statsForHabit(weak).completionRate * 100)
                      .round()
                  : 0;
              return Container(
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: palette.cardBg,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          size: 18,
                          color: palette.warning,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          s.weeklyReviewTitle,
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: palette.tealAccent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.bestHabitLabel,
                                  style: TextStyle(
                                    color: palette.tealAccent,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${top.title} ($topPct%)',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: palette.textPrimary,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (weak != null) ...[
                          const SizedBox(width: 8),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: palette.warning.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.needsFocusLabel,
                                    style: TextStyle(
                                      color: palette.warning,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${weak.title} ($weakPct%)',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: palette.textPrimary,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              );
            }),
          ],

          // Streak Milestones Badges (7, 21, 30, 100 days)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: palette.cardBg,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.milestones,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    (7, Icons.local_fire_department_rounded, Color(0xFFFFB74D)),
                    (21, Icons.workspace_premium_rounded, Color(0xFF00C9A7)),
                    (30, Icons.military_tech_rounded, Color(0xFF6C72FF)),
                    (100, Icons.emoji_events_rounded, Color(0xFFF28AB2)),
                  ].map((m) {
                    final (days, icon, color) = m;
                    final unlocked = bestOverall >= days;
                    return Expanded(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: unlocked
                              ? color.withValues(alpha: 0.16)
                              : palette.scaffoldBg.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: unlocked
                                ? color.withValues(alpha: 0.55)
                                : Colors.transparent,
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              icon,
                              size: 26,
                              color: unlocked
                                  ? color
                                  : palette.textMuted.withValues(alpha: 0.45),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              s.milestoneDays(days),
                              style: TextStyle(
                                color: unlocked
                                    ? palette.textPrimary
                                    : palette.textMuted,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Monthly Streak Calendar
          StreakCalendar(
            month: _visibleMonth,
            firstDayOfWeek: widget.state.firstDayOfWeek,
            onMonthChanged: (m) => setState(() => _visibleMonth = m),
            statusForDay: widget.state.dayStatus,
          ),
          const SizedBox(height: 14),

          // GitHub-style Consistency Heatmap (last 16 weeks)
          _ConsistencyHeatmap(state: widget.state),
          const SizedBox(height: 14),

          // Vertical Capsule Habits Completion Graph
          if (active.isNotEmpty) ...[
            CompletionBarChart(
              habits: active,
              state: widget.state,
              onOpenHabit: _openHabitDetail,
            ),
            const SizedBox(height: 18),

            // Per-habit breakdown cards
            ...active.map((habit) {
              final stats = widget.state.statsForHabit(habit);
              final pct = (stats.completionRate * 100).round();
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  onTap: () => _openHabitDetail(habit),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: palette.cardBg,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: habit.color.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Icon(
                                iconDataForKey(habit.iconKey),
                                color: habit.color,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    habit.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: palette.textPrimary,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${s.bestStreak}: ${s.streakDays(stats.bestStreak)} · ${stats.totalCompletions}×',
                                    style: TextStyle(
                                      color: palette.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '$pct%',
                              style: TextStyle(
                                color: habit.color,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: stats.completionRate,
                            minHeight: 5,
                            backgroundColor:
                                habit.color.withValues(alpha: 0.14),
                            valueColor: AlwaysStoppedAnimation(habit.color),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _WeekCompareBar extends StatelessWidget {
  const _WeekCompareBar({
    required this.label,
    required this.pct,
    required this.color,
  });

  final String label;
  final int pct;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      children: [
        SizedBox(
          width: 96,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 12.5,
            ),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (pct / 100.0).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: palette.divider.withValues(alpha: 0.55),
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 40,
          child: Text(
            '$pct%',
            textAlign: TextAlign.end,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _ConsistencyHeatmap extends StatelessWidget {
  const _ConsistencyHeatmap({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final today = dateOnly(DateTime.now());
    const weeks = 16;
    final endWeekStart =
        startOfWeek(today, firstDayOfWeek: state.firstDayOfWeek);
    final firstDay = endWeekStart.subtract(const Duration(days: (weeks - 1) * 7));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.yearHeatmap,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true,
            child: Row(
              children: List.generate(weeks, (w) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2.2),
                  child: Column(
                    children: List.generate(7, (d) {
                      final date = firstDay.add(Duration(days: w * 7 + d));
                      final isFuture = date.isAfter(today);
                      final status = state.dayStatus(date);
                      final intensity = state.dayCompletionIntensity(date);
                      Color cellColor;
                      if (isFuture) {
                        cellColor = palette.divider.withValues(alpha: 0.22);
                      } else if (status == DayStatus.skipped) {
                        cellColor = const Color(0xFF56CCF2).withValues(alpha: 0.65);
                      } else if (intensity <= 0) {
                        cellColor = palette.divider.withValues(alpha: 0.50);
                      } else if (intensity < 0.4) {
                        cellColor = palette.tealAccent.withValues(alpha: 0.30);
                      } else if (intensity < 0.75) {
                        cellColor = palette.tealAccent.withValues(alpha: 0.62);
                      } else {
                        cellColor = palette.tealAccent;
                      }
                      return Container(
                        width: 14,
                        height: 14,
                        margin: const EdgeInsets.symmetric(vertical: 2.2),
                        decoration: BoxDecoration(
                          color: cellColor,
                          borderRadius: BorderRadius.circular(3.5),
                        ),
                      );
                    }),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.value,
    required this.label,
    required this.accent,
  });

  final String value;
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: palette.isLight
              ? palette.divider
              : Colors.white.withValues(alpha: 0.04),
        ),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: accent,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
