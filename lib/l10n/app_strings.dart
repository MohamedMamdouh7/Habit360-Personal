import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

class DailyQuote {
  const DailyQuote({
    required this.en,
    required this.enAuthor,
    required this.ar,
    required this.arAuthor,
  });

  final String en;
  final String enAuthor;
  final String ar;
  final String arAuthor;
}

class AppStrings {
  const AppStrings(this.isAr);

  final bool isAr;

  static AppStrings of(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return AppStrings(locale.languageCode == 'ar');
  }

  String t(String en, String ar) => isAr ? ar : en;

  // App & Navigation
  String get appName => t('Habit360 Personal', 'عاداتي');
  String get navToday => t('Today', 'اليوم');
  String get navHabits => t('Habits', 'العادات');
  String get navStats => t('Statistics', 'الإحصائيات');
  String get navSettings => t('Settings', 'الإعدادات');

  // Today Screen
  String get today => t('Today', 'اليوم');
  String get yesterday => t('Yesterday', 'أمس');
  String get tomorrow => t('Tomorrow', 'غداً');
  String get activeHabits => t('Active habits', 'العادات المتبقية');
  String get completedHabits => t('Completed habits', 'العادات المكتملة');
  String get completed => t('Completed', 'مكتملة');
  String get cleanDay => t('Clean day', 'يوم نظيف');
  String get slipped => t('Slipped today', 'حدث تعثر اليوم');
  String get noHabitsForDay => t(
        'No habits scheduled for this day.\nTap + to build your first habit!',
        'لا توجد عادات مجدولة لهذا اليوم.\nاضغط على + لإضافة أول عادة!',
      );
  String get allDoneTitle =>
      t('All habits completed!', 'أحسنت! أكملت كل عادات اليوم');
  String get allDoneSubtitle =>
      t('Keep your streak alive tomorrow.', 'حافظ على سلسلتك مستمرة غداً.');
  String get jumpToToday => t('Back to Today', 'العودة لليوم');

  // Time of day
  String get allTimes => t('All', 'الكل');
  String get morning => t('Morning', 'الصباح');
  String get afternoon => t('Afternoon', 'الظهيرة');
  String get evening => t('Evening', 'المساء');
  String get anytime => t('Anytime', 'أي وقت');

  // Habit types
  String get buildHabit => t('Build a habit', 'بناء عادة جديدة');
  String get quitHabit => t('Break a bad habit', 'الإقلاع عن عادة سيئة');
  String get daily => t('Daily', 'يومي');
  String get weekly => t('Weekly', 'أسبوعي');
  String get monthly => t('Monthly', 'شهري');
  String get repeatEveryDay => t('Repeat every day', 'تكرار كل يوم');
  String get customWeekdays => t('Selected weekdays', 'أيام محددة بالأسبوع');
  String weeklyGoalLabel(int count) =>
      t('$count× per week', '$count مرات في الأسبوع');
  String monthlyGoalLabel(int count) =>
      t('$count× per month', '$count مرات في الشهر');
  String periodProgress(int done, int target, bool weeklyPeriod) => weeklyPeriod
      ? t('$done / $target this week', '$done / $target هذا الأسبوع')
      : t('$done / $target this month', '$done / $target هذا الشهر');
  String dailyProgress(int done, int target) => '$done / $target';
  String streakDays(int days) =>
      t('$days ${days == 1 ? 'day' : 'days'}', '$days ${days == 1 ? 'يوم' : 'أيام'}');
  String cleanStreakLabel(int days) =>
      t('Clean: $days d', 'نظيف: $days يوم');

