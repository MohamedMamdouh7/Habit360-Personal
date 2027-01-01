import 'package:material_ui/material_ui.dart';
import '../data/habit_icons.dart';
import '../l10n/app_strings.dart';
import '../l10n/app_strings_v2.dart';
import '../models/habit.dart';
import '../screens/counter_screen.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

/// Signature Habit360 habit card featuring:
/// - Tap check circle to mark Done (or open incremental progress dialog with quick-add chips)
/// - Swipe left/right to choose Done (تم) or Skip / Freeze (تخطي)
/// - Snooze to tomorrow button for pending habits
/// - Quit habit Slip Trigger picker on long-press
/// - Compact view mode & optional tinted gradient card
/// - Auto-dismissing Undo SnackBar (persist: false + clearSnackBars)
class HabitCard extends StatelessWidget {
  const HabitCard({
    super.key,
    required this.habit,
    required this.date,
    required this.state,
    required this.onTapCard,
    this.onCompleted,
    this.enableSwipe = true,
  });

  final Habit habit;
  final DateTime date;
  final AppState state;
  final VoidCallback onTapCard;
  final VoidCallback? onCompleted;
  final bool enableSwipe;

  static const Color freezeColor = Color(0xFF56CCF2);

  Future<void> _showSlipTriggerDialog(BuildContext context) async {
    final palette = context.palette;
    final s = AppStrings.of(context);
    if (state.isSlippedOnDate(habit, date)) {
      await state.toggleSlipHabit(habit, date);
      return;
    }
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: palette.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.slipTriggerTitle,
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: kSlipTriggerKeys.map((k) {
                  return ActionChip(
                    label: Text(s.slipTriggerName(k)),
                    onPressed: () => Navigator.of(ctx).pop(k),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) {
      await state.toggleSlipHabit(habit, date, trigger: picked);
    }
  }

  Future<void> _openCounter(BuildContext context) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CounterScreen(
          state: state,
          habit: habit,
          date: date,
          onCompleted: onCompleted,
        ),
      ),
    );
  }

  Future<void> _showLogProgressDialog(BuildContext context) async {
    final palette = context.palette;
    final current = state.countForDate(habit.id, date);
    final target = habit.dailyTargetCount;
    final remaining = (target - current).clamp(0, target);
    final unit = habit.targetUnit;

    final defaultSteps = habit.quickIncrements.isNotEmpty
        ? habit.quickIncrements
        : (target >= 100
            ? const [10, 50, 100]
            : target >= 20
                ? const [1, 5, 10]
                : const [1, 2, 5]);
    final validSteps =
        defaultSteps.where((v) => v > 0 && v < remaining).toList();

    final messenger = ScaffoldMessenger.of(context);
    final undoColor = palette.tealAccent;
    final currentHabit = habit;
    final currentDate = date;
    final appState = state;
    final completedCb = onCompleted;

    await showDialog<void>(
      context: context,
      builder: (_) => _LogProgressDialog(
        habit: currentHabit,
        date: currentDate,
        state: appState,
        current: current,
        target: target,
        remaining: remaining,
        unit: unit,
        validSteps: validSteps,
        onOpenCounter: () {
          if (context.mounted) _openCounter(context);
        },
        onCompleted: completedCb,
        onShowUndo: (message, undoLabel, prev) {
          messenger
            ..clearSnackBars()
            ..showSnackBar(
              SnackBar(
                duration: const Duration(seconds: 3),
                persist: false,
                content: Text(message),
                action: SnackBarAction(
                  label: undoLabel,
                  textColor: undoColor,
                  onPressed: () => appState.setRawLogValue(
                    currentHabit.id,
                    currentDate,
                    prev,
                  ),
                ),
              ),
            );
        },
      ),
    );
  }

  Future<void> _performToggle(BuildContext context) async {
    if (habit.goalKind == HabitGoalKind.build && habit.dailyTargetCount > 1) {
      await _showLogProgressDialog(context);
      return;
    }

    final s = AppStrings.of(context);
    final wasDone = state.isCompletedOnDate(habit, date);
    state.triggerHaptic(medium: true);
    final prev = await state.toggleOrIncrementHabit(habit, date);
    final nowDone = state.isCompletedOnDate(habit, date);
    if (!wasDone && nowDone) {
      onCompleted?.call();
    }
    if (context.mounted && (nowDone || prev == kSkippedLogValue)) {
      _showUndoSnackBar(
        context,
        message: nowDone ? s.markedDone : s.doneAction,
        undoLabel: s.undo,
        onUndo: () => state.setRawLogValue(habit.id, date, prev),
      );
    }
  }

  Future<void> _performMarkDone(BuildContext context) async {
    final s = AppStrings.of(context);
    final wasDone = state.isCompletedOnDate(habit, date);
    state.triggerHaptic(medium: true);
    final prev = await state.markHabitDone(habit, date);
    if (!wasDone) {
      onCompleted?.call();
    }
    if (context.mounted) {
      _showUndoSnackBar(
        context,
        message: '${habit.title} — ${s.markedDone}',
        undoLabel: s.undo,
        onUndo: () => state.setRawLogValue(habit.id, date, prev),
      );
    }
  }

  Future<void> _performSkip(BuildContext context) async {
    final s = AppStrings.of(context);
    final prev = await state.toggleSkipHabit(habit, date);
    if (prev == null) {
      state.triggerHaptic(heavy: true);
      if (context.mounted) {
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
      return;
    }
    state.triggerHaptic();
    final nowSkipped = state.isSkippedOnDate(habit, date);
    if (context.mounted) {
      _showUndoSnackBar(
        context,
        message: nowSkipped ? s.markedSkipped : s.skippedShort,
        undoLabel: s.undo,
        onUndo: () => state.setRawLogValue(habit.id, date, prev),
      );
    }
  }

  void _showUndoSnackBar(
    BuildContext context, {
    required String message,
    required String undoLabel,
    required VoidCallback onUndo,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 3),
        persist: false,
        content: Text(message),
        action: SnackBarAction(
          label: undoLabel,
          textColor: context.palette.tealAccent,
          onPressed: onUndo,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final completed = state.isCompletedOnDate(habit, date);
    final skipped = state.isSkippedOnDate(habit, date);
    final slipped = state.isSlippedOnDate(habit, date);
    final count = state.countForDate(habit.id, date);
    final ratio = state.progressRatioOnDate(habit, date);
    final stats = state.statsForHabit(habit);
    final hasNote = state.noteForDate(habit.id, date).isNotEmpty;
    final habitColor = skipped ? freezeColor : habit.color;

    final compact = state.compactView;
    final overdueDays = state.overdueDaysForHabit(habit, refDate: state.logicalToday());
    String subtitle;
    Color subtitleColor = palette.textSecondary;

    if (skipped) {
      subtitle = s.skippedFreeze;
      subtitleColor = freezeColor;
    } else if (habit.paused) {
      subtitle = s.pausedBadge;
      subtitleColor = palette.warning;
    } else if (habit.goalKind == HabitGoalKind.quit) {
      if (completed) {
        subtitle = s.cleanDay;
        subtitleColor = palette.tealAccent;
      } else if (slipped) {
        final trig = state.slipTriggerForDate(habit.id, date);
        subtitle = trig != null
            ? '${s.slipped} · ${s.slipTriggerName(trig)}'
            : s.slipped;
        subtitleColor = palette.danger;
      } else {
        subtitle = s.cleanStreakLabel(stats.currentStreak);
      }
      final savedMoney = state.totalMoneySaved(habit);
      if (savedMoney > 0) {
        subtitle = '$subtitle · ${s.moneyEgp(savedMoney.toStringAsFixed(0))}';
      }
    } else if (completed) {
      if (habit.dailyTargetCount > 1) {
        subtitle =
            '${s.completed} · ${s.completedOfTarget(count, habit.dailyTargetCount, habit.targetUnit)}';
      } else if (habit.scheduleType == HabitScheduleType.weekly) {
        final done = state.completionsInWeek(habit, date);
        subtitle =
            '${s.completed} · ${s.periodProgress(done, habit.targetPerPeriod, true)}';
      } else if (habit.scheduleType == HabitScheduleType.monthly) {
        final done = state.completionsInMonth(habit, date);
        subtitle =
            '${s.completed} · ${s.periodProgress(done, habit.targetPerPeriod, false)}';
      } else if (habit.scheduleType == HabitScheduleType.interval) {
        subtitle =
            '${s.completed} · ${s.intervalSummary(habit.intervalValue, habit.intervalUnit)}';
      } else {
        subtitle = s.completed;
      }
      subtitleColor = palette.tealAccent;
    } else if (overdueDays > 0) {
      subtitle = s.nextDueLabel(stats.nextDueDate, overdueDays, state.logicalToday());
      subtitleColor = palette.danger;
    } else if (habit.subtasks.isNotEmpty) {
      final doneSub = state.completedSubtasksCount(habit, date);
      subtitle = '$doneSub / ${habit.subtasks.length} ${s.subtasksTitle}';
    } else if (habit.dailyTargetCount > 1) {
      final left = (habit.dailyTargetCount - count).clamp(0, habit.dailyTargetCount);
      subtitle = count > 0
          ? '${s.completedOfTarget(count, habit.dailyTargetCount, habit.targetUnit)} · ${s.remainingLabel(left, '')}'
          : s.completedOfTarget(count, habit.dailyTargetCount, habit.targetUnit);
    } else if (habit.scheduleType == HabitScheduleType.interval) {
      subtitle = s.intervalSummary(habit.intervalValue, habit.intervalUnit);
      subtitleColor = palette.tealAccent;
    } else if (habit.scheduleType == HabitScheduleType.weekly) {
      final done = state.completionsInWeek(habit, date);
      subtitle = s.periodProgress(done, habit.targetPerPeriod, true);
    } else if (habit.scheduleType == HabitScheduleType.monthly) {
      final done = state.completionsInMonth(habit, date);
      subtitle = s.periodProgress(done, habit.targetPerPeriod, false);
    } else if (habit.hasReminder) {
      subtitle = s.formatTime(habit.reminderHour!, habit.reminderMinute!);
    } else {
      subtitle = _timeLabel(s, habit.timeOfDay);
    }
    if (habit.category.isNotEmpty && !compact) {
      subtitle = '${s.categoryName(habit.category)} · $subtitle';
    }

    final cardContent = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTapCard,
        onLongPress: habit.goalKind == HabitGoalKind.quit
            ? () {
                state.triggerHaptic(medium: true);
                _showSlipTriggerDialog(context);
              }
            : null,
        borderRadius: BorderRadius.circular(18),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            decoration: BoxDecoration(
              color: habit.cardGradient ? null : palette.cardBg,
              gradient: habit.cardGradient
                  ? LinearGradient(
                      begin: AlignmentDirectional.topStart,
                      end: AlignmentDirectional.bottomEnd,
                      colors: [
                        habitColor.withValues(alpha: palette.isLight ? 0.10 : 0.22),
                        palette.cardBg,
                      ],
                    )
                  : null,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: skipped
                    ? freezeColor.withValues(alpha: 0.35)
                    : overdueDays > 0
                        ? palette.danger.withValues(alpha: 0.40)
                        : (palette.isLight
                            ? palette.divider
                            : Colors.white.withValues(alpha: 0.04)),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    compact ? 11 : 14,
                    compact ? 8 : 14,
                    compact ? 11 : 14,
                    compact ? 7 : 12,
                  ),
                  child: Row(
                    children: [
                      // Left rounded icon container
                      Container(
                        width: compact ? 36 : 46,
                        height: compact ? 36 : 46,
                        decoration: BoxDecoration(
                          color: skipped
                              ? freezeColor.withValues(alpha: 0.16)
                              : (palette.isLight
                                  ? habitColor.withValues(alpha: 0.14)
                                  : palette.scaffoldBg.withValues(alpha: 0.72)),
                          borderRadius: BorderRadius.circular(compact ? 11 : 14),
                        ),
                        child: Icon(
                          skipped
                              ? Icons.ac_unit_rounded
                              : iconDataForKey(habit.iconKey),
                          color: habitColor,
                          size: compact ? 19 : 24,
                        ),
                      ),
                      SizedBox(width: compact ? 10 : 14),
                      // Title + Streak + Note indicator + Subtitle
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    habit.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: (completed || skipped)
                                          ? palette.textPrimary
                                              .withValues(alpha: 0.75)
                                          : palette.textPrimary,
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                      decoration: completed
                                          ? TextDecoration.lineThrough
                                          : TextDecoration.none,
                                      decorationColor: palette.textPrimary
                                          .withValues(alpha: 0.65),
                                      decorationThickness: 1.8,
                                    ),
                                  ),
                                ),
                                if (hasNote) ...[
                                  const SizedBox(width: 5),
                                  Icon(
                                    Icons.sticky_note_2_outlined,
                                    size: 14,
                                    color: palette.textMuted,
                                  ),
                                ],
                                if (stats.currentStreak >= 2) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: palette.warning
                                          .withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.local_fire_department_rounded,
                                          size: 13,
                                          color: palette.warning,
                                        ),
                                        const SizedBox(width: 2),
                                        Text(
                                          '${stats.currentStreak}',
                                          style: TextStyle(
                                            color: palette.warning,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                if (skipped) ...[
                                  Icon(
                                    Icons.ac_unit_rounded,
                                    size: 13,
                                    color: freezeColor,
                                  ),
                                  const SizedBox(width: 4),
                                ] else if (habit.goalKind ==
                                    HabitGoalKind.quit) ...[
                                  Icon(
                                    slipped
                                        ? Icons.warning_amber_rounded
                                        : Icons.shield_outlined,
                                    size: 13,
                                    color: slipped
                                        ? palette.danger
                                        : palette.tealAccent,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Flexible(
                                  child: Text(
                                    subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: subtitleColor,
                                      fontSize: 12,
                                      fontWeight: (completed || skipped)
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      if (!completed && !skipped && !compact)
                        IconButton(
                          tooltip: s.snoozeTomorrow,
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          icon: Icon(
                            Icons.snooze_rounded,
                            size: 18,
                            color: palette.textMuted.withValues(alpha: 0.75),
                          ),
                          onPressed: () async {
                            await state.snoozeHabitToTomorrow(habit, date);
                            state.triggerHaptic();
                            if (context.mounted) {
                              _showUndoSnackBar(
                                context,
                                message: '${habit.title} — ${s.snoozedDone}',
                                undoLabel: s.undo,
                                onUndo: () => state.unsnoozeHabit(habit, date),
                              );
                            }
                          },
                        ),
                      const SizedBox(width: 4),
                      _CheckButton(
                        habit: habit,
                        completed: completed,
                        skipped: skipped,
                        slipped: slipped,
                        count: count,
                        accent: palette.tealAccent,
                        habitColor: habitColor,
                        onTap: () => _performToggle(context),
                      ),
                    ],
                  ),
                ),
                // Inline Start Counter bar for pending counted / dhikr / sequence habits
                if (!completed &&
                    !skipped &&
                    habit.goalKind == HabitGoalKind.build &&
                    (habit.dailyTargetCount > 1 ||
                        habit.dhikrText.trim().isNotEmpty ||
                        habit.hasDhikrSequence))
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      compact ? 11 : 14,
                      0,
                      compact ? 11 : 14,
                      compact ? 8 : 10,
                    ),
                    child: Row(
                      children: [
                        if (habit.dhikrText.trim().isNotEmpty)
                          Expanded(
                            child: Text(
                              habit.dhikrText.trim(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: palette.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          )
                        else if (habit.hasDhikrSequence)
                          Expanded(
                            child: Text(
                              '${habit.dhikrSteps.map((st) => '${st.target}').join(' · ')} — ${habit.dhikrSteps.first.text}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: palette.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          )
                        else
                          const Spacer(),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () => _openCounter(context),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: habitColor.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: habitColor.withValues(alpha: 0.45),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.play_arrow_rounded,
                                  size: 16,
                                  color: habitColor,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  s.startCounterBtn,
                                  style: TextStyle(
                                    color: habitColor,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                // Signature Habit360 bottom progress edge bar
                SizedBox(
                  height: 3.5,
                  width: double.infinity,
                  child: Stack(
                    children: [
                      Container(
                        color: habitColor.withValues(alpha: 0.10),
                      ),
                      FractionallySizedBox(
                        widthFactor: ratio,
                        alignment: AlignmentDirectional.centerStart,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOutCubic,
                          decoration: BoxDecoration(
                            color: slipped
                                ? palette.danger
                                : (skipped ? freezeColor : habitColor),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (!enableSwipe) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: cardContent,
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Dismissible(
        key: ValueKey('swipe_${habit.id}_${formatDateKey(date)}'),
        direction: DismissDirection.horizontal,
        dismissThresholds: const {
          DismissDirection.startToEnd: 0.25,
          DismissDirection.endToStart: 0.25,
        },
        confirmDismiss: (direction) async {
          if (direction == DismissDirection.startToEnd) {
            await _performMarkDone(context);
          } else {
            await _performSkip(context);
          }
          return false;
        },
        background: Container(
          alignment: AlignmentDirectional.centerStart,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: palette.tealAccent.withValues(alpha: 0.22),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: palette.tealAccent.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_circle_rounded, color: palette.tealAccent),
              const SizedBox(width: 8),
              Text(
                s.doneAction,
                style: TextStyle(
                  color: palette.tealAccent,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
        secondaryBackground: Container(
          alignment: AlignmentDirectional.centerEnd,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: freezeColor.withValues(alpha: 0.20),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: freezeColor.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                s.skipAction,
                style: const TextStyle(
                  color: freezeColor,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.ac_unit_rounded, color: freezeColor),
            ],
          ),
        ),
        child: cardContent,
      ),
    );
  }

  String _timeLabel(AppStrings s, TimeOfDayGroup group) {
    return switch (group) {
      TimeOfDayGroup.morning => s.morning,
      TimeOfDayGroup.afternoon => s.afternoon,
      TimeOfDayGroup.evening => s.evening,
      TimeOfDayGroup.anytime => s.anytime,
    };
  }
}

class _CheckButton extends StatelessWidget {
  const _CheckButton({
    required this.habit,
    required this.completed,
    required this.skipped,
    required this.slipped,
    required this.count,
    required this.accent,
    required this.habitColor,
    required this.onTap,
  });

  final Habit habit;
  final bool completed;
  final bool skipped;
  final bool slipped;
  final int count;
  final Color accent;
  final Color habitColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    if (skipped) {
      return GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: HabitCard.freezeColor.withValues(alpha: 0.22),
            shape: BoxShape.circle,
            border: Border.all(color: HabitCard.freezeColor, width: 1.8),
          ),
          child: const Icon(
            Icons.ac_unit_rounded,
            color: HabitCard.freezeColor,
            size: 18,
          ),
        ),
      );
    }

    if (completed) {
      return GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: accent,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.30),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Icon(
            Icons.check_rounded,
            color: palette.isLight ? Colors.white : const Color(0xFF0A141E),
            size: 20,
          ),
        ),
      );
    }

    if (habit.goalKind == HabitGoalKind.build && habit.dailyTargetCount > 1) {
      final ratio = (count / habit.dailyTargetCount).clamp(0.0, 1.0);
      final compactLabel = count >= 1000
          ? '${(count / 1000).toStringAsFixed(1)}k'
          : '$count';
      return GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(
                value: ratio,
                strokeWidth: 3.0,
                backgroundColor: palette.divider,
                valueColor: AlwaysStoppedAnimation(habitColor),
              ),
              Text(
                compactLabel,
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: count >= 100 ? 10 : 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: slipped
                ? palette.danger
                : palette.textMuted.withValues(alpha: 0.55),
            width: 2,
          ),
        ),
        child: slipped
            ? Icon(Icons.close_rounded, color: palette.danger, size: 18)
            : null,
      ),
    );
  }
}

class _LogProgressDialog extends StatefulWidget {
  const _LogProgressDialog({
    required this.habit,
    required this.date,
    required this.state,
    required this.current,
    required this.target,
    required this.remaining,
    required this.unit,
    required this.validSteps,
    required this.onOpenCounter,
    required this.onShowUndo,
    this.onCompleted,
  });

  final Habit habit;
  final DateTime date;
  final AppState state;
  final int current;
  final int target;
  final int remaining;
  final String unit;
  final List<int> validSteps;
  final VoidCallback onOpenCounter;
  final void Function(String message, String undoLabel, int prev) onShowUndo;
  final VoidCallback? onCompleted;

  @override
  State<_LogProgressDialog> createState() => _LogProgressDialogState();
}

class _LogProgressDialogState extends State<_LogProgressDialog> {
  final TextEditingController _controller = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final habit = widget.habit;
    final date = widget.date;
    final state = widget.state;
    final current = widget.current;
    final target = widget.target;
    final remaining = widget.remaining;
    final unit = widget.unit;
    final isComplete = remaining == 0;

    return Dialog(
      backgroundColor: palette.cardBg,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 16,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                habit.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              // Current progress pill
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: palette.scaffoldBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Text(
                      s.completedOfTarget(current, target, unit),
                      style: TextStyle(
                        color: habit.color,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: target > 0
                            ? (current / target).clamp(0.0, 1.0)
                            : 0.0,
                        minHeight: 7,
                        backgroundColor: palette.divider,
                        valueColor: AlwaysStoppedAnimation(habit.color),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isComplete
                          ? s.completed
                          : s.remainingLabel(remaining, unit),
                      style: TextStyle(
                        color: isComplete
                            ? palette.tealAccent
                            : palette.textSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (!isComplete) ...[
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    backgroundColor: habit.color.withValues(alpha: 0.16),
                    foregroundColor: habit.color,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  onPressed: () {
                    Navigator.of(context).pop();
                    widget.onOpenCounter();
                  },
                  icon: const Icon(Icons.play_arrow_rounded, size: 20),
                  label: Text(
                    s.openCounterBtn,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 10),
                if (widget.validSteps.isNotEmpty) ...[
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: widget.validSteps.map((step) {
                      return ActionChip(
                        label: Text(
                          '+$step',
                          style: TextStyle(
                            color: habit.color,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        onPressed: () async {
                          final prev =
                              await state.addHabitProgress(habit, date, step);
                          final nowDone = state.isCompletedOnDate(habit, date);
                          state.triggerHaptic(medium: true);
                          if (context.mounted) Navigator.of(context).pop();
                          if (nowDone) widget.onCompleted?.call();
                          final updated = state.countForDate(habit.id, date);
                          final leftAfter = (target - updated).clamp(0, target);
                          widget.onShowUndo(
                            nowDone
                                ? '${habit.title} — ${s.markedDone}'
                                : '${s.completedOfTarget(updated, target, unit)} · ${s.remainingLabel(leftAfter, unit)}',
                            s.undo,
                            prev,
                          );
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                ],
                Text(
                  s.howMuchDonePrompt,
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _controller,
                  autofocus: false,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  onChanged: (_) {
                    if (_errorText != null) {
                      setState(() => _errorText = null);
                    }
                  },
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    hintText: '1 – $remaining',
                    hintTextDirection: TextDirection.ltr,
                    hintStyle: TextStyle(color: palette.textMuted),
                    errorText: _errorText,
                    filled: true,
                    fillColor: palette.scaffoldBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: habit.color, width: 1.8),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final prev =
                        await state.addHabitProgress(habit, date, remaining);
                    state.triggerHaptic(medium: true);
                    if (context.mounted) Navigator.of(context).pop();
                    widget.onCompleted?.call();
                    widget.onShowUndo(
                      '${habit.title} — ${s.markedDone}',
                      s.undo,
                      prev,
                    );
                  },
                  icon: Icon(
                    Icons.done_all_rounded,
                    color: palette.tealAccent,
                    size: 18,
                  ),
                  label: Text(
                    '${s.completeRemainingBtn} ($remaining)',
                    style: TextStyle(color: palette.tealAccent),
                  ),
                ),
              ],
              if (current > 0) ...[
                const SizedBox(height: 4),
                TextButton(
                  onPressed: () async {
                    final prev = state.rawLogForDate(habit.id, date);
                    await state.setRawLogValue(habit.id, date, 0);
                    if (context.mounted) Navigator.of(context).pop();
                    widget.onShowUndo(s.resetTodayBtn, s.undo, prev);
                  },
                  child: Text(
                    s.resetTodayBtn,
                    style: TextStyle(color: palette.textMuted),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(s.cancel),
                  ),
                  if (!isComplete) ...[
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: habit.color,
                        foregroundColor: palette.isLight
                            ? Colors.white
                            : const Color(0xFF0A141E),
                      ),
                      onPressed: () async {
                        final entered = int.tryParse(_controller.text.trim());
                        if (entered == null ||
                            entered < 1 ||
                            entered > remaining) {
                          setState(() {
                            _errorText = s.enterValidNumber(remaining);
                          });
                          return;
                        }
                        final prev =
                            await state.addHabitProgress(habit, date, entered);
                        final nowDone = state.isCompletedOnDate(habit, date);
                        state.triggerHaptic(medium: true);
                        if (context.mounted) Navigator.of(context).pop();
                        if (nowDone) widget.onCompleted?.call();
                        final updated = state.countForDate(habit.id, date);
                        final leftAfter = (target - updated).clamp(0, target);
                        widget.onShowUndo(
                          nowDone
                              ? '${habit.title} — ${s.markedDone}'
                              : '${s.completedOfTarget(updated, target, unit)} · ${s.remainingLabel(leftAfter, unit)}',
                          s.undo,
                          prev,
                        );
                      },
                      child: Text(s.addProgressBtn),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
