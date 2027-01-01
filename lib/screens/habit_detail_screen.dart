import 'package:material_ui/material_ui.dart';
import '../data/habit_icons.dart';
import '../l10n/app_strings.dart';
import '../l10n/app_strings_v2.dart';
import '../l10n/app_strings_v3.dart';
import '../models/habit.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/habit_card.dart';
import '../widgets/streak_calendar.dart';
import 'counter_screen.dart';
import 'habit_editor_screen.dart';

/// Habit360 Habit Detail Screen with:
/// - Circular progress ring with habit icon, completion % & Habit Score
/// - Interval next-due / overdue badge, Pause/Resume & Snooze actions
/// - "Days since started", "Current streak", "Best streak", "Total times done"
/// - Best/Weakest weekday insights & Quit slip trigger counts
/// - Daily note editor for the selected date
/// - Interactive monthly StreakCalendar (full / partial / skipped freeze)
/// - Auto-dismissing Undo SnackBar on delete (moves to 30-day Trash)
class HabitDetailScreen extends StatefulWidget {
  const HabitDetailScreen({
    super.key,
    required this.state,
    required this.habitId,
  });

  final AppState state;
  final String habitId;

  @override
  State<HabitDetailScreen> createState() => _HabitDetailScreenState();
}

class _HabitDetailScreenState extends State<HabitDetailScreen> {
  DateTime _visibleMonth =
      DateTime(DateTime.now().year, DateTime.now().month, 1);