  // New Habit Hub & Editor
  String get newHabit => t('New Habit', 'عادة جديدة');
  String get editHabit => t('Edit Habit', 'تعديل العادة');
  String get createNewHabit => t('Create new habit', 'إنشاء عادة مخصصة');
  String get recommendCategories => t(
        'We recommend you pick a habit from these categories.',
        'ننصحك باختيار عادة جاهزة من هذه التصنيفات.',
      );
  String get habitName => t('Habit name', 'اسم العادة');
  String get habitNameHint =>
      t('e.g., Read 15 pages, Drink water...', 'مثال: قراءة ١٥ صفحة، شرب الماء...');
  String get habitDirection => t('Goal type', 'نوع الهدف');
  String get frequency => t('Schedule', 'التكرار');
  String get pickWeekdays => t('Select days of the week', 'اختر أيام الأسبوع');
  String get timesPerWeek => t('Times per week', 'عدد المرات أسبوعياً');
  String get timesPerMonth => t('Times per month', 'عدد المرات شهرياً');
  String get dailyTarget => t('Daily target count', 'الهدف اليومي (عدد المرات)');
  String get timeOfDay => t('Time of day', 'وقت العادة');
  String get colorLabel => t('Color', 'اللون');
  String get iconLabel => t('Icon', 'الأيقونة');
  String get reminder => t('Reminder', 'التذكير');
  String get noReminder => t('Off', 'غير مفعل');
  String get saveHabit => t('Save Habit', 'حفظ العادة');
  String get updateHabit => t('Update Habit', 'تحديث العادة');
  String get pleaseEnterName =>
      t('Please enter a habit name', 'يرجى إدخال اسم العادة');
  String get presetAdded => t('Habit added!', 'تمت إضافة العادة!');
  String get searchPresets => t('Search habits...', 'ابحث عن عادة...');

  // Habit Detail
  String get daysSinceStarted => t('Days since started', 'الأيام منذ البداية');
  String daysSinceStartedDesc(String dateStr) => t(
        'Number of days since the starting day of the habit ($dateStr)',
        'عدد الأيام منذ تاريخ بدء هذه العادة ($dateStr)',
      );
  String get currentStreak => t('Your current streak', 'سلسلتك الحالية');
  String get currentStreakDesc => t(
        'Consecutive number of days you have completed this habit',
        'عدد الأيام المتتالية التي التزمت فيها بهذه العادة',
      );
  String get cleanDaysStreak => t('Clean days streak', 'أيام الالتزام النظيفة');
  String get cleanDaysDesc => t(
        'Consecutive days staying free from this bad habit',
        'عدد الأيام المتتالية بدون هذه العادة السيئة',
      );
  String get bestStreak => t('Best streak', 'أفضل سلسلة');
  String get totalTimesDone => t('Total times done', 'إجمالي مرات الإنجاز');
  String get totalCleanDays => t('Total clean days', 'إجمالي الأيام النظيفة');
  String get tapDateToToggle => t(
        'Tap any date to toggle completion',
        'اضغط على أي يوم لتغيير حالة الإنجاز',
      );
  String get archiveHabit => t('Archive', 'أرشفة');
  String get unarchiveHabit => t('Restore', 'استعادة');
  String get deleteHabit => t('Delete', 'حذف');
  String get deleteConfirmTitle => t('Delete habit?', 'حذف العادة؟');
  String get deleteConfirmBody => t(
        'This will permanently remove this habit and all its history.',
        'سيتم حذف هذه العادة وكل سجلها نهائياً.',
      );
  String get cancel => t('Cancel', 'إلغاء');
  String get confirm => t('Confirm', 'تأكيد');
  String remindersAt(String time) => t('Reminders: $time', 'التذكير: $time');

  // Habits Management Screen
  String get allHabits => t('All Habits', 'جميع العادات');
  String get activeTab => t('Active', 'النشطة');
  String get archivedTab => t('Archived', 'المؤرشفة');
  String get noArchivedHabits =>
      t('No archived habits yet.', 'لا توجد عادات مؤرشفة.');

  // Statistics Screen
  String get statistics => t('Statistics', 'الإحصائيات');
  String get monthlyStreak => t('Monthly Streak Calendar', 'تقويم السلاسل الشهري');
  String get habitsCompletionGraph =>
      t('Habits completion graph', 'رسم إنجاز العادات');
  String get overallCompletion => t('Overall rate', 'نسبة الالتزام');
  String get perfectDays => t('Perfect days', 'أيام مكتملة 100%');
  String get totalCheckins => t('Total check-ins', 'إجمالي الإنجازات');
  String get activeCount => t('Active habits', 'عادات نشطة');
  String get last30Days => t('Last 30 days', 'آخر ٣٠ يوماً');
  String get tapHabitBarHint => t(
        'Tap a bar to inspect habit completion',
        'اضغط على أي عمود لعرض تفاصيل العادة',
      );

