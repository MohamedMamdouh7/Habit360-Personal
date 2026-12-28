import 'package:material_ui/material_ui.dart';
import '../l10n/app_strings.dart';
import '../l10n/app_strings_v2.dart';
import '../models/habit.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

/// Habit360-inspired To-Do list supporting priority badges, recurrence
/// (daily/weekly/monthly/interval), subtasks checklist, task reminders,
/// category chips, overdue section, and Undo delete (moves to 30-day Trash).
class TodosScreen extends StatefulWidget {
  const TodosScreen({super.key, required this.state});

  final AppState state;

  @override
  State<TodosScreen> createState() => _TodosScreenState();
}

class _TodosScreenState extends State<TodosScreen> {
  Future<void> _addTodoDialog() async {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final controller = TextEditingController();
    final subController = TextEditingController();
    var priority = TodoPriority.medium;
    var dueDate = widget.state.selectedDate;
    var recurrence = TodoRecurrenceType.none;
    var intervalValue = 2;
    var intervalUnit = IntervalUnit.days;
    TimeOfDay? reminder;
    var category = '';
    final subtasks = <String>[];

    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                18,
                18,
                18,
                MediaQuery.viewInsetsOf(ctx).bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.newTodo,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    style: TextStyle(color: palette.textPrimary),
                    decoration: InputDecoration(
                      hintText: s.todoHint,
                      hintStyle: TextStyle(color: palette.textMuted),
                      filled: true,
                      fillColor: palette.scaffoldBg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Due date & reminder row
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: dueDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2035),
                            );
                            if (picked != null) {
                              setModalState(() => dueDate = dateOnly(picked));
                            }
                          },
                          icon: const Icon(Icons.event_rounded, size: 17),
                          label: Text(s.formatDateShort(dueDate)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: ctx,
                              initialTime:
                                  reminder ?? const TimeOfDay(hour: 9, minute: 0),
                            );
                            if (picked != null) {
                              setModalState(() => reminder = picked);
                            }
                          },
                          icon: const Icon(Icons.alarm_rounded, size: 17),
                          label: Text(
                            reminder != null
                                ? s.formatTime(reminder!.hour, reminder!.minute)
                                : s.todoReminderLabel,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    s.priorityLabel,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      _PriorityChoice(
                        label: s.priorityLow,
                        color: palette.tealAccent,
                        selected: priority == TodoPriority.low,
                        onTap: () =>
                            setModalState(() => priority = TodoPriority.low),
                      ),
                      const SizedBox(width: 8),
                      _PriorityChoice(
                        label: s.priorityMedium,
                        color: palette.warning,
                        selected: priority == TodoPriority.medium,
                        onTap: () =>
                            setModalState(() => priority = TodoPriority.medium),
                      ),
                      const SizedBox(width: 8),
                      _PriorityChoice(
                        label: s.priorityHigh,
                        color: palette.danger,
                        selected: priority == TodoPriority.high,
                        onTap: () =>
                            setModalState(() => priority = TodoPriority.high),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    s.recurrenceLabel,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      (TodoRecurrenceType.none, s.recurrenceNone),
                      (TodoRecurrenceType.daily, s.daily),
                      (TodoRecurrenceType.weekly, s.weekly),
                      (TodoRecurrenceType.monthly, s.monthly),
                      (TodoRecurrenceType.interval, s.intervalLabel),
                    ].map((item) {
                      final (rec, label) = item;
                      return ChoiceChip(
                        label: Text(label),
                        selected: recurrence == rec,
                        onSelected: (_) =>
                            setModalState(() => recurrence = rec),
                      );
                    }).toList(),
                  ),
                  if (recurrence == TodoRecurrenceType.interval) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        IconButton.filledTonal(
                          onPressed: intervalValue > 1
                              ? () => setModalState(() => intervalValue--)
                              : null,
                          icon: const Icon(Icons.remove_rounded, size: 17),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            '$intervalValue',
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        IconButton.filledTonal(
                          onPressed: () => setModalState(() => intervalValue++),
                          icon: const Icon(Icons.add_rounded, size: 17),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Wrap(
                            spacing: 6,
                            children: [
                              (IntervalUnit.days, s.intervalDays),
                              (IntervalUnit.weeks, s.intervalWeeks),
                              (IntervalUnit.months, s.intervalMonths),
                            ].map((u) {
                              return ChoiceChip(
                                label: Text(u.$2),
                                selected: intervalUnit == u.$1,
                                onSelected: (_) =>
                                    setModalState(() => intervalUnit = u.$1),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  Text(
                    s.categoryLabel,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: ['', ...kHabitCategories].map((c) {
                      return ChoiceChip(
                        label: Text(s.categoryName(c)),
                        selected: category == c,
                        onSelected: (_) => setModalState(() => category = c),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    s.todoSubtasksLabel,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ...subtasks.asMap().entries.map((e) => Row(
                        children: [
                          Expanded(
                            child: Text(
                              '• ${e.value}',
                              style: TextStyle(color: palette.textPrimary),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded, size: 16),
                            onPressed: () =>
                                setModalState(() => subtasks.removeAt(e.key)),
                          ),
                        ],
                      )),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: subController,
                          style: TextStyle(color: palette.textPrimary, fontSize: 13.5),
                          decoration: InputDecoration(
                            hintText: s.addSubtaskHint,
                            isDense: true,
                            filled: true,
                            fillColor: palette.scaffoldBg,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        onPressed: () {
                          final text = subController.text.trim();
                          if (text.isEmpty) return;
                          setModalState(() {
                            subtasks.add(text);
                            subController.clear();
                          });
                        },
                        icon: const Icon(Icons.add_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: palette.primaryAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        if (controller.text.trim().isEmpty) return;
                        Navigator.of(ctx).pop(true);
                      },
                      child: Text(
                        s.save,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (added == true && controller.text.trim().isNotEmpty) {
      await widget.state.addTodo(
        TodoTask(
          id: 'todo_${DateTime.now().microsecondsSinceEpoch}',
          title: controller.text.trim(),
          dueDate: dueDate,
          priority: priority,
          recurrence: recurrence,
          intervalValue: intervalValue,
          intervalUnit: intervalUnit,
          subtasks: subtasks,
          reminderHour: reminder?.hour,
          reminderMinute: reminder?.minute,
          category: category,
        ),
      );
    }
    controller.dispose();
    subController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);

    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final today = widget.state.logicalToday();
        final overdue = widget.state.overdueTodos;
        final pending = widget.state.pendingTodos
            .where((t) => !dateOnly(t.dueDate).isBefore(today))
            .toList();
        final done = widget.state.completedTodos;

        return Scaffold(
          appBar: AppBar(
            title: Text(s.todosTitle),
            leading: IconButton(
              icon: const Icon(Icons.chevron_left_rounded, size: 28),
              onPressed: () => Navigator.of(context).pop(),
            ),
            actions: [
              IconButton(
                onPressed: _addTodoDialog,
                icon: Icon(
                  Icons.add_rounded,
                  size: 28,
                  color: palette.primaryAccent,
                ),
              ),
            ],
          ),
          body: (overdue.isEmpty && pending.isEmpty && done.isEmpty)
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      s.noTodos,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 15,
                      ),
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                  children: [
                    if (overdue.isNotEmpty) ...[
                      Text(
                        s.overdueSectionTitle.toUpperCase(),
                        style: TextStyle(
                          color: palette.danger,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...overdue.map((t) => _TodoCard(
                            task: t,
                            state: widget.state,
                            isOverdue: true,
                          )),
                      const SizedBox(height: 10),
                    ],
                    if (pending.isNotEmpty) ...[
                      Text(
                        s.pendingTasks.toUpperCase(),
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...pending.map((t) => _TodoCard(
                            task: t,
                            state: widget.state,
                          )),
                    ],
                    if (done.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Text(
                        s.completedTasks.toUpperCase(),
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...done.map((t) => _TodoCard(
                            task: t,
                            state: widget.state,
                          )),
                    ],
                  ],
                ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: palette.primaryAccent,
            foregroundColor: Colors.white,
            onPressed: _addTodoDialog,
            child: const Icon(Icons.add_rounded, size: 28),
          ),
        );
      },
    );
  }
}

class _TodoCard extends StatelessWidget {
  const _TodoCard({
    required this.task,
    required this.state,
    this.isOverdue = false,
  });

  final TodoTask task;
  final AppState state;
  final bool isOverdue;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final (badgeColor, badgeText) = switch (task.priority) {
      TodoPriority.high => (palette.danger, s.priorityHigh),
      TodoPriority.medium => (palette.warning, s.priorityMedium),
      TodoPriority.low => (palette.tealAccent, s.priorityLow),
    };

    final recText = switch (task.recurrence) {
      TodoRecurrenceType.none => '',
      TodoRecurrenceType.daily => s.daily,
      TodoRecurrenceType.weekly => s.weekly,
      TodoRecurrenceType.monthly => s.monthly,
      TodoRecurrenceType.interval =>
        s.intervalSummary(task.intervalValue, task.intervalUnit),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: isOverdue
            ? Border.all(color: palette.danger.withValues(alpha: 0.40))
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () {
                  state.triggerHaptic();
                  state.toggleTodo(task.id);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: task.completed
                        ? palette.tealAccent
                        : Colors.transparent,
                    border: Border.all(
                      color: task.completed
                          ? palette.tealAccent
                          : palette.textMuted.withValues(alpha: 0.7),
                      width: 2,
                    ),
                  ),
                  child: task.completed
                      ? Icon(
                          Icons.check_rounded,
                          size: 17,
                          color: palette.isLight
                              ? Colors.white
                              : const Color(0xFF0A141E),
                        )
                      : null,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: TextStyle(
                        color: task.completed
                            ? palette.textMuted
                            : palette.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        decoration: task.completed
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: badgeColor.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            badgeText,
                            style: TextStyle(
                              color: badgeColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          s.formatDateShort(task.dueDate),
                          style: TextStyle(
                            color: isOverdue ? palette.danger : palette.textMuted,
                            fontSize: 11.5,
                            fontWeight:
                                isOverdue ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                        if (recText.isNotEmpty)
                          Text(
                            '🔁 $recText',
                            style: TextStyle(
                              color: palette.tealAccent,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        if (task.category.isNotEmpty)
                          Text(
                            s.categoryName(task.category),
                            style: TextStyle(
                              color: palette.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        if (task.hasReminder)
                          Text(
                            '⏰ ${s.formatTime(task.reminderHour!, task.reminderMinute!)}',
                            style: TextStyle(
                              color: palette.warning,
                              fontSize: 11,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: palette.textMuted,
                  size: 20,
                ),
                onPressed: () async {
                  final copy = task;
                  await state.deleteTodo(task.id);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                      ..clearSnackBars()
                      ..showSnackBar(
                        SnackBar(
                          duration: const Duration(seconds: 3),
                          persist: false,
                          content: Text(s.t('Task deleted', 'تم حذف المهمة')),
                          action: SnackBarAction(
                            label: s.undo,
                            textColor: palette.tealAccent,
                            onPressed: () => state.restoreTodo(copy),
                          ),
                        ),
                      );
                  }
                },
              ),
            ],
          ),
          if (task.subtasks.isNotEmpty) ...[
            const SizedBox(height: 8),
            ...List.generate(task.subtasks.length, (idx) {
              final done = task.completedSubtasks.contains(idx);
              return InkWell(
                onTap: () => state.toggleTodoSubtask(task.id, idx),
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: 42,
                    top: 3,
                    bottom: 3,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        done
                            ? Icons.check_box_rounded
                            : Icons.check_box_outline_blank_rounded,
                        size: 16,
                        color: done ? palette.tealAccent : palette.textMuted,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          task.subtasks[idx],
                          style: TextStyle(
                            color: done
                                ? palette.textMuted
                                : palette.textSecondary,
                            fontSize: 12.5,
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
        ],
      ),
    );
  }
}

class _PriorityChoice extends StatelessWidget {
  const _PriorityChoice({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.22) : palette.scaffoldBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? color : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? color : palette.textSecondary,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
