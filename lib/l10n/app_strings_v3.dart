import 'app_strings.dart';

/// Bilingual helper strings for v3.0 features:
/// Dhikr sequences, volume counting, keep-screen-on, font size, weather & Egypt cities,
/// prayer-relative reminders, Khatmah tracker, Routines, Monthly Recap, Total Reps, CSV/PDF export.
extension AppStringsV3 on AppStrings {
  // --- Weather & City ---
  String get cityLabel => t('City (Weather & Prayer times)', 'المدينة (الطقس ومواقيت الصلاة)');
  String get weatherEnabledLabel =>
      t('Show weather in Today header', 'عرض الطقس أعلى شاشة اليوم');
  String get liveWeatherBgLabel =>
      t('Interactive weather sky background', 'خلفية الطقس التفاعلية');
  String get liveWeatherBgDesc => t(
        'Dynamic day/night sky with sun, moon phase, clouds, fog & rain matching live weather',
        'سماء تفاعلية تتغير حسب الوقت والطقس (شمس، قمر، نجوم، سحب، ضباب، مطر ورعد)',
      );
  String get weatherRefreshTooltip => t('Refresh weather', 'تحديث الطقس');
  String get weatherOffline => t('Offline', 'بدون نت');

  // --- Counter Enhancements ---
  String get volumeCountingLabel =>
      t('Volume buttons counting', 'العد بأزرار الصوت');
  String get volumeCountingOn =>
      t('Volume keys count down', 'أزرار الصوت تعدّ تنازلياً');
  String get volumeCountingOff =>
      t('Volume keys normal', 'أزرار الصوت عادية');
  String get keepScreenOnLabel =>
      t('Keep screen on', 'منع قفل الشاشة');
  String get keepScreenOnEnabled =>
      t('Screen stays awake', 'الشاشة هتفضل شغالة');
  String get keepScreenOnDisabled =>
      t('Normal screen timeout', 'قفل الشاشة التلقائي مفعّل');
  String dhikrStepProgress(int current, int total) =>
      isAr ? 'الذكر $current من $total' : 'Step $current of $total';
  String get dhikrSequenceLabel =>
      t('Multi-step Dhikr Sequence (optional)', 'تسلسل أذكار داخل العادة (اختياري)');
  String get dhikrSequenceHint => t(
        'Finish step 1 and the counter moves automatically to step 2 (e.g. 33-33-34).',
        'تخلص الذكر الأول فينتقل العداد تلقائي للي بعده (زي تسبيح 33-33-34).',
      );
  String get addDhikrStepBtn => t('Add step', 'إضافة ذكر للتسلسل');
  String get dhikrStepTextHint => t('Dhikr phrase', 'نص الذكر');
  String get dhikrStepCountHint => t('Count', 'العدد');
  String get presetTasbih33 =>
      t('Load 33-33-34 Tasbih', 'إضافة تسبيح ٣٣-٣٣-٣٤');

  // --- Prayer-Relative Reminders ---
  String get prayerReminderTitle =>
      t('Prayer-time reminder (Egypt)', 'تذكير مرتبط بمواقيت الصلاة (مصر)');
  String get prayerReminderDesc => t(
        'Auto-adjusts daily across seasons using offline Egyptian calculation',
        'بيتظبط تلقائياً مع تغيّر الفصول بدون نت حسب مدينتك',
      );
  String get prayerBefore => t('Before', 'قبل');
  String get prayerAfter => t('After', 'بعد');
  String get prayerAt => t('At Adhan', 'عند الأذان');
  String get prayerClear => t('None', 'بدون');

  // --- Khatmah Tracker ---
  String get khatmahTitle => t('Quran Khatmah', 'ختمة القرآن');
  String get khatmahSubtitle => t(
        'Track your 604-page reading progress, Juz, Surah & projected finish',
        'تابع صفحتك والجزء والسورة وموعد الختمة المتوقع',
      );
  String get khatmahStartBtn => t('Start / Edit Plan', 'بدء / تعديل الخطة');
  String get khatmahTargetDays => t('Target days', 'عدد أيام الختمة');
  String get khatmahCurrentPage => t('Current page (1–604)', 'الصفحة الحالية (1–604)');
  String get khatmahDailyGoal => t('Daily target', 'الورد اليومي');
  String get khatmahEstimatedFinish => t('Projected finish', 'موعد الختم المتوقع');
  String get khatmahRemainingPages => t('Remaining pages', 'الصفحات المتبقية');
  String khatmahPagesLabel(int p) => isAr ? '$p صفحة' : '$p pages';
  String khatmahCompletedToast(int count) => isAr
      ? 'مبارك! أتممت الختمة رقم $count 🎉'
      : 'Congratulations! Khatmah #$count completed 🎉';
  String get khatmahStartNew => t('Start new Khatmah', 'ابدأ ختمة جديدة');

  // --- Routines ---
  String get startRoutineBtn => t('Start routine', 'ابدأ الروتين');
  String get routineTitle => t('Routine Runner', 'تشغيل الروتين');
  String get routineSkipBtn => t('Skip', 'تخطي');
  String get routineDoneBtn => t('Mark Done', 'تم ✓');
  String get routineFinishedTitle =>
      t('Routine complete! 🎉', 'أحسنت! خلصت الروتين 🎉');
  String routineFinishedBody(int done, int total) => isAr
      ? 'أنجزت $done من $total عادات في هذا الروتين.'
      : 'You completed $done of $total habits in this routine.';
  String get routineOpenCounter => t('Open counter', 'افتح العداد');

  // --- Monthly Recap, Total Reps, CSV/PDF ---
  String get monthlyRecapTitle => t('Monthly Recap', 'الملخص الشهري');
  String get shareRecapBtn => t('Share Recap Image', 'مشاركة صورة الملخص');
  String get totalRepsTitle => t('Total Reps & Adhkar', 'إجمالي التسبيح والتكرارات');
  String get thisMonthShort => t('This month', 'هذا الشهر');
  String get allTimeShort => t('All time', 'الإجمالي');
  String get exportReportsTitle => t('Export Reports', 'تصدير التقارير');
  String get exportCsvBtn => t('Export CSV (Excel)', 'تصدير CSV (Excel)');
  String get exportPdfBtn => t('Export PDF Report', 'تصدير تقرير PDF');
  String get exportPdfFailed => t(
        'PDF export is available on Android devices',
        'تصدير PDF متاح على أندرويد',
      );
  String get bestHabitLabel => t('Top habit', 'أفضل عادة');
}
