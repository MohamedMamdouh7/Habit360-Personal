import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/habit.dart';
import '../state/app_state.dart';
import 'device_controls.dart';

/// Exports habit history & monthly analytics as UTF-8 BOM CSV (Excel-safe Arabic)
/// or native Android RTL Arabic PDF.
class ReportExporter {
  ReportExporter._();

  static String _escapeCsv(String value) {
    final v = value.replaceAll('"', '""');
    return '"$v"';
  }

  static String buildCsv(AppState state, DateTime monthDate) {
    final isAr = state.isAr;
    final daysInMonth =
        DateTime(monthDate.year, monthDate.month + 1, 0).day;
    final buf = StringBuffer();
    // UTF-8 BOM so Excel opens Arabic characters properly
    buf.write('\uFEFF');

    final header = isAr
        ? ['التاريخ', 'العادة', 'التصنيف', 'الحالة', 'المنجز', 'الهدف', 'الوحدة']
        : ['Date', 'Habit', 'Category', 'Status', 'Done', 'Target', 'Unit'];
    buf.writeln(header.map(_escapeCsv).join(','));

    for (var day = 1; day <= daysInMonth; day++) {
      final d = DateTime(monthDate.year, monthDate.month, day);
      final key = formatDateKey(d);
      for (final h in state.activeHabits) {
        final raw = state.rawLogForDate(h.id, d);
        if (raw == 0 && !state.isHabitScheduledOnDate(h, d)) continue;
        final done = state.isCompletedOnDate(h, d);
        final skipped = state.isSkippedOnDate(h, d);
        final slipped = state.isSlippedOnDate(h, d);
        final status = done
            ? (isAr ? 'مكتملة' : 'Done')
            : skipped
                ? (isAr ? 'تخطي' : 'Skipped')
                : slipped
                    ? (isAr ? 'تعثر' : 'Slipped')
                    : (raw > 0
                        ? (isAr ? 'جزئي' : 'Partial')
                        : (isAr ? 'لم تنجز' : 'Missed'));
        final count = raw > 0 ? raw : 0;
        buf.writeln([
          key,
          h.title,
          h.category,
          status,
          '$count',
          '${h.dailyTargetCount}',
          h.targetUnit,
        ].map(_escapeCsv).join(','));
      }
    }
    return buf.toString();
  }

  static Future<void> shareCsv(AppState state, DateTime monthDate) async {
    final csv = buildCsv(state, monthDate);
    final dir = await getTemporaryDirectory();
    final name =
        'habit360_${monthDate.year}_${monthDate.month.toString().padLeft(2, '0')}.csv';
    final file = File('${dir.path}/$name');
    await file.writeAsBytes(utf8.encode(csv), flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'text/csv')],
        subject: name,
      ),
    );
  }

  static Future<bool> sharePdf(AppState state, DateTime monthDate) async {
    final isAr = state.isAr;
    final monthStr =
        '${monthDate.year}-${monthDate.month.toString().padLeft(2, '0')}';
    final monthPct = (state.monthCompletionRate(monthDate) * 100).round();
    final perfect = state.perfectDaysInMonth(monthDate);
    final totalRepsMonth = state.totalRepsInMonth(monthDate);
    final focusMins = state.focusMinutesInMonth(monthDate);
    final bestStreak = state.bestOverallStreak;

    final title = isAr
        ? 'تقرير عاداتي الشهري — $monthStr'
        : 'Habit360 Monthly Report — $monthStr';
    final subtitle = isAr
        ? 'نسبة الالتزام: $monthPct%  |  الأيام المثالية: $perfect  |  أفضل سلسلة: $bestStreak يوم  |  التركيز: $focusMins دقيقة  |  إجمالي التكرارات/التسبيح: $totalRepsMonth'
        : 'Completion: $monthPct%  |  Perfect days: $perfect  |  Best streak: ${bestStreak}d  |  Focus: ${focusMins}m  |  Total reps: $totalRepsMonth';

    final lines = <String>[];
    if (state.khatmahPlan.enabled) {
      final k = state.khatmahPlan;
      lines.add(
        isAr
            ? '• ختمة القرآن: صفحة ${k.currentPage} من 604 (تم ${((k.currentPage / 604) * 100).round()}%)'
            : '• Quran Khatmah: page ${k.currentPage} / 604',
      );
    }
    lines.add('');
    lines.add(isAr ? 'ملخص العادات:' : 'Habits Summary:');
    for (final h in state.activeHabits) {
      final st = state.statsForHabit(h);
      final pct = (st.completionRate * 100).round();
      final repsLine = h.dailyTargetCount > 1
          ? (isAr
              ? ' — هذا الشهر: ${state.habitRepsInMonth(h, monthDate)} / الإجمالي: ${state.habitTotalRepsAllTime(h)} ${h.targetUnit}'
              : ' — Month: ${state.habitRepsInMonth(h, monthDate)} / All-time: ${state.habitTotalRepsAllTime(h)} ${h.targetUnit}')
          : '';
      lines.add(
        '• ${h.title}: $pct%  (${isAr ? "سلسلة" : "streak"}: ${st.currentStreak}, ${isAr ? "القوة" : "score"}: ${st.habitScore}%)$repsLine',
      );
    }

    final fileName =
        'habit360_report_${monthDate.year}_${monthDate.month.toString().padLeft(2, '0')}.pdf';
    final path = await DeviceControls.exportArabicPdf(
      fileName: fileName,
      title: title,
      subtitle: subtitle,
      lines: lines,
    );
    if (path == null || path.isEmpty) return false;
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(path, mimeType: 'application/pdf')],
        subject: title,
      ),
    );
    return true;
  }
}
