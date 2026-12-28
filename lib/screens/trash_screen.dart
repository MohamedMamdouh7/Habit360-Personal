import 'package:material_ui/material_ui.dart';
import '../l10n/app_strings.dart';
import '../l10n/app_strings_v2.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

/// 30-day Recently Deleted Trash Bin for restoring habits and To-Do tasks.
class TrashScreen extends StatelessWidget {
  const TrashScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final now = DateTime.now();

    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final items = state.trashItems;
        return Scaffold(
          appBar: AppBar(
            title: Text(s.trashTitle),
            leading: IconButton(
              icon: const Icon(Icons.chevron_left_rounded, size: 28),
              onPressed: () => Navigator.of(context).pop(),
            ),
            actions: [
              if (items.isNotEmpty)
                TextButton(
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        backgroundColor: palette.cardBg,
                        title: Text(s.emptyTrashBtn,
                            style: TextStyle(color: palette.textPrimary)),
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
                            child: Text(s.emptyTrashBtn),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) await state.emptyTrash();
                  },
                  child: Text(
                    s.emptyTrashBtn,
                    style: TextStyle(color: palette.danger),
                  ),
                ),
            ],
          ),
          body: items.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.delete_sweep_outlined,
                        size: 48,
                        color: palette.textMuted.withValues(alpha: 0.6),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        s.trashEmpty,
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
                  itemCount: items.length,
                  itemBuilder: (context, idx) {
                    final item = items[idx];
                    final isHabit = item.kind == 'habit';
                    final daysLeft = item.daysRemaining(now);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: palette.cardBg,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: (isHabit
                                      ? palette.primaryAccent
                                      : palette.tealAccent)
                                  .withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              isHabit
                                  ? Icons.repeat_rounded
                                  : Icons.checklist_rounded,
                              color: isHabit
                                  ? palette.primaryAccent
                                  : palette.tealAccent,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: palette.textPrimary,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${isHabit ? s.navHabits : s.todosTitle} · ${s.trashDaysLeft(daysLeft)}',
                                  style: TextStyle(
                                    color: palette.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: s.restoreBtn,
                            icon: Icon(
                              Icons.restore_from_trash_rounded,
                              color: palette.tealAccent,
                            ),
                            onPressed: () => state.restoreFromTrash(item),
                          ),
                          IconButton(
                            tooltip: s.deleteForeverBtn,
                            icon: Icon(
                              Icons.delete_forever_outlined,
                              color: palette.danger,
                            ),
                            onPressed: () =>
                                state.permanentlyDeleteTrashItem(item.id),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