  // Settings Screen
  String get settings => t('Settings', 'الإعدادات');
  String get appearance => t('Appearance', 'المظهر والثيمات');
  String get themes => t('Themes', 'الثيمات');
  String get starryNight => t('Starry Night', 'السماء المرصعة بالنجوم');
  String get starryNightDesc => t(
        'Living night sky with stars, clouds & mountains behind Today',
        'خلفية ليلية متحركة بالنجوم والسحب والجبال خلف شاشة اليوم',
      );
  String get showDailyQuote => t('Daily motivational quote', 'حكمة يومية محفزة');
  String get language => t('Language', 'اللغة');
  String get arabic => 'العربية';
  String get english => 'English';
  String get notifications => t('Notifications & Reminders', 'الإشعارات والتذكيرات');
  String get morningSummary => t('Start-of-day reminder', 'تذكير بداية اليوم');
  String get eveningSummary => t('End-of-day summary', 'ملخص نهاية اليوم');
  String get dataBackup => t('Data & Backup (Offline)', 'البيانات والنسخ الاحتياطي');
  String get exportJson => t('Export JSON Backup', 'تصدير نسخة احتياطية JSON');
  String get exportJsonDesc => t(
        'Copy or inspect all your habits & history as JSON',
        'نسخ جميع عاداتك وسجلك كملف JSON آمن',
      );
  String get importJson => t('Import JSON Backup', 'استيراد نسخة احتياطية JSON');
  String get importJsonDesc => t(
        'Paste previously exported JSON to restore your data',
        'الصق نص النسخة الاحتياطية لاستعادة بياناتك',
      );
  String get copiedToClipboard =>
      t('Backup JSON copied to clipboard!', 'تم نسخ النسخة الاحتياطية بنجاح!');
  String get importSuccess =>
      t('Backup restored successfully!', 'تمت استعادة البيانات بنجاح!');
  String get importFailed =>
      t('Invalid backup JSON format.', 'صيغة ملف JSON غير صالحة.');
  String get loadSampleData => t('Load sample habits', 'إضافة عادات تجريبية');
  String get loadSampleDataDesc => t(
        'Populate starter habits with streak history to preview',
        'إضافة عادات نموذجية بسجل إنجاز لمعاينة الإحصائيات',
      );
  String get pasteJsonHint =>
      t('Paste your exported JSON backup here...', 'الصق نص الـ JSON هنا...');
  String get restore => t('Restore', 'استعادة');
  String get copy => t('Copy', 'نسخ');
  String get close => t('Close', 'إغلاق');

  // Swipe / Skip (Freeze) / Undo / Notes
  String get doneAction => t('Done', 'تم');
  String get skipAction => t('Skip', 'تخطي');
  String get skippedFreeze => t('Skipped (Freeze)', 'متخطى (تجميد السلسلة)');
  String get skippedShort => t('Skipped', 'تم التخطي');
  String get undo => t('Undo', 'تراجع');
  String get markedDone => t('Marked as done', 'تم إنجاز العادة');
  String get markedSkipped =>
      t('Day skipped — streak protected!', 'تم تخطي اليوم مع حماية السلسلة');
  String get habitDeleted => t('Habit deleted', 'تم حذف العادة');
  String get addNote => t('Daily note', 'ملاحظة اليوم');
  String get noteHint =>
      t('Add a quick reflection or reason...', 'اكتب ملاحظة أو سبب بسيط...');
  String get save => t('Save', 'حفظ');
  String get reorderHint =>
      t('Long press & drag to reorder', 'اضغط مطولاً واسحب لإعادة الترتيب');
  String skippedDaysCount(int n) =>
      t('$n skipped', '$n يوم تخطي');