  Future<void> _editNoteDialog(Habit habit, DateTime date) async {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final controller = TextEditingController(
      text: widget.state.noteForDate(habit.id, date),
    );
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: palette.cardBg,
        title: Text(
          '${s.addNote} · ${s.formatDateShort(date)}',
          style: TextStyle(color: palette.textPrimary, fontSize: 16),
        ),
        content: TextField(
          controller: controller,
          maxLines: 4,
          autofocus: true,
          style: TextStyle(color: palette.textPrimary),
          decoration: InputDecoration(
            hintText: s.noteHint,
            hintStyle: TextStyle(color: palette.textMuted),
            filled: true,
            fillColor: palette.scaffoldBg,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.save),
          ),
        ],
      ),
    );
    if (saved == true) {
      await widget.state.setNoteForDate(habit.id, date, controller.text);
    }
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);

    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final match = widget.state.habits.where((h) => h.id == widget.habitId);
        if (match.isEmpty) {
          return Scaffold(
            appBar: AppBar(),
            body: const SizedBox.shrink(),
          );
        }
        final habit = match.first;
        final stats = widget.state.statsForHabit(habit);
        final pct = (stats.completionRate * 100).round();
        final isQuit = habit.goalKind == HabitGoalKind.quit;
        final selectedDate = widget.state.selectedDate;
        final currentNote = widget.state.noteForDate(habit.id, selectedDate);
        final isSkipped = widget.state.isSkippedOnDate(habit, selectedDate);
        final scheduleLabel = s.scheduleLabelForHabit(habit);

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.chevron_left_rounded, size: 28),
              onPressed: () => Navigator.of(context).pop(),
            ),
            actions: [
              IconButton(
                tooltip: habit.paused ? s.resumeHabit : s.pauseHabit,
                icon: Icon(
                  habit.paused
                      ? Icons.play_circle_outline_rounded
                      : Icons.pause_circle_outline_rounded,
                  color: habit.paused ? palette.warning : palette.textMuted,
                ),
                onPressed: () => widget.state.togglePauseHabit(habit.id),
              ),
              IconButton(
                tooltip: s.skipAction,
                icon: Icon(
                  Icons.ac_unit_rounded,
                  color: isSkipped ? HabitCard.freezeColor : palette.textMuted,
                ),
                onPressed: () async {
                  final prev =
                      await widget.state.toggleSkipHabit(habit, selectedDate);
                  if (prev == null && context.mounted) {
                    ScaffoldMessenger.of(context)
                      ..clearSnackBars()
                      ..showSnackBar(
                        SnackBar(
                          duration: const Duration(seconds: 3),
                          persist: false,
                          content: Text(s.freezeQuotaReached),
                        ),
                      );
                  }
                },
              ),
              IconButton(
                tooltip: s.editHabit,
                icon: const Icon(Icons.edit_outlined),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => HabitEditorScreen(
                        state: widget.state,
                        existingHabit: habit,
                      ),
                    ),
                  );
                },
              ),
              PopupMenuButton<String>(
                color: palette.cardElevated,
                onSelected: (value) async {
                  if (value == 'snooze') {
                    await widget.state.snoozeHabitToTomorrow(habit, selectedDate);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context)
                        ..clearSnackBars()
                        ..showSnackBar(
                          SnackBar(
                            duration: const Duration(seconds: 3),
                            persist: false,
                            content: Text(s.snoozedDone),
                          ),
                        );
                    }
                  } else if (value == 'archive') {
                    await widget.state.toggleArchiveHabit(habit.id);
                    if (context.mounted) Navigator.of(context).pop();
                  } else if (value == 'delete') {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        backgroundColor: palette.cardBg,
                        title: Text(
                          s.deleteConfirmTitle,
                          style: TextStyle(color: palette.textPrimary),
                        ),
                        content: Text(
                          s.deleteConfirmBody,
                          style: TextStyle(color: palette.textSecondary),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(false),
                            child: Text(s.cancel),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: palette.danger,
                            ),
                            onPressed: () => Navigator.of(ctx).pop(true),
                            child: Text(s.deleteHabit),
                          ),
                        ],
                      ),
                    );
                    if (confirmed == true) {
                      final snapshot =
                          await widget.state.deleteHabitWithUndo(habit.id);
                      if (context.mounted) {
                        final messenger = ScaffoldMessenger.of(context);
                        Navigator.of(context).pop();
                        if (snapshot != null) {
                          messenger.clearSnackBars();
                          messenger.showSnackBar(
                            SnackBar(
                              duration: const Duration(seconds: 3),
                              persist: false,
                              content: Text(s.habitDeleted),
                              action: SnackBarAction(
                                label: s.undo,
                                textColor: palette.tealAccent,
                                onPressed: () => widget.state.restoreHabit(
                                  snapshot.$1,
                                  snapshot.$2,
                                  snapshot.$3,
                                ),
                              ),
                            ),
                          );
                        }
                      }
                    }
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'archive',
                    child: Row(
                      children: [
                        Icon(
                          habit.archived
                              ? Icons.unarchive_outlined
                              : Icons.archive_outlined,
                          size: 18,
                          color: palette.textPrimary,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          habit.archived ? s.unarchiveHabit : s.archiveHabit,
                          style: TextStyle(color: palette.textPrimary),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: palette.danger,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          s.deleteHabit,
                          style: TextStyle(color: palette.danger),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
            children: [
              // Top Hero Row
              Row(
                children: [
                  SizedBox(
                    width: 82,
                    height: 82,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 82,
                          height: 82,
                          child: CircularProgressIndicator(
                            value: stats.completionRate,
                            strokeWidth: 4.5,
                            backgroundColor: habit.color.withValues(alpha: 0.16),
                            valueColor: AlwaysStoppedAnimation(habit.color),
                            strokeCap: StrokeCap.round,
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              iconDataForKey(habit.iconKey),
                              color: habit.color,
                              size: 24,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '$pct%',
                              style: TextStyle(
                                color: palette.textPrimary,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          habit.title,
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                              Icons.repeat_rounded,
                              size: 15,
                              color: palette.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                scheduleLabel,
                                style: TextStyle(
                                  color: palette.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (habit.category.isNotEmpty || habit.paused || stats.nextDueDate != null) ...[
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              if (habit.category.isNotEmpty)
                                _MiniBadge(
                                  text: s.categoryName(habit.category),
                                  color: palette.primaryAccent,
                                ),
                              if (habit.paused)
                                _MiniBadge(
                                  text: s.pausedBadge,
                                  color: palette.warning,
                                ),
                              if (stats.nextDueDate != null)
                                _MiniBadge(
                                  text: s.nextDueLabel(
                                    stats.nextDueDate,
                                    stats.overdueDays,
                                    widget.state.logicalToday(),
                                  ),
                                  color: stats.overdueDays > 0
                                      ? palette.danger
                                      : palette.tealAccent,
                                ),
                              _MiniBadge(
                                text: '${s.habitScoreLabel}: ${stats.habitScore}%',
                                color: habit.color,
                              ),
                            ],
                          ),
                        ],
                        if (habit.prayerReminder != null) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                Icons.mosque_outlined,
                                size: 15,
                                color: palette.tealAccent,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  habit.prayerReminder!.label(widget.state.isAr),
                                  style: TextStyle(
                                    color: palette.tealAccent,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (habit.hasReminder) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                Icons.notifications_active_rounded,
                                size: 15,
                                color: palette.warning,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                s.remindersAt(
                                  habit.allReminders
                                      .map((r) => s.formatTime(r.$1, r.$2))
                                      .join(' · '),
                                ),
                                style: TextStyle(
                                  color: palette.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (stats.skippedDays > 0) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.ac_unit_rounded,
                                size: 14,
                                color: HabitCard.freezeColor,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                s.skippedDaysCount(stats.skippedDays),
                                style: const TextStyle(
                                  color: HabitCard.freezeColor,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              if (habit.goalKind == HabitGoalKind.build &&
                  (habit.dailyTargetCount > 1 ||
                      habit.dhikrText.trim().isNotEmpty ||
                      habit.hasDhikrSequence)) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: palette.cardBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: habit.color.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (habit.dhikrText.trim().isNotEmpty) ...[
                        Text(
                          habit.dhikrText.trim(),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 16.5,
                            height: 1.6,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (habit.hasDhikrSequence) ...[
                        ...habit.dhikrSteps.map(
                          (st) => Padding(
                            padding: const EdgeInsets.only(bottom: 5),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.circle,
                                  size: 7,
                                  color: habit.color,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    st.text,
                                    style: TextStyle(
                                      color: palette.textPrimary,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Text(
                                  '×${st.target}',
                                  textDirection: TextDirection.ltr,
                                  style: TextStyle(
                                    color: habit.color,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      if (habit.dailyTargetCount > 1 ||
                          habit.hasDhikrSequence) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: habit.color.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              Column(
                                children: [
                                  Text(
                                    '${widget.state.habitRepsInMonth(habit, _visibleMonth)}',
                                    style: TextStyle(
                                      color: habit.color,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    s.thisMonthShort,
                                    style: TextStyle(
                                      color: palette.textSecondary,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                              Column(
                                children: [
                                  Text(
                                    '${widget.state.habitTotalRepsAllTime(habit)}',
                                    style: TextStyle(
                                      color: habit.color,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    s.allTimeShort,
                                    style: TextStyle(
                                      color: palette.textSecondary,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: habit.color,
                          foregroundColor: palette.isLight
                              ? Colors.white
                              : const Color(0xFF0A141E),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () {
                          Navigator.of(context).push<bool>(
                            MaterialPageRoute<bool>(
                              builder: (_) => CounterScreen(
                                state: widget.state,
                                habit: habit,
                                date: selectedDate,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.play_arrow_rounded, size: 22),
                        label: Text(
                          s.openCounterBtn,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // Best / Weakest weekday insights for this habit
              if (stats.bestWeekday != null) ...[
                Row(
                  children: [
                    Expanded(
                      child: _MiniInsightCard(
                        label: s.bestDayLabel,
                        value: s.weekdayFullName(stats.bestWeekday!),
                        color: palette.tealAccent,
                      ),
                    ),
                    if (stats.weakestWeekday != null) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MiniInsightCard(
                          label: s.weakestDayLabel,
                          value: s.weekdayFullName(stats.weakestWeekday!),
                          color: palette.warning,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
              ],

              // Daily Note Card
              Material(
                color: palette.cardBg,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  onTap: () => _editNoteDialog(habit, selectedDate),
                  borderRadius: BorderRadius.circular(18),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Icon(
                          Icons.sticky_note_2_outlined,
                          color: currentNote.isNotEmpty
                              ? palette.warning
                              : palette.textMuted,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${s.addNote} · ${s.formatDateShort(selectedDate)}',
                                style: TextStyle(
                                  color: palette.textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                currentNote.isEmpty ? s.noteHint : currentNote,
                                style: TextStyle(
                                  color: currentNote.isEmpty
                                      ? palette.textMuted
                                      : palette.textPrimary,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.edit_outlined,
                          size: 18,
                          color: palette.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Quit habit money & time saved card
              if (isQuit &&
                  (habit.dailySavedMoney > 0 ||
                      habit.dailySavedMinutes > 0)) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: palette.tealAccent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: palette.tealAccent.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.savings_outlined,
                        color: palette.tealAccent,
                        size: 32,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.totalSavedTitle,
                              style: TextStyle(
                                color: palette.textSecondary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              [
                                if (habit.dailySavedMoney > 0)
                                  s.moneyEgp(
                                    widget.state
                                        .totalMoneySaved(habit)
                                        .toStringAsFixed(0),
                                  ),
                                if (habit.dailySavedMinutes > 0)
                                  s.minutesShort(
                                    widget.state.totalMinutesSaved(habit),
                                  ),
                              ].join('  ·  '),
                              style: TextStyle(
                                color: palette.tealAccent,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Routine sub-steps interactive checklist
              if (habit.subtasks.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: palette.cardBg,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${s.subtasksTitle} (${widget.state.completedSubtasksCount(habit, selectedDate)}/${habit.subtasks.length})',
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...List.generate(habit.subtasks.length, (idx) {
                        final done = widget.state.isSubtaskDone(
                          habit.id,
                          selectedDate,
                          idx,
                        );
                        return InkWell(
                          onTap: () => widget.state.toggleSubtask(
                            habit,
                            selectedDate,
                            idx,
                          ),
                          borderRadius: BorderRadius.circular(10),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 7),
                            child: Row(
                              children: [
                                Icon(
                                  done
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked_rounded,
                                  color: done
                                      ? palette.tealAccent
                                      : palette.textMuted,
                                  size: 22,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    habit.subtasks[idx],
                                    style: TextStyle(
                                      color: done
                                          ? palette.textMuted
                                          : palette.textPrimary,
                                      fontSize: 14,
                                      decoration: done
                                          ? TextDecoration.lineThrough
                                          : TextDecoration.none,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],

              // Card 1: Days since started
              _WideStatCard(
                title: s.daysSinceStarted,
                subtitle: s.daysSinceStartedDesc(
                  s.formatDateShort(habit.createdAt),
                ),
                value: '${stats.daysSinceStarted}',
                unit: s.t('days', 'يوم'),
                icon: Icons.calendar_today_rounded,
                iconColor: const Color(0xFF38A5FF),
              ),
              const SizedBox(height: 12),

              // Card 2: Current streak
              _WideStatCard(
                title: isQuit ? s.cleanDaysStreak : s.currentStreak,
                subtitle: isQuit ? s.cleanDaysDesc : s.currentStreakDesc,
                value: '${stats.currentStreak}',
                unit: s.t('days', 'يوم'),
                icon: Icons.bolt_rounded,
                iconColor: const Color(0xFFFFD54F),
              ),
              const SizedBox(height: 12),

              // Row: Best streak + Total times done
              Row(
                children: [
                  Expanded(
                    child: _SquareStatCard(
                      icon: Icons.show_chart_rounded,
                      iconColor: const Color(0xFFFF8A80),
                      value: '${stats.bestStreak}',
                      unit: s.t('days', 'يوم'),
                      label: s.bestStreak,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _SquareStatCard(
                      icon: Icons.checklist_rounded,
                      iconColor: const Color(0xFF9C7AFF),
                      value: '${stats.totalCompletions}',
                      unit: '',
                      label: isQuit ? s.totalCleanDays : s.totalTimesDone,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Interactive Monthly Streak Calendar
              StreakCalendar(
                month: _visibleMonth,
                firstDayOfWeek: widget.state.firstDayOfWeek,
                onMonthChanged: (m) => setState(() => _visibleMonth = m),
                statusForDay: (date) {
                  if (widget.state.isSkippedOnDate(habit, date)) {
                    return DayStatus.skipped;
                  }
                  if (widget.state.isCompletedOnDate(habit, date)) {
                    return DayStatus.full;
                  }
                  if (habit.dailyTargetCount > 1 &&
                      widget.state.countForDate(habit.id, date) > 0) {
                    return DayStatus.partial;
                  }
                  return DayStatus.none;
                },
                onTapDay: (date) =>
                    widget.state.toggleHabitDateDirect(habit, date),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  s.tapDateToToggle,
                  style: TextStyle(
                    color: palette.textMuted,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _WideStatCard extends StatelessWidget {
  const _WideStatCard({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.unit,
    required this.icon,
    required this.iconColor,
  });

  final String title;
  final String subtitle;
  final String value;
  final String unit;
  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: palette.isLight
              ? palette.divider
              : Colors.white.withValues(alpha: 0.04),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      value,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      unit,
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Icon(icon, size: 40, color: iconColor),
        ],
      ),
    );
  }
}

class _SquareStatCard extends StatelessWidget {
  const _SquareStatCard({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.unit,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final String value;
  final String unit;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: palette.isLight
              ? palette.divider
              : Colors.white.withValues(alpha: 0.04),
        ),
      ),
      child: Column(
        children: [
          Icon(icon, size: 32, color: iconColor),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (unit.isNotEmpty) ...[
                const SizedBox(width: 4),
                Text(
                  unit,
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 13.5,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _MiniInsightCard extends StatelessWidget {
  const _MiniInsightCard({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

