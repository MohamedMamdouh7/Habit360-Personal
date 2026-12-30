import '../models/habit.dart';
import 'app_strings.dart';

/// Bilingual helper strings for v2.0 features (interval scheduling, pause/vacation,
/// categories, slip triggers, habit score, trash, quiet hours, encrypted backups, etc.).
extension AppStringsV2 on AppStrings {
  // --- Interval Scheduling ---
  String get intervalLabel => t('Interval', 'كل فترة');
  String get repeatEveryLabel => t('Repeat every', 'التكرار كل');
  String get intervalDays => t('Days', 'أيام');
  String get intervalWeeks => t('Weeks', 'أسابيع');
  String get intervalMonths => t('Months', 'شهور');
  String get anchorModeLabel => t('Next due calculation', 'حساب الموعد القادم');
  String get anchorStartDate => t('Fixed from start date', 'ثابت من تاريخ البداية');
  String get anchorLastCompleted =>
      t('From last completion', 'من آخر مرة تنفيذ');
  String get anchorLastCompletedHint => t(
        'Great for watering plants or maintenance: shifting today shifts the next due date.',
        'ممتاز لسقاية الزرع أو الصيانة: لو اتأخرت يحسب الموعد الجاي من النهارده.',
      );

  String intervalSummary(int value, IntervalUnit unit) {
    if (isAr) {
      if (value == 1) {
        return switch (unit) {
          IntervalUnit.days => 'كل يوم',
          IntervalUnit.weeks => 'كل أسبوع',
          IntervalUnit.months => 'كل شهر',
        };
      }
      if (value == 2) {
        return switch (unit) {
          IntervalUnit.days => 'كل يومين (يوم ويوم)',
          IntervalUnit.weeks => 'كل أسبوعين',
          IntervalUnit.months => 'كل شهرين',
        };
      }
      return switch (unit) {
        IntervalUnit.days => 'كل $value أيام',
        IntervalUnit.weeks => 'كل $value أسابيع',
        IntervalUnit.months => 'كل $value شهور',
      };
    }
    final unitName = switch (unit) {
      IntervalUnit.days => value == 1 ? 'day' : 'days',
      IntervalUnit.weeks => value == 1 ? 'week' : 'weeks',
      IntervalUnit.months => value == 1 ? 'month' : 'months',
    };
    return value == 1 ? 'Every $unitName' : 'Every $value $unitName';
  }

  String scheduleLabelForHabit(Habit habit) {
    return switch (habit.scheduleType) {
      HabitScheduleType.daily =>
        habit.isEveryDay ? repeatEveryDay : customWeekdays,
      HabitScheduleType.weekly => weeklyGoalLabel(habit.targetPerPeriod),
      HabitScheduleType.monthly => monthlyGoalLabel(habit.targetPerPeriod),
      HabitScheduleType.interval =>
        intervalSummary(habit.intervalValue, habit.intervalUnit),
    };
  }

  String nextDueLabel(DateTime? due, int overdueDays, DateTime today) {
    if (due == null) return '';
    if (overdueDays > 0) {
      return isAr
          ? 'متأخرة $overdueDays ${overdueDays == 1 ? "يوم" : "أيام"}'
          : 'Overdue ${overdueDays}d';
    }
    final diff = dateOnly(due).difference(dateOnly(today)).inDays;
    if (diff == 0) return t('Due today', 'مستحقة اليوم');
    if (diff == 1) return t('Next: tomorrow', 'الموعد القادم: غداً');
    if (diff < 0) {
      final abs = diff.abs();
      return isAr ? 'متأخرة $abs يوم' : 'Overdue ${abs}d';
    }
    return isAr
        ? 'الموعد القادم: بعد $diff ${diff == 2 ? "يومين" : (diff <= 10 ? "أيام" : "يوم")}'
        : 'Next in ${diff}d';
  }

