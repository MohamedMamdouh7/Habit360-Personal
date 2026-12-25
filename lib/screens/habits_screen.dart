import 'package:material_ui/material_ui.dart';
import '../data/habit_icons.dart';
import '../l10n/app_strings.dart';
import '../models/habit.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'habit_detail_screen.dart';
import 'habit_editor_screen.dart';

/// All Habits management screen with Drag & Drop reordering for Active habits.
class HabitsScreen extends StatefulWidget {
  const HabitsScreen({super.key, required this.state});

  final AppState state;

  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen> {
  bool _showArchived = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final list = _showArchived
        ? widget.state.archivedHabits
        : widget.state.activeHabits;

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 6),
            child: Row(
              children: [
                Text(
                  s.allHabits,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: palette.cardBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      _TabChip(
                        label:
                            '${s.activeTab} (${widget.state.activeHabits.length})',
                        selected: !_showArchived,
                        onTap: () => setState(() => _showArchived = false),
                      ),
                      _TabChip(
                        label: s.archivedTab,
                        selected: _showArchived,
                        onTap: () => setState(() => _showArchived = true),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (!_showArchived && list.length > 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
              child: Row(
                children: [
                  Icon(
                    Icons.drag_indicator_rounded,
                    size: 14,
                    color: palette.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    s.reorderHint,
                    style: TextStyle(
                      color: palette.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: list.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        _showArchived ? s.noArchivedHabits : s.noHabitsForDay,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 15,
                          height: 1.5,
                        ),
                      ),
                    ),
                  )
                : _showArchived
                    ? ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 108),
                        itemCount: list.length,
                        itemBuilder: (context, index) => _buildHabitTile(
                          context,
                          list[index],
                          isReorderable: false,
                        ),
                      )
                    : ReorderableListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 108),
                        itemCount: list.length,
                        proxyDecorator: (child, index, animation) {
                          return Material(
                            color: Colors.transparent,
                            elevation: 6,
                            borderRadius: BorderRadius.circular(18),
                            child: child,
                          );
                        },
                        onReorderItem: (oldIndex, newIndex) {
                          widget.state.reorderActiveHabits(
                            oldIndex,
                            newIndex > oldIndex ? newIndex + 1 : newIndex,
                          );
                        },
                        itemBuilder: (context, index) {
                          final habit = list[index];
                          return _buildHabitTile(
                            context,
                            habit,
                            isReorderable: true,
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildHabitTile(
    BuildContext context,
    Habit habit, {
    required bool isReorderable,
  }) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final stats = widget.state.statsForHabit(habit);
    final pct = (stats.completionRate * 100).round();

    return Padding(
      key: ValueKey('manage_${habit.id}'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: palette.cardBg,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => HabitDetailScreen(
                  state: widget.state,
                  habitId: habit.id,
                ),
              ),
            );
          },
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: palette.isLight
                    ? palette.divider
                    : Colors.white.withValues(alpha: 0.04),
              ),
            ),
            child: Row(
              children: [
                if (isReorderable) ...[
                  Icon(
                    Icons.drag_handle_rounded,
                    color: palette.textMuted.withValues(alpha: 0.7),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                ],
                SizedBox(
                  width: 46,
                  height: 46,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: stats.completionRate,
                        strokeWidth: 3.2,
                        backgroundColor: habit.color.withValues(alpha: 0.16),
                        valueColor: AlwaysStoppedAnimation(habit.color),
                      ),
                      Icon(
                        iconDataForKey(habit.iconKey),
                        color: habit.color,
                        size: 20,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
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
                                color: palette.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (habit.goalKind == HabitGoalKind.quit) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: palette.danger.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                s.t('QUIT', 'إقلاع'),
                                style: TextStyle(
                                  color: palette.danger,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${_scheduleSummary(s, habit)} · $pct%',
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.bolt_rounded,
                          size: 16,
                          color: palette.warning,
                        ),
                        Text(
                          '${stats.currentStreak}',
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    InkWell(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => HabitEditorScreen(
                              state: widget.state,
                              existingHabit: habit,
                            ),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.edit_outlined,
                          size: 18,
                          color: palette.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _scheduleSummary(AppStrings s, Habit habit) {
    return switch (habit.scheduleType) {
      HabitScheduleType.daily =>
        habit.isEveryDay ? s.repeatEveryDay : s.customWeekdays,
      HabitScheduleType.weekly => s.weeklyGoalLabel(habit.targetPerPeriod),
      HabitScheduleType.monthly => s.monthlyGoalLabel(habit.targetPerPeriod),
    };
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? palette.primaryAccent : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : palette.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
