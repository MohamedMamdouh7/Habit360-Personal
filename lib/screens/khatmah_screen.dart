import 'package:material_ui/material_ui.dart';
import '../data/quran_data.dart';
import '../l10n/app_strings.dart';
import '../l10n/app_strings_v3.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

/// Quran Khatmah Tracker (standard 604-page Madani Mushaf):
/// - Current page, Juz (1–30), Surah name, remaining pages & projected completion date.
/// - Quick-add buttons (+1, +2, +4, +10, +20 Juz) or jump directly to any page 1–604.
/// - Configurable Khatmah target days (10 / 15 / 30 / 60 days or custom).
class KhatmahScreen extends StatelessWidget {
  const KhatmahScreen({super.key, required this.state});

  final AppState state;

  Future<void> _editPlanDialog(BuildContext context) async {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final plan = state.khatmahPlan;
    final pageCtrl = TextEditingController(text: '${plan.currentPage}');
    final daysCtrl = TextEditingController(text: '${plan.targetDays}');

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
                s.khatmahStartBtn,
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                s.khatmahTargetDays,
                style: TextStyle(color: palette.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [10, 15, 30, 60].map((d) {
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
              const SizedBox(height: 14),
              Text(
                s.khatmahCurrentPage,
                style: TextStyle(color: palette.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: pageCtrl,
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
                      final days =
                          (int.tryParse(daysCtrl.text.trim()) ?? plan.targetDays)
                              .clamp(1, 365);
                      final page =
                          (int.tryParse(pageCtrl.text.trim()) ?? plan.currentPage)
                              .clamp(0, kQuranTotalPages);
                      await state.updateKhatmahPlan(
                        plan.copyWith(
                          enabled: true,
                          targetDays: days,
                          currentPage: page,
                          startDate: plan.startDate ?? state.logicalToday(),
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
    // Defer disposal until dialog exit animation finishes safely
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: 350), () {
        pageCtrl.dispose();
        daysCtrl.dispose();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);

    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final plan = state.khatmahPlan;
        final current = plan.currentPage.clamp(0, kQuranTotalPages);
        final ratio = (current / kQuranTotalPages).clamp(0.0, 1.0);
        final pct = (ratio * 100).round();
        final surah = current > 0 ? surahForPage(current) : kSurahStarts.first;
        final juz = current > 0 ? juzForPage(current) : 1;
        final estFinish = plan.estimatedFinishDate(state.logicalToday());
        final isFinished = current >= kQuranTotalPages;

        return Scaffold(
          appBar: AppBar(
            title: Text(s.khatmahTitle),
            centerTitle: true,
            leading: IconButton(
              icon: const Icon(Icons.chevron_left_rounded, size: 28),
              onPressed: () => Navigator.of(context).pop(),
            ),
            actions: [
              IconButton(
                tooltip: s.khatmahStartBtn,
                icon: const Icon(Icons.tune_rounded),
                onPressed: () => _editPlanDialog(context),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
            children: [
              // Hero card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: palette.cardBg,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: palette.tealAccent.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  children: [
                    SizedBox(
                      width: 132,
                      height: 132,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 132,
                            height: 132,
                            child: CircularProgressIndicator(
                              value: ratio,
                              strokeWidth: 9,
                              backgroundColor:
                                  palette.divider.withValues(alpha: 0.45),
                              valueColor:
                                  AlwaysStoppedAnimation(palette.tealAccent),
                              strokeCap: StrokeCap.round,
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '$pct%',
                                textDirection: TextDirection.ltr,
                                style: TextStyle(
                                  color: palette.textPrimary,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              Text(
                                '$current / $kQuranTotalPages',
                                textDirection: TextDirection.ltr,
                                style: TextStyle(
                                  color: palette.textSecondary,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      current == 0
                          ? (s.isAr ? 'ابدأ وردك اليومي من سورة الفاتحة' : 'Start from Surah Al-Fatihah')
                          : (s.isAr
                              ? 'سورة ${surah.nameAr} · الجزء $juz'
                              : 'Surah ${surah.nameAr} · Juz $juz'),
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (plan.completedKhatmahs > 0) ...[
                      const SizedBox(height: 6),
                      Text(
                        s.isAr
                            ? 'عدد الختمات المكتملة: ${plan.completedKhatmahs} 🏅'
                            : 'Completed Khatmahs: ${plan.completedKhatmahs} 🏅',
                        style: TextStyle(
                          color: palette.warning,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Metrics row
              Row(
                children: [
                  Expanded(
                    child: _StatTile(
                      label: s.khatmahDailyGoal,
                      value: s.khatmahPagesLabel(plan.dailyGoalPages),
                      color: palette.tealAccent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatTile(
                      label: s.khatmahRemainingPages,
                      value: s.khatmahPagesLabel(plan.remainingPages),
                      color: const Color(0xFF38A5FF),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _StatTile(
                label: s.khatmahEstimatedFinish,
                value: isFinished
                    ? (s.isAr ? 'اكتملت الختمة!' : 'Completed!')
                    : s.formatDateShort(estFinish),
                color: palette.warning,
              ),
              const SizedBox(height: 18),

              if (isFinished)
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.tealAccent,
                    foregroundColor: palette.isLight
                        ? Colors.white
                        : const Color(0xFF0A141E),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () => state.startNewKhatmah(plan.targetDays),
                  icon: const Icon(Icons.auto_stories_rounded),
                  label: Text(
                    s.khatmahStartNew,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                )
              else ...[
                Text(
                  s.isAr ? 'تسجيل الصفحات التي قرأتها:' : 'Log pages read:',
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    (1, s.isAr ? '+1 صفحة' : '+1 page'),
                    (2, s.isAr ? '+2 صفحتان' : '+2 pages'),
                    (4, s.isAr ? '+4 صفحات (ورد)' : '+4 pages'),
                    (10, s.isAr ? '+10 صفحات' : '+10 pages'),
                    (20, s.isAr ? '+20 (جزء كامل)' : '+20 (1 Juz)'),
                  ].map((item) {
                    final (delta, label) = item;
                    return ActionChip(
                      label: Text(
                        label,
                        style: TextStyle(
                          color: palette.tealAccent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onPressed: () async {
                        final finished = await state.logKhatmahPages(delta);
                        state.triggerHaptic(medium: true);
                        if (finished && context.mounted) {
                          ScaffoldMessenger.of(context)
                            ..clearSnackBars()
                            ..showSnackBar(
                              SnackBar(
                                duration: const Duration(seconds: 4),
                                persist: false,
                                content: Text(
                                  s.khatmahCompletedToast(
                                    state.khatmahPlan.completedKhatmahs,
                                  ),
                                ),
                              ),
                            );
                        }
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () => state.logKhatmahPages(-1),
                  icon: const Icon(Icons.undo_rounded, size: 18),
                  label: Text(s.isAr ? 'رجوع صفحة' : 'Back 1 page'),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
