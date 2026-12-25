import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../data/habit_icons.dart';
import '../l10n/app_strings.dart';
import '../models/habit.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

/// Signature Habit360 habit card featuring:
/// - Tap check circle or card action to mark Done (or increment daily counter)
/// - Swipe left/right to choose Done (تم) or Skip / Freeze (تخطي)
/// - Undo SnackBar on every Done / Skip action
/// - Daily note indicator badge
/// - Icy blue visual state when skipped/frozen (streak protected!)
/// - Glowing colored bottom progress edge hugging the card border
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

  Future<void> _performToggle(BuildContext context) async {
    final s = AppStrings.of(context);
    final wasDone = state.isCompletedOnDate(habit, date);
    HapticFeedback.mediumImpact();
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
    HapticFeedback.mediumImpact();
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
      HapticFeedback.heavyImpact();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(s.freezeQuotaReached)),
        );
      }
      return;
    }
    HapticFeedback.lightImpact();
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
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 3),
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

    String subtitle;
    Color subtitleColor = palette.textSecondary;

    if (skipped) {
      subtitle = s.skippedFreeze;
      subtitleColor = freezeColor;
    } else if (habit.goalKind == HabitGoalKind.quit) {
      if (completed) {
        subtitle = s.cleanDay;
        subtitleColor = palette.tealAccent;
      } else if (slipped) {
        subtitle = s.slipped;
        subtitleColor = palette.danger;
      } else {
        subtitle = s.cleanStreakLabel(stats.currentStreak);
      }
      final savedMoney = state.totalMoneySaved(habit);
      if (savedMoney > 0) {
        subtitle = '$subtitle · ${s.moneyEgp(savedMoney.toStringAsFixed(0))}';
      }
    } else if (completed) {
      if (habit.scheduleType == HabitScheduleType.weekly) {
        final done = state.completionsInWeek(habit, date);
        subtitle =
            '${s.completed} · ${s.periodProgress(done, habit.targetPerPeriod, true)}';
      } else if (habit.scheduleType == HabitScheduleType.monthly) {
        final done = state.completionsInMonth(habit, date);
        subtitle =
            '${s.completed} · ${s.periodProgress(done, habit.targetPerPeriod, false)}';
      } else {
        subtitle = s.completed;
      }
      subtitleColor = palette.tealAccent;
    } else if (habit.subtasks.isNotEmpty) {
      final doneSub = state.completedSubtasksCount(habit, date);
      subtitle = '$doneSub / ${habit.subtasks.length} ${s.subtasksTitle}';
    } else if (habit.dailyTargetCount > 1) {
      subtitle = s.dailyProgress(count, habit.dailyTargetCount);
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

    final cardContent = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTapCard,
        onLongPress: habit.goalKind == HabitGoalKind.quit
            ? () {
                HapticFeedback.mediumImpact();
                state.toggleSlipHabit(habit, date);
              }
            : null,
        borderRadius: BorderRadius.circular(18),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            decoration: BoxDecoration(
              color: palette.cardBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: skipped
                    ? freezeColor.withValues(alpha: 0.35)
                    : (palette.isLight
                        ? palette.divider
                        : Colors.white.withValues(alpha: 0.04)),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                  child: Row(
                    children: [
                      // Left rounded icon container
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: skipped
                              ? freezeColor.withValues(alpha: 0.16)
                              : (palette.isLight
                                  ? habitColor.withValues(alpha: 0.14)
                                  : palette.scaffoldBg.withValues(alpha: 0.72)),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          skipped
                              ? Icons.ac_unit_rounded
                              : iconDataForKey(habit.iconKey),
                          color: habitColor,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),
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
                      const SizedBox(width: 10),
                      // Right interactive check circle / counter / freeze icon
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
          // Keep card in list after executing action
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
      return GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(
                value: ratio,
                strokeWidth: 2.8,
                backgroundColor: palette.divider,
                valueColor: AlwaysStoppedAnimation(habitColor),
              ),
              Text(
                '$count',
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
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