  // --- Categories ---
  String get categoryLabel => t('Category', 'التصنيف');
  String get allCategories => t('All', 'الكل');
  String categoryName(String key) => switch (key) {
        'spiritual' => t('Spiritual', 'ديني'),
        'health' => t('Health', 'صحة'),
        'work' => t('Work', 'شغل'),
        'study' => t('Study', 'دراسة'),
        'home' => t('Home & Plants', 'بيت وزرع'),
        'finance' => t('Finance', 'فلوس'),
        '' => t('None', 'بدون'),
        _ => key,
      };

  // --- Slip Triggers ---
  String get slipTriggerTitle => t('What triggered this slip?', 'إيه سبب التعثّر؟');
  String get slipTriggersChartTitle =>
      t('Top Slip Triggers', 'أكتر أسباب التعثّر');
  String slipTriggerName(String key) => switch (key) {
        'boredom' => t('Boredom', 'ملل'),
        'stress' => t('Stress', 'توتر'),
        'lateNight' => t('Late night', 'سهر'),
        'social' => t('Social pressure', 'ضغط اجتماعي'),
        'fatigue' => t('Fatigue', 'إرهاق'),
        _ => t('Other', 'سبب آخر'),
      };

  // --- Pause, Vacation, Snooze, End Date ---
  String get pausedBadge => t('Paused', 'متوقفة مؤقتاً');
  String get pauseHabit => t('Pause habit', 'إيقاف مؤقت');
  String get resumeHabit => t('Resume habit', 'استئناف العادة');
  String get snoozeTomorrow => t('Snooze to tomorrow', 'تأجيل لبكره');
  String get snoozedDone => t('Moved to tomorrow', 'تم التأجيل لبكره');
  String get endDateLabel => t('End date / challenge goal', 'تاريخ انتهاء / تحدّي');
  String get noEndDate => t('No end date (ongoing)', 'بدون تاريخ انتهاء');
  String get vacationModeTitle => t('Vacation / Pause Mode', 'وضع الإجازة العام');
  String get vacationModeDesc => t(
        'Protects all streaks and pauses reminders while resting or traveling',
        'يحمي كل السلاسل ويوقف التذكيرات مؤقتاً وقت السفر أو التعب',
      );
  String get vacationBanner => t(
        'Vacation Mode is active — streaks are safely protected 🏖️',
        'وضع الإجازة مفعّل — كل سلاسل الالتزام محمية 🏖️',
      );

  // --- Extra Reminders, Smart Nudge, Quick Increments, Gradient ---
  String get extraRemindersLabel => t('Extra reminders', 'تذكيرات إضافية');
  String get addReminderBtn => t('Add reminder', 'إضافة تذكير');
  String get smartNudgeLabel => t('Smart end-of-day nudge', 'تذكير تصاعدي ذكي');
  String get smartNudgeDesc => t(
        'Reminds you 2 hours before day reset if still pending',
        'يبعتلك تذكير لطيف قبل نهاية اليوم بساعتين لو معملتهاش',
      );
  String get quickStepsLabel => t('Quick increment buttons', 'أزرار زيادة سريعة');
  String get quickStepsHint => t('Comma separated (e.g. 1, 10, 100)', 'مفصولة بفاصلة مثل: 1, 10, 100');
  String get cardGradientLabel => t('Subtle card gradient', 'تدرّج لوني خفيف للبطاقة');

  // --- Analytics & Share ---
  String get habitScoreLabel => t('Habit Score', 'قوة العادة');
  String get avgHabitScore => t('Avg Strength', 'متوسط القوة');
  String get weekdayInsightsTitle => t('Best & Weakest Days', 'أفضل وأضعف أيامك');
  String get bestDayLabel => t('Best day', 'أعلى التزام');
  String get weakestDayLabel => t('Needs care', 'أكتر يوم تفويت');
  String get monthlyComparison => t('Month vs Month', 'مقارنة الشهر');
  String get thisMonth => t('This month', 'هذا الشهر');
  String get lastMonth => t('Last month', 'الشهر الماضي');
  String get fullYearLabel => t('365d', 'سنة كاملة');
  String get weeks16Label => t('16w', '16 أسبوع');
  String get combinedQuitSavings =>
      t('Total Quit Savings', 'إجمالي التوفير من الإقلاع');
  String get shareCardBtn => t('Share Achievement Card', 'مشاركة بطاقة الإنجاز');
  String get overdueSectionTitle => t('Overdue', 'متأخرة');