  // To-Dos
  String get navTodos => t('To-Dos', 'المهام');
  String get todosTitle => t('To-Dos', 'قائمة المهام');
  String get newTodo => t('New Task', 'مهمة جديدة');
  String get todoHint => t('What do you need to do?', 'ما الذي تريد إنجازه؟');
  String get priorityLabel => t('Priority', 'الأولوية');
  String get priorityLow => t('Low', 'منخفضة');
  String get priorityMedium => t('Medium', 'متوسطة');
  String get priorityHigh => t('High', 'عالية');
  String get noTodos =>
      t('No tasks yet. Tap + to add one!', 'لا توجد مهام حالياً. اضغط + للإضافة!');
  String get completedTasks => t('Completed', 'المهام المكتملة');
  String get pendingTasks => t('To Do', 'المهام المتبقية');
  String todosTodayCount(int n) =>
      t('$n left', '$n متبقية');

  // Focus Pomodoro Timer
  String get navFocus => t('Focus', 'التركيز');
  String get focusTitle => t('Focus Timer', 'مؤقت التركيز');
  String get focusMode => t('Focus', 'تركيز');
  String get shortBreak => t('Short Break', 'استراحة قصيرة');
  String get longBreak => t('Long Break', 'استراحة طويلة');
  String get sessionNameHint =>
      t('Tap to name this session', 'اضغط لتسمية الجلسة');
  String get linkHabit => t('Link to habit', 'ربط بعادة');
  String get noLinkedHabit => t('None', 'بدون ربط');
  String get start => t('Start', 'ابدأ');
  String get pause => t('Pause', 'إيقاف مؤقت');
  String get reset => t('Reset', 'إعادة');
  String get focusComplete =>
      t('Focus session completed!', 'أحسنت! اكتملت جلسة التركيز');
  String get totalFocusToday => t('Today', 'اليوم');
  String get totalFocusAll => t('Total', 'الإجمالي');
  String get recentSessions => t('Recent sessions', 'الجلسات الأخيرة');
  String minutesShort(int m) => t('$m min', '$m د');

  // Heatmap, Weekly Comparison & Milestones
  String get yearHeatmap => t('Consistency Heatmap', 'خريطة الالتزام');
  String get weeklyComparison => t('This week vs last week', 'مقارنة هذا الأسبوع بالسابق');
  String get thisWeek => t('This week', 'هذا الأسبوع');
  String get lastWeek => t('Last week', 'الأسبوع الماضي');
  String get milestones => t('Streak Milestones', 'أوسمة الإنجاز');
  String milestoneDays(int d) => t('$d Days', '$d يوم');
  String get milestoneUnlocked => t('Unlocked!', 'مفتوح');

  // PIN Lock
  String get security => t('Security & Privacy', 'الأمان والخصوصية');
  String get appLock => t('Passcode Lock (PIN)', 'قفل التطبيق برقم سري');
  String get appLockDesc =>
      t('Require a 4-digit PIN when opening the app', 'طلب رقم سري من 4 أرقام عند فتح التطبيق');
  String get changePin => t('Change PIN', 'تغيير الرقم السري');
  String get enterPin => t('Enter your PIN', 'أدخل الرقم السري');
  String get createPin => t('Create a 4-digit PIN', 'اختر رقماً سرياً من 4 أرقام');
  String get confirmPin => t('Confirm your PIN', 'أعد إدخال الرقم السري');
  String get wrongPin => t('Incorrect PIN, try again', 'الرقم السري غير صحيح');
  String get pinsDoNotMatch =>
      t('PINs do not match', 'الرقمان غير متطابقين');
  String get pinEnabled => t('PIN lock enabled', 'تم تفعيل القفل برقم سري');
  String get pinDisabled => t('PIN lock disabled', 'تم إلغاء القفل برقم سري');

  // Backup File Sharing
  String get exportFile => t('Share / Save JSON File', 'حفظ أو مشاركة ملف JSON');
  String get importFile => t('Pick JSON File', 'اختيار ملف JSON من الجهاز');
  String get copyPasteBackup =>
      t('Copy / Paste JSON Text', 'نسخ أو لصق نص JSON');
  String get changeTime => t('Change time', 'تغيير الوقت');

