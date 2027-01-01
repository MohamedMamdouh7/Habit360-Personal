import 'package:material_ui/material_ui.dart';
import '../data/habit_icons.dart';
import '../l10n/app_strings.dart';
import '../models/habit.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

/// Weekly & 30-day Challenges screen (e.g., 30 days Fajr, 7 days no sugar, daily reading).
class ChallengesScreen extends StatelessWidget {
  const ChallengesScreen({super.key, required this.state});

  final AppState state;

  static const List<(String, String, int, String, int)> _presets = [
    ('30 days Fajr on time', '٣٠ يوم صلاة الفجر في وقتها', 30, 'mosque', 0xFF00C9A7),
    ('7 days no sugar', 'أسبوع بدون سكر', 7, 'heart', 0xFFF28AB2),
    ('14 days daily reading', '١٤ يوم قراءة يومية', 14, 'book', 0xFF38A5FF),
    ('30 days morning Adhkar', '٣٠ يوم أذكار الصباح', 30, 'sun', 0xFFFFB74D),
  ];

  Future<void> _showCreateDialog(BuildContext context) async {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final titleCtrl = TextEditingController();
    final daysCtrl = TextEditingController(text: '7');

    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: palette.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                s.isAr ? 'تحدي جديد' : 'New Challenge',
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: titleCtrl,
                style: TextStyle(color: palette.textPrimary),
                decoration: InputDecoration(
                  hintText: s.isAr ? 'اسم التحدي' : 'Challenge title',
                  filled: true,
                  fillColor: palette.scaffoldBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                children: [7, 14, 21, 30].map((d) {
                  return ActionChip(
                    label: Text(s.isAr ? '$d يوم' : '${d}d'),
                    onPressed: () => daysCtrl.text = '$d',
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: daysCtrl,
                keyboardType: TextInputType.number,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.center,
                style: TextStyle(color: palette.textPrimary, fontWeight: FontWeight.w700),
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: palette.scaffoldBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: Text(s.cancel),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () async {
                      final title = titleCtrl.text.trim();
                      if (title.isEmpty) return;
                      final days =
                          (int.tryParse(daysCtrl.text.trim()) ?? 7).clamp(1, 365);
                      await state.addChallenge(
                        ChallengeItem(
                          id: 'ch_${DateTime.now().microsecondsSinceEpoch}',
                          title: title,
                          targetDays: days,
                          startDateIso: formatDateKey(state.logicalToday()),
                        ),
                      );
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    child: Text(s.save),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    titleCtrl.dispose();
    daysCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final today = state.logicalToday();

    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final items = state.challenges;

        return Scaffold(
          appBar: AppBar(
            title: Text(s.isAr ? 'التحديات الأسبوعية والشهرية' : 'Challenges'),
            centerTitle: true,
            leading: IconButton(
              icon: const Icon(Icons.chevron_left_rounded, size: 28),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showCreateDialog(context),
            icon: const Icon(Icons.add_rounded),
            label: Text(s.isAr ? 'تحدي جديد' : 'New'),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              // Quick preset starters
              Text(
                s.isAr ? 'تحديات جاهزة سريعة:' : 'Quick start challenges:',
                style: TextStyle(
                  color: palette.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: _presets.map((p) {
                  final (en, ar, days, iconKey, colorVal) = p;
                  final label = s.isAr ? ar : en;
                  return ActionChip(
                    avatar: Icon(
                      iconDataForKey(iconKey),
                      size: 16,
                      color: Color(colorVal),
                    ),
                    label: Text(label, style: const TextStyle(fontSize: 12)),
                    onPressed: () => state.addChallenge(
                      ChallengeItem(
                        id: 'ch_${DateTime.now().microsecondsSinceEpoch}',
                        title: label,
                        targetDays: days,
                        startDateIso: formatDateKey(today),
                        iconKey: iconKey,
                        colorValue: colorVal,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),

              if (items.isEmpty)
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: palette.cardBg,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    s.isAr
                        ? 'لسه مفيش تحديات نشطة.\nاختر تحدياً جاهزاً فوق أو أنشئ تحديك الخاص!'
                        : 'No active challenges yet.\nPick a quick preset above or create your own!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                )
              else
                ...items.map((c) {
                  final accent = Color(c.colorValue);
                  final doneToday = c.isDoneOn(today);
                  final pct = (c.progressRatio * 100).round();

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: palette.cardBg,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: c.isCompleted
                            ? palette.warning.withValues(alpha: 0.6)
                            : accent.withValues(alpha: 0.30),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                c.isCompleted
                                    ? Icons.emoji_events_rounded
                                    : iconDataForKey(c.iconKey),
                                color: c.isCompleted ? palette.warning : accent,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    c.title,
                                    style: TextStyle(
                                      color: palette.textPrimary,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    c.isCompleted
                                        ? (s.isAr
                                            ? 'مبارك! اكتمل التحدي 🏅'
                                            : 'Completed! 🏅')
                                        : '${c.completedCount} / ${c.targetDays} ($pct%)',
                                    textDirection: TextDirection.ltr,
                                    style: TextStyle(
                                      color: c.isCompleted
                                          ? palette.warning
                                          : palette.textSecondary,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: s.isAr ? 'حذف' : 'Delete',
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                color: palette.textMuted,
                              ),
                              onPressed: () => state.deleteChallenge(c.id),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: c.progressRatio,
                            minHeight: 7,
                            backgroundColor:
                                palette.divider.withValues(alpha: 0.45),
                            valueColor: AlwaysStoppedAnimation(
                              c.isCompleted ? palette.warning : accent,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: doneToday
                              ? OutlinedButton.icon(
                                  onPressed: () =>
                                      state.toggleChallengeDay(c.id, today),
                                  icon: Icon(
                                    Icons.check_circle_rounded,
                                    color: palette.tealAccent,
                                  ),
                                  label: Text(
                                    s.isAr ? 'تم إنجاز اليوم ✓' : 'Done today ✓',
                                  ),
                                )
                              : FilledButton.icon(
                                  onPressed: () =>
                                      state.toggleChallengeDay(c.id, today),
                                  icon: const Icon(Icons.check_rounded),
                                  label: Text(
                                    s.isAr ? 'تسجيل يوم اليوم' : 'Check in today',
                                  ),
                                ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }
}
