import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../l10n/app_strings.dart';
import '../models/habit.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

/// Habit360-inspired To-Do list with High/Medium/Low priority badges,
/// completed strikethrough section, and Undo delete.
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
    var priority = TodoPriority.medium;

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
            return Padding(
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
                  const SizedBox(height: 14),
                  Text(
                    s.priorityLabel,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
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
          dueDate: widget.state.selectedDate,
          priority: priority,
        ),
      );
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
        final pending = widget.state.pendingTodos;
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
          body: (pending.isEmpty && done.isEmpty)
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
  const _TodoCard({required this.task, required this.state});

  final TodoTask task;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final (badgeColor, badgeText) = switch (task.priority) {
      TodoPriority.high => (palette.danger, s.priorityHigh),
      TodoPriority.medium => (palette.warning, s.priorityMedium),
      TodoPriority.low => (palette.tealAccent, s.priorityLow),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              state.toggleTodo(task.id);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: task.completed ? palette.tealAccent : Colors.transparent,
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
                Row(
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
                    const SizedBox(width: 8),
                    Text(
                      s.formatDateShort(task.dueDate),
                      style: TextStyle(
                        color: palette.textMuted,
                        fontSize: 11.5,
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