  // Phase 2 strings
  String get firstDayOfWeek => t('First day of week', 'أول يوم في الأسبوع');
  String get saturday => t('Saturday', 'السبت');
  String get sunday => t('Sunday', 'الأحد');
  String get monday => t('Monday', 'الاثنين');
  String get customAccent => t('Custom accent color', 'اللون المميز');
  String get resetDefault => t('Default', 'افتراضي');
  String get customizeToday => t('Today screen cards', 'تخصيص شاشة اليوم');
  String get showFocusCard => t('Show Focus card', 'إظهار بطاقة التركيز');
  String get showTodosCard => t('Show To-Dos card', 'إظهار بطاقة المهام');
  String get biometrics => t('Unlock with biometrics', 'الفتح بالبصمة');
  String get biometricsDesc =>
      t('Use fingerprint / face unlock when opening', 'استخدام بصمة الإصبع أو الوجه لفتح التطبيق');
  String get autoLock => t('Auto-lock on background', 'قفل تلقائي عند الخروج');
  String get autoLockDesc =>
      t('Lock immediately when leaving the app', 'إعادة القفل تلقائياً عند العودة للتطبيق');
  String get freezeQuota => t('Monthly Freeze limit', 'رصيد التخطي الشهري (Freeze)');
  String get freezeQuotaDesc =>
      t('Limit skipped days per month to protect streak value', 'تحديد حد أقصى لأيام التخطي في الشهر');
  String freezeRemaining(int left, int max) =>
      t('$left / $max freezes left this month', 'متبقي $left من $max تخطي هذا الشهر');
  String get freezeQuotaReached => t(
        'Monthly freeze limit reached!',
        'انتهى رصيد التخطي (Freeze) لهذا الشهر!',
      );
  String get routineBundlesTitle => t('Quick Routine Bundles', 'قوالب روتين جاهزة');
  String bundleAdded(String name) => t('Added bundle: $name', 'تمت إضافة: $name');
  String get subtasksTitle => t('Routine sub-steps', 'خطوات فرعية للعادة');
  String get addSubtaskHint => t('Add a step (e.g. Drink water)...', 'أضف خطوة فرعية...');
  String get quitSavingsTitle => t('Daily savings (optional)', 'التوفير اليومي (اختياري)');
  String get moneySavedPerDay => t('Money saved / day (EGP)', 'المبلغ الموفر يومياً (ج.م)');
  String get minutesSavedPerDay => t('Minutes saved / day', 'الوقت الموفر يومياً (دقيقة)');
  String get totalSavedTitle => t('Total saved so far', 'إجمالي ما وفّرته حتى الآن');
  String moneyEgp(String val) => t('$val EGP', '$val ج.م');
  String get weeklyReviewTitle => t('Weekly Review', 'المراجعة الأسبوعية');
  String get bestHabitLabel => t('Top habit', 'الأفضل التزاماً');
  String get needsFocusLabel => t('Needs focus', 'تحتاج اهتمام');
  String get exportCsv => t('Export Monthly CSV Report', 'تصدير تقرير شهري CSV');
  String get exportCsvDesc =>
      t('Share a spreadsheet-ready report of your habits', 'مشاركة تقرير منظم قابل للفتح في Excel');
  String get autoBackupTitle => t('Auto Local Backup', 'النسخ الاحتياطي التلقائي');
  String get autoBackupNever => t('Not created yet', 'لم تُنشأ نسخة بعد');
  String lastBackupLabel(String date) => t('Last backup: $date', 'آخر نسخة: $date');
  String get backupNow => t('Back up now', 'نسخ الآن');
  String get restoreAutoBackup => t('Restore last', 'استعادة الأخيرة');
  String get autoBackupDone => t('Local backup saved!', 'تم حفظ نسخة احتياطية على الجهاز!');
  String get zenMode => t('Full screen', 'وضع التركيز الكامل');
  String get exitZenMode => t('Exit', 'خروج');