  String weekdayFullName(int isoWeekday) => switch (isoWeekday) {
        DateTime.monday => t('Monday', 'الاثنين'),
        DateTime.tuesday => t('Tuesday', 'الثلاثاء'),
        DateTime.wednesday => t('Wednesday', 'الأربعاء'),
        DateTime.thursday => t('Thursday', 'الخميس'),
        DateTime.friday => t('Friday', 'الجمعة'),
        DateTime.saturday => t('Saturday', 'السبت'),
        DateTime.sunday => t('Sunday', 'الأحد'),
        _ => '',
      };

  // --- Search, Filters, Trash ---
  String get searchHabitsHint => t('Search habits...', 'ابحث في عاداتك...');
  String get filterAll => t('All', 'الكل');
  String get filterOverdue => t('Overdue', 'متأخرة');
  String get filterPaused => t('Paused', 'متوقفة');
  String get filterQuit => t('Quit', 'إقلاع');
  String get trashTitle => t('Recently Deleted (Trash)', 'سلة المحذوفات');
  String get trashEmpty => t('Trash is empty', 'سلة المحذوفات فارغة');
  String get emptyTrashBtn => t('Empty trash', 'إفراغ السلة');
  String get restoreBtn => t('Restore', 'استرجاع');
  String get deleteForeverBtn => t('Delete forever', 'حذف نهائي');
  String trashDaysLeft(int days) =>
      isAr ? 'يتبقى $days يوم قبل الحذف' : '${days}d left';

  // --- Customization & Settings ---
  String get compactViewLabel => t('Compact habit cards', 'عرض مضغوط للبطاقات');
  String get hapticsLabel => t('Haptic feedback', 'اهتزاز خفيف عند التفاعل');
  String get soundLabel => t('Sound effects', 'أصوات التنبيه والتأكيد');
  String get fontScaleLabel => t('Text size', 'حجم الخط');
  String get fontSmall => t('Small', 'صغير');
  String get fontMedium => t('Medium', 'متوسط');
  String get fontLarge => t('Large', 'كبير');
  String get dayResetHourLabel => t('Day starts at', 'بداية اليوم المنطقية');
  String get dayResetHourDesc => t(
        'Keep late-night check-ins on the same day until this hour',
        'لو بتسهر بعد 12، خلي اليوم الجديد يبدأ مثلاً 3 أو 4 الفجر',
      );
  String get quietHoursLabel => t('Quiet Hours', 'ساعات الهدوء');
  String get quietHoursDesc => t(
        'Avoid sending reminders during sleep window',
        'منع إشعارات التذكير في أوقات النوم',
      );
  String get hiddenCategoriesLabel =>
      t('Hide categories on Today', 'إخفاء تصنيفات من شاشة اليوم');
  String get navTabsLabel => t('Bottom tabs', 'تخصيص التبويبات السفلية');
  String get encryptBackupTitle =>
      t('Encrypt backup with password', 'تشفير النسخة الاحتياطية بكلمة سر');
  String get passwordHint => t('Password (optional)', 'كلمة السر (اختياري)');
  String get enterPasswordTitle =>
      t('Enter backup password', 'أدخل كلمة سر النسخة الاحتياطية');
  String get restoreAutoBackupBtn => t('Restore auto backup', 'استعادة التلقائية');
  String get do7aExtendedToggle =>
      t('Also write habits360_extended.json', 'حفظ ملف habits360_extended.json الإضافي');
  String get do7aExtendedDesc => t(
        'Keeps habits360_summary.json strictly unchanged (10 fields)',
        'يحافظ على habits360_summary.json بنفس الـ 10 حقول بالظبط',
      );

