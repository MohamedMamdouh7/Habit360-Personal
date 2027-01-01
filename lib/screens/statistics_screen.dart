import 'package:material_ui/material_ui.dart';
import '../data/habit_icons.dart';
import '../data/report_exporter.dart';
import '../l10n/app_strings.dart';
import '../l10n/app_strings_v2.dart';
import '../l10n/app_strings_v3.dart';
import '../models/habit.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/completion_bar_chart.dart';
import '../widgets/share_stats_card.dart';
import '../widgets/streak_calendar.dart';
import '../widgets/tab_header_bar.dart';
import 'habit_detail_screen.dart';

/// Habit360-inspired Statistics Screen:
/// - Overall KPI strip (Completion %, Avg Habit Score, Perfect days, Check-ins)
/// - Monthly Recap card + Shareable image + CSV/PDF report export
/// - Total Reps & Adhkar summary (month + all-time)
/// - Shareable Achievement Card button
/// - Week-over-week & Month-over-month comparisons
/// - Best & Weakest weekday insights
/// - Combined Quit savings + Top Slip Triggers
/// - Monthly connected Streak Calendar + 16w/365d Consistency Heatmap
/// - Streak Milestones badges (7, 21, 30, 100 days)
/// - Vertical capsule "Habits completion graph" with habit icons
/// - Per-habit progress breakdown cards with Habit Score %
class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key, required this.state});

  final AppState state;

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  DateTime _visibleMonth =
      DateTime(DateTime.now().year, DateTime.now().month, 1);
  bool _fullYearHeatmap = false;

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
    final avgScore = widget.state.averageHabitScore;
    final perfectDays = widget.state.perfectDaysInMonth(_visibleMonth);
    final totalCheckIns = widget.state.totalCheckInsAllHabits;
    final thisWeekPct = (widget.state.thisWeekCompletionRate * 100).round();
    final lastWeekPct = (widget.state.lastWeekCompletionRate * 100).round();
    final weekDelta = thisWeekPct - lastWeekPct;
    final prevMonth = DateTime(_visibleMonth.year, _visibleMonth.month - 1, 1);
    final thisMonthPct =
        (widget.state.monthCompletionRate(_visibleMonth) * 100).round();
    final lastMonthPct =
        (widget.state.monthCompletionRate(prevMonth) * 100).round();
    final (bestDay, weakDay) = widget.state.overallWeekdayInsights;
    final totalMoneySaved = widget.state.totalMoneySavedAllHabits;
    final totalMinsSaved = widget.state.totalMinutesSavedAllHabits;
    final triggerCounts = widget.state.slipTriggerCounts();
    final bestOverall = widget.state.bestOverallStreak;
    final monthReps = widget.state.totalRepsInMonth(_visibleMonth);
    final allTimeReps = widget.state.totalRepsAllTime;
    final monthFocusMins = widget.state.focusMinutesInMonth(_visibleMonth);
    final bestHabit = widget.state.bestHabitInMonth(_visibleMonth);
    final countedHabits = active
        .where((h) => h.goalKind == HabitGoalKind.build && h.dailyTargetCount > 1)
        .toList();

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          TabHeaderBar(
            title: s.statistics,
            trailing: IconButton(
              tooltip: s.shareCardBtn,
              icon: Icon(Icons.share_rounded, color: palette.tealAccent),
              onPressed: () => showShareStatsSheet(context, widget.state),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
              children: [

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
              const SizedBox(width: 8),
              Expanded(
                child: _KpiTile(
                  value: '$avgScore%',
                  label: s.avgHabitScore,
                  accent: const Color(0xFF38A5FF),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _KpiTile(
                  value: '$perfectDays',
                  label: s.perfectDays,
                  accent: palette.warning,
                ),
              ),
              const SizedBox(width: 8),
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

          // Monthly Recap Card
          Builder(builder: (context) {
            final monthName =
                '${s.monthShort(_visibleMonth.month)} ${_visibleMonth.year}';
            return Container(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    palette.primaryAccent.withValues(alpha: 0.22),
                    palette.cardBg,
                    palette.tealAccent.withValues(alpha: 0.14),
                  ],
                ),
                border: Border.all(
                  color: palette.tealAccent.withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.auto_graph_rounded,
                        color: palette.tealAccent,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${s.monthlyRecapTitle} · $monthName',
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        '$thisMonthPct%',
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          color: palette.tealAccent,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      _RecapChip(
                        icon: Icons.local_fire_department_rounded,
                        color: palette.warning,
                        label: '${s.bestStreak}: ${s.streakDays(bestOverall)}',
                      ),
                      _RecapChip(
                        icon: Icons.timer_outlined,
                        color: const Color(0xFF38A5FF),
                        label:
                            '${s.focusTitle}: ${s.minutesShort(monthFocusMins)}',
                      ),
                      _RecapChip(
                        icon: Icons.repeat_rounded,
                        color: palette.tealAccent,
                        label: '${s.thisMonthShort}: $monthReps',
                      ),
                      if (bestHabit != null)
                        _RecapChip(
                          icon: Icons.emoji_events_rounded,
                          color: palette.primaryAccent,
                          label: '${s.bestHabitLabel}: ${bestHabit.title}',
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      onPressed: () =>
                          showShareStatsSheet(context, widget.state),
                      icon: const Icon(Icons.share_rounded, size: 18),
                      label: Text(s.shareRecapBtn),
                    ),
                  ),
                ],
              ),
            );
          }),

          // Total Reps & Adhkar Card
          if (countedHabits.isNotEmpty)
            Container(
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
                        Icons.fingerprint_rounded,
                        color: palette.tealAccent,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          s.totalRepsTitle,
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _KpiTile(
                          value: '$monthReps',
                          label: s.thisMonthShort,
                          accent: palette.tealAccent,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _KpiTile(
                          value: '$allTimeReps',
                          label: s.allTimeShort,
                          accent: palette.primaryAccent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...countedHabits.map((h) {
                    final mCount =
                        widget.state.habitRepsInMonth(h, _visibleMonth);
                    final allCount = widget.state.habitTotalRepsAllTime(h);
                    return Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        children: [
                          Icon(
                            iconDataForKey(h.iconKey),
                            size: 16,
                            color: h.color,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              h.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: palette.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            '$mCount / $allCount',
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              color: palette.textSecondary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),

          // Export Reports Card (CSV & Arabic RTL PDF)
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: palette.cardBg,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.exportReportsTitle,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          await ReportExporter.shareCsv(
                            widget.state,
                            _visibleMonth,
                          );
                        },
                        icon: const Icon(Icons.table_chart_outlined, size: 18),
                        label: Text(
                          s.exportCsvBtn,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () async {
                          final ok = await ReportExporter.sharePdf(
                            widget.state,
                            _visibleMonth,
                          );
                          if (!ok && context.mounted) {
                            ScaffoldMessenger.of(context)
                              ..clearSnackBars()
                              ..showSnackBar(
                                SnackBar(
                                  duration: const Duration(seconds: 3),
                                  persist: false,
                                  content: Text(s.exportPdfFailed),
                                ),
                              );
                          }
                        },
                        icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                        label: Text(
                          s.exportPdfBtn,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Weekday insights card
          if (bestDay != null) ...[
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: palette.cardBg,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.weekdayInsightsTitle,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: palette.tealAccent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.bestDayLabel,
                                style: TextStyle(
                                  color: palette.tealAccent,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                s.weekdayFullName(bestDay),
                                style: TextStyle(
                                  color: palette.textPrimary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (weakDay != null) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: palette.warning.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.weakestDayLabel,
                                  style: TextStyle(
                                    color: palette.warning,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  s.weekdayFullName(weakDay),
                                  style: TextStyle(
                                    color: palette.textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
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
            ),
          ],

          // Combined Quit Savings + Top Slip Triggers
          if (totalMoneySaved > 0 || totalMinsSaved > 0 || triggerCounts.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: palette.cardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: palette.tealAccent.withValues(alpha: 0.25),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.savings_outlined,
                          color: palette.tealAccent, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        s.combinedQuitSavings,
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  if (totalMoneySaved > 0 || totalMinsSaved > 0) ...[
                    const SizedBox(height: 8),
                    Text(
                      [
                        if (totalMoneySaved > 0)
                          s.moneyEgp(totalMoneySaved.toStringAsFixed(0)),
                        if (totalMinsSaved > 0) s.minutesShort(totalMinsSaved),
                      ].join('  ·  '),
                      style: TextStyle(
                        color: palette.tealAccent,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                  if (triggerCounts.isNotEmpty) ...[
                    const Divider(height: 18),
                    Text(
                      s.slipTriggersChartTitle,
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: (triggerCounts.entries.toList()
                            ..sort((a, b) => b.value.compareTo(a.value)))
                          .map((e) => Chip(
                                avatar: CircleAvatar(
                                  backgroundColor:
                                      palette.danger.withValues(alpha: 0.22),
                                  child: Text(
                                    '${e.value}',
                                    style: TextStyle(
                                      color: palette.danger,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                label: Text(s.slipTriggerName(e.key)),
                              ))
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
          ],

          // Month vs Month comparison
          Container(
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: palette.cardBg,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.monthlyComparison,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                _WeekCompareBar(
                  label: s.thisMonth,
                  pct: thisMonthPct,
                  color: palette.tealAccent,
                ),
                const SizedBox(height: 8),
                _WeekCompareBar(
                  label: s.lastMonth,
                  pct: lastMonthPct,
                  color: palette.primaryAccent,
                ),
              ],
            ),
          ),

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
                    Expanded(
                      child: Text(
                        s.weeklyComparison,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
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
                            textDirection: TextDirection.ltr,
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

          // GitHub-style Consistency Heatmap (16 weeks / full 365-day year toggle)
          _ConsistencyHeatmap(
            state: widget.state,
            fullYear: _fullYearHeatmap,
            onToggle: (v) => setState(() => _fullYearHeatmap = v),
          ),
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
                                    '${s.habitScoreLabel}: ${stats.habitScore}% · ${s.bestStreak}: ${s.streakDays(stats.bestStreak)} · ${stats.totalCompletions}×',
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
          ),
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
  const _ConsistencyHeatmap({
    required this.state,
    required this.fullYear,
    required this.onToggle,
  });

  final AppState state;
  final bool fullYear;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final today = state.logicalToday();
    final weeks = fullYear ? 52 : 16;
    final endWeekStart =
        startOfWeek(today, firstDayOfWeek: state.firstDayOfWeek);
    final firstDay = endWeekStart.subtract(Duration(days: (weeks - 1) * 7));

    return Container(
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
              Expanded(
                child: Text(
                  s.yearHeatmap,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                style: ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                segments: [
                  ButtonSegment(value: false, label: Text(s.weeks16Label)),
                  ButtonSegment(value: true, label: Text(s.fullYearLabel)),
                ],
                selected: {fullYear},
                onSelectionChanged: (set) => onToggle(set.first),
              ),
            ],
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

class _RecapChip extends StatelessWidget {
  const _RecapChip({
    required this.icon,
    required this.color,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