  // Flexible Goal Units & Incremental Progress Dialog
  String get goalUnitLabel => t('Goal unit', 'نوع / وحدة الهدف');
  String get unitCheck => t('Simple check', 'إنجاز بسيط ✓');
  String get unitTimes => t('Times', 'مرات');
  String get unitPages => t('Pages', 'صفحات');
  String get unitMinutes => t('Minutes', 'دقائق');
  String get unitGlasses => t('Glasses', 'أكواب');
  String get unitKm => t('km', 'كم');
  String get unitCustom => t('Custom', 'مخصص');
  String get customUnitHint =>
      t('e.g., tasbeeh, chapters, sets...', 'مثال: تسبيحة، آية، جزء، مجموعة...');
  String get targetValueLabel => t('Target amount', 'العدد المطلوب');
  String get targetValueHint => t('e.g., 1000', 'مثال: 1000');
  String get logProgressTitle => t('Log progress', 'تسجيل الإنجاز');
  String get howMuchDonePrompt =>
      t('How much did you complete now?', 'كم أنجزت الآن؟');
  String remainingLabel(int left, String unit) => unit.isEmpty
      ? t('Remaining: $left', 'المتبقي: $left')
      : t('Remaining: $left $unit', 'المتبقي: $left $unit');
  String completedOfTarget(int done, int target, String unit) => unit.isEmpty
      ? '$done / $target'
      : '$done / $target $unit';
  String get completeRemainingBtn => t('Complete remaining', 'إكمال المتبقي');
  String get resetTodayBtn => t('Reset today', 'تصفير اليوم');
  String enterValidNumber(int max) => t(
        'Enter a number between 1 and $max',
        'أدخل رقماً بين 1 و $max',
      );
  String get addProgressBtn => t('Add', 'إضافة');

  // Do7a Hub Sync
  String get do7aSectionTitle => t('Do7a Hub Sync', 'الربط مع Do7a Hub');
  String get do7aLocalFolder =>
      t('Local SAF folder (Do7aHubSync)', 'المجلد المحلي (Do7aHubSync)');
  String get do7aPickFolder => t('Pick folder', 'اختيار مجلد');
  String get do7aChangeFolder => t('Change folder', 'تغيير المجلد');
  String get do7aNoFolder => t('No folder selected', 'لم يتم اختيار مجلد');
  String get do7aCloudSync =>
      t('Google Drive auto-sync', 'مزامنة تلقائية مع Google Drive');
  String get do7aCloudSyncDesc => t(
        'Uploads habits360_summary.json on exit via WorkManager when online & changed',
        'يرفع الملف عبر WorkManager عند الخروج بشرط توفر إنترنت وتغير الـ hash',
      );
  String get do7aUseAppData =>
      t('Use Drive appDataFolder', 'استخدام مجلد appDataFolder');
  String get do7aTokenLabel =>
      t('Drive OAuth Token (optional)', 'رمز Google Drive OAuth (اختياري)');
  String get do7aTokenHint =>
      t('Paste access token for background Drive upload', 'الصق رمز OAuth للرفع السحابي التلقائي');
  String get do7aSyncNow => t('Sync now', 'مزامنة الآن');
  String get do7aShareSummary =>
      t('Share habits360_summary.json', 'مشاركة habits360_summary.json');
  String get do7aCopySummary =>
      t('Copy JSON summary', 'نسخ ملخص JSON');
  String get do7aLastSyncNever => t('Never synced yet', 'لم تتم المزامنة بعد');
  String do7aLastSyncAt(String iso) =>
      t('Last sync: ${iso.split("T").first}', 'آخر مزامنة: ${iso.split("T").first}');
  String get do7aSummaryCopied =>
      t('habits360_summary.json copied!', 'تم نسخ habits360_summary.json!');

  String themeName(AppThemeMode mode) {
    return switch (mode) {
      AppThemeMode.darkBlue => t('Dark Blue', 'أزرق داكن'),
      AppThemeMode.dark => t('Dark', 'داكن'),
      AppThemeMode.purple => t('Purple', 'بنفسجي'),
      AppThemeMode.pink => t('Pink', 'وردي'),
      AppThemeMode.light => t('Light', 'فاتح'),
    };
  }