  // --- To-Do Recurrence ---
  String get recurrenceLabel => t('Repeat', 'التكرار');
  String get recurrenceNone => t('Once', 'مرة واحدة');
  String get todoSubtasksLabel => t('Subtasks', 'مهام فرعية');
  String get todoReminderLabel => t('Task reminder', 'تذكير للمهمة');

  // --- Focus Stats ---
  String get focusWeekLabel => t('This week', 'هذا الأسبوع');
  String get focusMonthLabel => t('This month', 'هذا الشهر');
  String get focusTopHabitLabel => t('Most focused habit', 'أكتر عادة ركزت فيها');
  String get focusAutoCreditNote => t(
        'Linked minute-habits auto-add session duration!',
        'العادات المقاسة بالدقائق تُحدَّث تلقائياً بمدة الجلسة!',
      );

  // --- Interactive Countdown Counter & Dhikr / Supplications ---
  String get startCounterBtn => t('Start', 'ابدأ');
  String get openCounterBtn => t('Start Counter', 'ابدأ العداد');
  String get dhikrFieldLabel =>
      t('Dhikr / Supplication text (optional)', 'نص الذكر / الدعاء (اختياري)');
  String get dhikrFieldHint => t(
        'Write what you will say while counting...',
        'اكتب الذكر أو الدعاء اللي هتقوله أثناء العد...',
      );
  String get dhikrFieldHelper => t(
        'Shown prominently above the tap counter box when you tap Start.',
        'هيظهر النص ده مكتوب فوق مربع العداد لما تدوس ابدأ.',
      );
  String get dhikrQuickPicksLabel =>
      t('Quick adhkar & supplications', 'أذكار وأدعية جاهزة');
  String get counterTapHint =>
      t('Tap inside the box to count down', 'اضغط داخل المربع للعد التنازلي');
  String get counterRemainingTitle => t('Remaining', 'المتبقي');
  String get counterCompletedTitle =>
      t('Well done! Habit completed 🎉', 'أحسنت! خلصت العادة 🎉');
  String counterCompletedBody(String title, int target, String unit) {
    final u = unit.trim().isEmpty ? '' : ' $unit';
    return isAr
        ? 'تقبّل الله منك! أتممت "$title" ($target$u).'
        : 'Great job! You completed "$title" ($target$u).';
  }

  String get counterDoneConfirmBtn => t('OK, Mark Done', 'تمام، تمّت العادة');
  String get counterUndoTapBtn => t('Undo tap', 'تراجع خطوة');
  String get counterResetBtn => t('Reset', 'إعادة من الأول');
  String counterSavedProgress(int done, int target) => isAr
      ? 'تم حفظ التقدم: \u2066$done / $target\u2069'
      : 'Progress saved: $done / $target';
  String counterProgressLabel(int done, int target) =>
      isAr ? 'المنجز: $done / $target' : 'Done: $done / $target';
  String get counterExtraRoundBadge =>
      t('Completed today · extra round', 'تمّت النهارده · جولة إضافية');
  String get counterDoneBackBtn => t('Done', 'تم');

  // --- Vibration & Celebration Toggles ---
  String get hapticsDesc =>
      t('Includes the interactive dhikr counter', 'يشمل العداد التفاعلي للأذكار');
  String get hapticsOnTooltip => t('Vibration on (tap to mute)', 'الاهتزاز شغال (اضغط للإيقاف)');
  String get hapticsOffTooltip => t('Vibration off (tap to enable)', 'الاهتزاز متوقف (اضغط للتشغيل)');
  String get hapticsTurnedOn => t('Vibration enabled', 'تم تفعيل الاهتزاز');
  String get hapticsTurnedOff => t('Vibration muted', 'تم إيقاف الاهتزاز');
  String get celebrationLabel =>
      t('Celebration after completing a habit', 'الاحتفال بعد إنجاز أي عادة');
  String get celebrationDesc => t(
        'Show confetti when checking off any habit (dhikr counter completion message always stays on)',
        'عرض تأثير احتفال عند إتمام أي عادة من بره (رسالة إتمام عداد الأذكار ثابتة دايماً)',
      );
}
