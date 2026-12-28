import 'package:material_ui/material_ui.dart';
import '../data/habit_icons.dart';
import '../l10n/app_strings.dart';
import '../l10n/app_strings_v2.dart';
import '../models/habit.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'habit_detail_screen.dart';
import 'habit_editor_screen.dart';
import 'trash_screen.dart';

enum _HabitsFilter { all, overdue, paused, quit, archived }

/// All Habits management screen with Search, Status/Category filters,
/// Trash bin shortcut, Interval next-due summary, Habit Score, and Drag & Drop reordering.
class HabitsScreen extends StatefulWidget {
  const HabitsScreen({super.key, required this.state});

  final AppState state;

  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen> {
  _HabitsFilter _filter = _HabitsFilter.all;
  String _searchQuery = '';
  String? _categoryFilter;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final today = widget.state.logicalToday();
    final q = _searchQuery.trim().toLowerCase();

    final baseList = switch (_filter) {
      _HabitsFilter.archived => widget.state.archivedHabits,
      _HabitsFilter.paused => widget.state.pausedHabits,
      _HabitsFilter.overdue => widget.state.overdueIntervalHabits,
      _HabitsFilter.quit => widget.state.activeHabits
          .where((h) => h.goalKind == HabitGoalKind.quit)
          .toList(),
      _HabitsFilter.all => widget.state.activeHabits,
    };

    final list = baseList.where((h) {
      if (_categoryFilter != null && h.category != _categoryFilter) {
        return false;
      }
      if (q.isNotEmpty && !h.title.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();

    final canReorder = _filter == _HabitsFilter.all &&
        q.isEmpty &&
        _categoryFilter == null &&
        list.length > 1;

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 12, 6),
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
                const SizedBox(width: 8),
                Text(
                  '(${list.length})',
                  style: TextStyle(
                    color: palette.textMuted,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: s.trashTitle,
                  icon: Badge(
                    isLabelVisible: widget.state.trashItems.isNotEmpty,
                    label: Text('${widget.state.trashItems.length}'),
                    child: Icon(
                      Icons.delete_outline_rounded,
                      color: palette.textSecondary,
                    ),
                  ),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => TrashScreen(state: widget.state),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          // Search input
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _searchQuery = v),
              style: TextStyle(color: palette.textPrimary, fontSize: 14),
              decoration: InputDecoration(
                hintText: s.searchHabitsHint,
                hintStyle: TextStyle(color: palette.textMuted, fontSize: 13.5),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: palette.textMuted,
                  size: 20,
                ),
                isDense: true,
                filled: true,
                fillColor: palette.cardBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // Status Filter Chips
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                (_HabitsFilter.all, s.filterAll),
                (_HabitsFilter.overdue, s.filterOverdue),
                (_HabitsFilter.paused, s.filterPaused),
                (_HabitsFilter.quit, s.filterQuit),
                (_HabitsFilter.archived, s.archivedTab),
              ].map((item) {
                final (f, label) = item;
                final selected = _filter == f;
                return Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text(label),
                    selected: selected,
                    selectedColor: palette.primaryAccent.withValues(alpha: 0.25),
                    onSelected: (_) => setState(() => _filter = f),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 6),

          // Category filter chips
          SizedBox(
            height: 30,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [null, ...widget.state.allUsedCategories].map((cat) {
                final selected = _categoryFilter == cat;
                return Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: GestureDetector(
                    onTap: () => setState(() => _categoryFilter = cat),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? palette.tealAccent.withValues(alpha: 0.20)
                            : palette.cardBg,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        cat == null ? s.allCategories : s.categoryName(cat),
                        style: TextStyle(
                          color: selected
                              ? palette.tealAccent
                              : palette.textSecondary,
                          fontSize: 11.5,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 6),

          if (canReorder)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 6),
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
                        _filter == _HabitsFilter.archived
                            ? s.noArchivedHabits
                            : s.noHabitsForDay,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 15,
                          height: 1.5,
                        ),
                      ),
                    ),
                  )
                : !canReorder
                    ? ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 108),
                        itemCount: list.length,
                        itemBuilder: (context, index) => _buildHabitTile(
                          context,
                          list[index],
                          today,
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
                            today,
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
    Habit habit,
    DateTime today, {
    required bool isReorderable,
  }) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final stats = widget.state.statsForHabit(habit);
    final pct = (stats.completionRate * 100).round();
    final nextDue = stats.nextDueDate != null
        ? ' · ${s.nextDueLabel(stats.nextDueDate, stats.overdueDays, today)}'
        : '';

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
                color: stats.overdueDays > 0
                    ? palette.danger.withValues(alpha: 0.45)
                    : (palette.isLight
                        ? palette.divider
                        : Colors.white.withValues(alpha: 0.04)),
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
                          if (habit.paused) ...[
                            const SizedBox(width: 6),
                            Icon(
                              Icons.pause_circle_filled_rounded,
                              size: 14,
                              color: palette.warning,
                            ),
                          ],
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
                        '${s.scheduleLabelForHabit(habit)}$nextDue · ${s.habitScoreLabel}: ${stats.habitScore}% · $pct%',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: stats.overdueDays > 0
                              ? palette.danger
                              : palette.textSecondary,
                          fontSize: 11.5,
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
}