  /// Weekday short labels (1 = Mon .. 7 = Sun).
  String weekdayShort(int weekday) {
    const en = ['', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const ar = ['', 'إثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة', 'سبت', 'أحد'];
    return isAr ? ar[weekday] : en[weekday];
  }

  /// Weekday single/mini letter for pickers (1 = Mon .. 7 = Sun).
  String weekdayMini(int weekday) {
    const en = ['', 'M', 'T', 'W', 'T', 'F', 'S', 'S'];
    const ar = ['', 'ن', 'ث', 'ر', 'خ', 'ج', 'س', 'ح'];
    return isAr ? ar[weekday] : en[weekday];
  }

  String monthName(int month) {
    const en = [
      '',
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    const ar = [
      '',
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر',
    ];
    return isAr ? ar[month] : en[month];
  }

  String monthShort(int month) {
    const en = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return isAr ? monthName(month) : en[month];
  }

  String formatDateShort(DateTime d) {
    final m = monthShort(d.month);
    final day = d.day.toString().padLeft(2, '0');
    return isAr ? '$day $m ${d.year}' : '$m $day, ${d.year}';
  }

  String formatTime(int hour, int minute) {
    final isPm = hour >= 12;
    final h12 = hour % 12 == 0 ? 12 : hour % 12;
    final hh = h12.toString().padLeft(2, '0');
    final mm = minute.toString().padLeft(2, '0');
    final suffix = isAr ? (isPm ? 'م' : 'ص') : (isPm ? 'PM' : 'AM');
    return '$hh:$mm $suffix';
  }

  static const List<DailyQuote> quotes = [
    DailyQuote(
      en: 'A goal is a dream with a deadline.',
      enAuthor: 'Napoleon Hill',
      ar: 'الهدف هو حلمٌ له موعد نهائي.',
      arAuthor: 'نابليون هيل',
    ),
    DailyQuote(
      en: 'We are what we repeatedly do. Excellence is not an act, but a habit.',
      enAuthor: 'Will Durant',
      ar: 'نحن نتاج ما نفعله باستمرار؛ التميز ليس فعلاً عابراً بل عادة.',
      arAuthor: 'ويل ديورانت',
    ),
    DailyQuote(
      en: 'Small daily improvements over time lead to stunning results.',
      enAuthor: 'Robin Sharma',
      ar: 'التحسينات الصغيرة اليومية تقود مع الوقت إلى نتائج مذهلة.',
      arAuthor: 'روبن شارما',
    ),
    DailyQuote(
      en: 'The most beloved deeds to Allah are those done consistently, even if small.',
      enAuthor: 'Prophetic Wisdom',
      ar: 'أحب الأعمال إلى الله أدومها وإن قلّ.',
      arAuthor: 'حديث شريف',
    ),
    DailyQuote(
      en: 'You do not rise to the level of your goals. You fall to the level of your systems.',
      enAuthor: 'James Clear',
      ar: 'أنت لا ترتقي لمستوى أهدافك، بل تنزل لمستوى عاداتك ونظامك اليومي.',
      arAuthor: 'جيمس كلير',
    ),
    DailyQuote(
      en: 'Success is the sum of small efforts, repeated day in and day out.',
      enAuthor: 'Robert Collier',
      ar: 'النجاح هو مجموع جهود صغيرة تتكرر يوماً بعد يوم.',
      arAuthor: 'روبرت كولير',
    ),
    DailyQuote(
      en: 'Discipline is choosing between what you want now and what you want most.',
      enAuthor: 'Abraham Lincoln',
      ar: 'الانضباط هو أن تختار بين ما تريده الآن وما تريده أكثر في حياتك.',
      arAuthor: 'أبراهام لينكولن',
    ),
  ];

  DailyQuote quoteForDate(DateTime date) {
    final index = date.difference(DateTime(2025, 1, 1)).inDays.abs() % quotes.length;
    return quotes[index];
  }
}
