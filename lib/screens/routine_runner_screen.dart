import 'package:material_ui/material_ui.dart';
import '../data/habit_icons.dart';
import '../l10n/app_strings.dart';
import '../l10n/app_strings_v2.dart';
import '../l10n/app_strings_v3.dart';
import '../models/habit.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'counter_screen.dart';

/// Sequential Routine Runner: walks through a group of pending habits one by one
/// (morning, afternoon, evening, or full day), supporting Done, Skip (Freeze), or launching CounterScreen.
class RoutineRunnerScreen extends StatefulWidget {
  const RoutineRunnerScreen({
    super.key,
    required this.state,
    required this.title,
    required this.habits,
    required this.date,
  });

  final AppState state;
  final String title;
  final List<Habit> habits;
  final DateTime date;

  @override
  State<RoutineRunnerScreen> createState() => _RoutineRunnerScreenState();
}

class _RoutineRunnerScreenState extends State<RoutineRunnerScreen> {
  int _index = 0;
  int _completedCount = 0;

  void _advance({bool completed = false}) {
    if (completed) _completedCount++;
    setState(() => _index++);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final total = widget.habits.length;
    final doneAll = _index >= total;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, size: 26),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: doneAll
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.verified_rounded,
                        size: 72,
                        color: palette.tealAccent,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        s.routineFinishedTitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.routineFinishedBody(_completedCount, total),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 28),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: palette.tealAccent,
                          foregroundColor: palette.isLight
                              ? Colors.white
                              : const Color(0xFF0A141E),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 28,
                            vertical: 14,
                          ),
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.check_rounded),
                        label: Text(
                          s.counterDoneBackBtn,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : Builder(
                  builder: (context) {
                    final habit = widget.habits[_index];
                    final accent = habit.color;
                    final progress = (_index / total).clamp(0.0, 1.0);
                    final hasCounter = habit.goalKind == HabitGoalKind.build &&
                        (habit.dailyTargetCount > 1 ||
                            habit.dhikrText.trim().isNotEmpty ||
                            habit.hasDhikrSequence);

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              s.isAr
                                  ? 'خطوة ${_index + 1} من $total'
                                  : 'Step ${_index + 1} of $total',
                              style: TextStyle(
                                color: palette.textSecondary,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${(progress * 100).round()}%',
                              textDirection: TextDirection.ltr,
                              style: TextStyle(
                                color: accent,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 8,
                            backgroundColor:
                                palette.divider.withValues(alpha: 0.45),
                            valueColor: AlwaysStoppedAnimation(accent),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: palette.cardBg,
                            borderRadius: BorderRadius.circular(26),
                            border: Border.all(
                              color: accent.withValues(alpha: 0.45),
                              width: 1.6,
                            ),
                          ),
                          child: Column(
                            children: [
                              Container(
                                width: 68,
                                height: 68,
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Icon(
                                  iconDataForKey(habit.iconKey),
                                  color: accent,
                                  size: 36,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                habit.title,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: palette.textPrimary,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              if (habit.dhikrText.trim().isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Text(
                                  habit.dhikrText.trim(),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: palette.textSecondary,
                                    fontSize: 15,
                                    height: 1.5,
                                  ),
                                ),
                              ] else if (habit.dailyTargetCount > 1) ...[
                                const SizedBox(height: 8),
                                Text(
                                  '${habit.dailyTargetCount} ${habit.targetUnit}',
                                  style: TextStyle(
                                    color: accent,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                              if (hasCounter) ...[
                                const SizedBox(height: 18),
                                FilledButton.tonalIcon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor:
                                        accent.withValues(alpha: 0.16),
                                    foregroundColor: accent,
                                  ),
                                  onPressed: () async {
                                    final done =
                                        await Navigator.of(context).push<bool>(
                                      MaterialPageRoute<bool>(
                                        builder: (_) => CounterScreen(
                                          state: widget.state,
                                          habit: habit,
                                          date: widget.date,
                                        ),
                                      ),
                                    );
                                    if (done == true && mounted) {
                                      _advance(completed: true);
                                    }
                                  },
                                  icon: const Icon(Icons.play_arrow_rounded),
                                  label: Text(
                                    s.routineOpenCounter,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                ),
                                onPressed: () async {
                                  await widget.state
                                      .toggleSkipHabit(habit, widget.date);
                                  widget.state.triggerHaptic();
                                  _advance(completed: false);
                                },
                                child: Text(s.routineSkipBtn),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: palette.tealAccent,
                                  foregroundColor: palette.isLight
                                      ? Colors.white
                                      : const Color(0xFF0A141E),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                ),
                                onPressed: () async {
                                  await widget.state
                                      .markHabitDone(habit, widget.date);
                                  widget.state.triggerHaptic(medium: true);
                                  _advance(completed: true);
                                },
                                icon: const Icon(Icons.check_rounded),
                                label: Text(
                                  s.routineDoneBtn,
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
        ),
      ),
    );
  }
}
