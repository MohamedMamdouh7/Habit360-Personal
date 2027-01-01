import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_habit_tracker/data/do7a_sync_service.dart';
import 'package:my_habit_tracker/data/egypt_cities.dart';
import 'package:my_habit_tracker/data/prayer_times.dart';
import 'package:my_habit_tracker/data/quran_data.dart';
import 'package:my_habit_tracker/data/report_exporter.dart';
import 'package:my_habit_tracker/data/weather_service.dart';
import 'package:my_habit_tracker/main.dart';
import 'package:my_habit_tracker/models/habit.dart';
import 'package:my_habit_tracker/screens/counter_screen.dart';
import 'package:my_habit_tracker/screens/focus_screen.dart';
import 'package:my_habit_tracker/screens/habit_editor_screen.dart';
import 'package:my_habit_tracker/screens/khatmah_screen.dart';
import 'package:my_habit_tracker/state/app_state.dart';
import 'package:my_habit_tracker/theme/app_theme.dart';
import 'package:my_habit_tracker/theme/starry_night_bg.dart';
import 'package:my_habit_tracker/widgets/tab_header_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.personal.habittracker/widget'),
      (call) async => null,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.personal.habittracker/device'),
      (call) async => null,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.personal.habittracker/do7a_sync'),
      (call) async {
        switch (call.method) {
          case 'getSafFolderName':
            return 'Do7aHubSync';
          case 'writeLocalSummary':
          case 'enqueueCloudSync':
            return true;
          default:
            return null;
        }
      },
    );
  });

  test(
      'AppState starts clean, handles flexible target units, incremental progress clamping, freeze streaks, notes, todos, focus, PIN, and JSON backup',
      () async {
    final state = AppState();
    await state.load();
    // Fresh install must start completely clean (no sample habits!)
    expect(state.activeHabits.isEmpty, isTrue);

    final today = dateOnly(DateTime.now());

    // Flexible goal unit test: 1000 times (e.g. Adhkar)
    final dhikr = Habit(
      id: 'test_dhikr',
      title: 'Istighfar',
      iconKey: 'star',
      colorValue: 0xFF00C9A7,
      goalKind: HabitGoalKind.build,
      scheduleType: HabitScheduleType.daily,
      weekdays: const [1, 2, 3, 4, 5, 6, 7],
      targetPerPeriod: 7,
      dailyTargetCount: 1000,
      targetUnit: 'مرات',
      timeOfDay: TimeOfDayGroup.anytime,
      createdAt: today,
    );
    await state.addHabit(dhikr);
    await state.addHabitProgress(dhikr, today, 600);
    expect(state.countForDate('test_dhikr', today), 600);
    expect(state.isCompletedOnDate(dhikr, today), isFalse);
    expect(state.progressRatioOnDate(dhikr, today), closeTo(0.6, 0.001));

    // Trying to add more than remaining (400) strictly clamps to 1000
    await state.addHabitProgress(dhikr, today, 500);
    expect(state.countForDate('test_dhikr', today), 1000);
    expect(state.isCompletedOnDate(dhikr, today), isTrue);

    // Freeze / Skip streak preservation
    final h = Habit(
      id: 'test_freeze',
      title: 'Read 10 pages',
      iconKey: 'book',
      colorValue: 0xFF38A5FF,
      goalKind: HabitGoalKind.build,
      scheduleType: HabitScheduleType.daily,
      weekdays: const [1, 2, 3, 4, 5, 6, 7],
      targetPerPeriod: 7,
      dailyTargetCount: 1,
      timeOfDay: TimeOfDayGroup.evening,
      createdAt: today.subtract(const Duration(days: 3)),
    );

    await state.addHabit(h);
    await state.markHabitDone(h, today.subtract(const Duration(days: 3)));
    await state.markHabitDone(h, today.subtract(const Duration(days: 2)));
    await state.toggleSkipHabit(h, today.subtract(const Duration(days: 1)));
    await state.markHabitDone(h, today);

    final stats = state.statsForHabit(h);
    expect(stats.skippedDays, 1);
    expect(stats.currentStreak, 3);
    expect(stats.completionRate, 1.0);

    // Daily note, To-Do & Focus session
    await state.setNoteForDate(h.id, today, 'Finished chapter 4');
    await state.addTodo(
      TodoTask(
        id: 't_test',
        title: 'Call dentist',
        dueDate: today,
        priority: TodoPriority.high,
      ),
    );
    await state.logFocusSession(
      FocusSession(
        id: 'f_test',
        label: 'Study',
        durationMinutes: 25,
        completedAt: today,
      ),
    );

    // PIN + Theme + JSON Backup round-trip
    await state.setPinCode('1234');
    await state.setThemeMode(AppThemeMode.purple);
    final backup = state.exportBackupJson();

    final restored = AppState();
    final ok = await restored.importBackupJson(backup);
    expect(ok, isTrue);
    expect(restored.themeMode, AppThemeMode.purple);
    expect(restored.pinCode, '1234');
    expect(restored.noteForDate(h.id, today), 'Finished chapter 4');
    expect(restored.todos.any((t) => t.id == 't_test'), isTrue);
    expect(restored.focusSessions.any((f) => f.id == 'f_test'), isTrue);
    expect(
      restored.habits.firstWhere((x) => x.id == 'test_dhikr').targetUnit,
      'مرات',
    );
  });

  testWidgets(
      'HabitTrackerApp renders cleanly, has no sample loader in Settings, and opens progress dialog',
      (WidgetTester tester) async {
    final state = AppState();
    await state.load();
    await state.addHabit(
      Habit(
        id: 'dhikr_ui',
        title: 'أذكار المساء',
        iconKey: 'star',
        colorValue: 0xFF00C9A7,
        goalKind: HabitGoalKind.build,
        scheduleType: HabitScheduleType.daily,
        weekdays: const [1, 2, 3, 4, 5, 6, 7],
        targetPerPeriod: 7,
        dailyTargetCount: 1000,
        targetUnit: 'مرات',
        timeOfDay: TimeOfDayGroup.anytime,
        createdAt: dateOnly(DateTime.now()),
      ),
    );

    await tester.pumpWidget(HabitTrackerApp(state: state));
    await tester.pump(const Duration(milliseconds: 300));

    // Tap the quantified habit progress circle ('0') -> opens dialog
    expect(find.text('أذكار المساء'), findsOneWidget);
    await tester.tap(find.text('0').first);
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('0 / 1000 مرات'), findsWidgets);
    expect(find.text('المتبقي: 1000 مرات'), findsOneWidget);

    // Entering 600 logs partial progress and leaves 400 remaining
    await tester.enterText(find.byType(TextField).last, '600');
    await tester.tap(find.text('إضافة'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(state.countForDate('dhikr_ui', dateOnly(DateTime.now())), 600);
    expect(state.isCompletedOnDate(state.activeHabits.first, dateOnly(DateTime.now())), isFalse);

    // Navigate to Settings Hub and open Appearance sub-page
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('المظهر والخلفية'), findsOneWidget);
    expect(find.text('إضافة عادات تجريبية'), findsNothing);
    await tester.tap(find.text('المظهر والخلفية'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('السماء المرصعة بالنجوم'), findsOneWidget);
  });

  test(
      'Do7aSummary matches exact JSON contract and SHA-256 hash ignores updatedAt',
      () async {
    final s1 = Do7aSummary.build(
      date: '2026-12-26',
      totalHabits: 5,
      doneToday: 3,
      skippedToday: 1,
      completionPct: 60,
      bestStreak: 12,
      now: DateTime.utc(2026, 12, 26, 4, 0, 0),
    );
    final s2 = Do7aSummary.build(
      date: '2026-12-26',
      totalHabits: 5,
      doneToday: 3,
      skippedToday: 1,
      completionPct: 60,
      bestStreak: 12,
      now: DateTime.utc(2026, 12, 26, 10, 30, 0),
    );
    final sChanged = Do7aSummary.build(
      date: '2026-12-26',
      totalHabits: 5,
      doneToday: 4,
      skippedToday: 1,
      completionPct: 80,
      bestStreak: 12,
      now: DateTime.utc(2026, 12, 26, 10, 30, 0),
    );

    final json = s1.toJson();
    expect(
      json.keys.toList(),
      [
        'schemaVersion',
        'app',
        'updatedAt',
        'hash',
        'date',
        'totalHabits',
        'doneToday',
        'skippedToday',
        'completionPct',
        'bestStreak',
      ],
    );
    expect(json['schemaVersion'], 1);
    expect(json['app'], 'habits360');
    expect(s1.hash, hasLength(64));
    expect(s1.hash, equals(s2.hash));
    expect(s1.hash, isNot(equals(sChanged.hash)));

    // AppState skips writing when hash matches last synced hash
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final state = AppState();
    await state.load();
    await state.refreshDo7aFolderName();
    final first = await state.syncToDo7aHub();
    expect(first.status, Do7aSyncStatus.synced);
    final second = await state.syncToDo7aHub();
    expect(second.status, Do7aSyncStatus.skippedUnchanged);
  });

  test(
      'v2.0: interval scheduling (every 2 days / 2 months + adaptive anchor), pause/vacation, snooze, day reset hour, habit score, focus auto-credit, recurring todos, trash restore, and encrypted backup',
      () async {
    final state = AppState();
    await state.load();
    final today = state.logicalToday();

    // 1. Fixed interval every 2 days (startDate anchor)
    final plants = Habit(
      id: 'plants_fixed',
      title: 'Water plants',
      iconKey: 'leaf',
      colorValue: 0xFF00C9A7,
      goalKind: HabitGoalKind.build,
      scheduleType: HabitScheduleType.interval,
      weekdays: const [1, 2, 3, 4, 5, 6, 7],
      targetPerPeriod: 1,
      dailyTargetCount: 1,
      intervalValue: 2,
      intervalUnit: IntervalUnit.days,
      intervalAnchor: IntervalAnchor.startDate,
      category: 'home',
      timeOfDay: TimeOfDayGroup.morning,
      createdAt: today.subtract(const Duration(days: 4)),
    );
    await state.addHabit(plants);
    expect(state.isIntervalDueOn(plants, today.subtract(const Duration(days: 4))), isTrue);
    expect(state.isIntervalDueOn(plants, today.subtract(const Duration(days: 3))), isFalse);
    expect(state.isIntervalDueOn(plants, today.subtract(const Duration(days: 2))), isTrue);
    expect(state.isIntervalDueOn(plants, today), isTrue);
    expect(state.habitsForDate(today).any((h) => h.id == 'plants_fixed'), isTrue);

    // 2. Every 2 months interval helper clamping month end (Jan 31 -> Mar 31, Jan 31 + 1m -> Feb 28)
    expect(
      addInterval(DateTime(2026, 1, 31), 2, IntervalUnit.months),
      DateTime(2026, 3, 31),
    );
    expect(
      addInterval(DateTime(2026, 1, 31), 1, IntervalUnit.months),
      DateTime(2026, 2, 28),
    );

    // 3. Adaptive interval (lastCompleted anchor) + overdue calculation
    final filter = Habit(
      id: 'water_adaptive',
      title: 'Filter check',
      iconKey: 'drop',
      colorValue: 0xFF38A5FF,
      goalKind: HabitGoalKind.build,
      scheduleType: HabitScheduleType.interval,
      weekdays: const [1, 2, 3, 4, 5, 6, 7],
      targetPerPeriod: 1,
      dailyTargetCount: 1,
      intervalValue: 2,
      intervalUnit: IntervalUnit.days,
      intervalAnchor: IntervalAnchor.lastCompleted,
      timeOfDay: TimeOfDayGroup.anytime,
      createdAt: today.subtract(const Duration(days: 5)),
    );
    await state.addHabit(filter);
    // Never completed yet -> overdue by 5 days!
    expect(state.overdueDaysForHabit(filter, refDate: today), 5);
    // Complete today -> next due shifts to today + 2 days (0 overdue!)
    await state.markHabitDone(filter, today);
    expect(state.overdueDaysForHabit(filter, refDate: today), 0);
    expect(
      state.nextDueDateForHabit(filter, refDate: today),
      today.add(const Duration(days: 2)),
    );

    // 4. Snooze to tomorrow hides today & surfaces tomorrow
    await state.snoozeHabitToTomorrow(plants, today);
    final updatedPlants = state.habits.firstWhere((h) => h.id == 'plants_fixed');
    expect(state.habitsForDate(today).any((h) => h.id == 'plants_fixed'), isFalse);
    expect(
      state.habitsForDate(today.add(const Duration(days: 1)))
          .any((h) => h.id == 'plants_fixed'),
      isTrue,
    );
    expect(updatedPlants.snoozedDates, isNotEmpty);

    // 5. Pause & Vacation Mode protect streaks
    await state.togglePauseHabit(plants.id);
    expect(state.pausedHabits.any((h) => h.id == plants.id), isTrue);
    await state.setVacationMode(true);
    expect(state.isOnVacationOnDate(today), isTrue);
    await state.setVacationMode(false);

    // 6. Day reset hour keeps 2 AM on the previous logical day when reset is 4 AM
    await state.setDayResetHour(4);
    expect(
      state.logicalToday(DateTime(2026, 12, 28, 2, 30)),
      DateTime(2026, 12, 27),
    );
    expect(
      state.logicalToday(DateTime(2026, 12, 28, 5, 0)),
      DateTime(2026, 12, 28),
    );
    await state.setDayResetHour(0);

    // 7. Focus session auto-credits linked minute habit
    final reading = Habit(
      id: 'read_mins',
      title: 'Read',
      iconKey: 'book',
      colorValue: 0xFF9B72FF,
      goalKind: HabitGoalKind.build,
      scheduleType: HabitScheduleType.daily,
      weekdays: const [1, 2, 3, 4, 5, 6, 7],
      targetPerPeriod: 7,
      dailyTargetCount: 60,
      targetUnit: 'دقائق',
      timeOfDay: TimeOfDayGroup.evening,
      createdAt: today,
    );
    await state.addHabit(reading);
    await state.logFocusSession(
      FocusSession(
        id: 'fs_1',
        label: 'Reading block',
        durationMinutes: 25,
        completedAt: today,
        linkedHabitId: 'read_mins',
      ),
    );
    expect(state.countForDate('read_mins', today), 25);
    await state.logFocusSession(
      FocusSession(
        id: 'fs_2',
        label: 'Reading block 2',
        durationMinutes: 35,
        completedAt: today,
        linkedHabitId: 'read_mins',
      ),
    );
    expect(state.countForDate('read_mins', today), 60);
    expect(state.statsForHabit(reading).habitScore, greaterThan(0));

    // 8. Recurring To-Do spawns next occurrence on completion
    await state.addTodo(
      TodoTask(
        id: 'rec_todo',
        title: 'Clean desk',
        dueDate: today,
        recurrence: TodoRecurrenceType.interval,
        intervalValue: 3,
        intervalUnit: IntervalUnit.days,
      ),
    );
    await state.toggleTodo('rec_todo');
    expect(
      state.pendingTodos.any(
        (t) =>
            t.title == 'Clean desk' &&
            t.dueDate == today.add(const Duration(days: 3)),
      ),
      isTrue,
    );

    // 9. Trash bin stores deleted habit and restores it cleanly
    await state.deleteHabit('read_mins');
    expect(state.habits.any((h) => h.id == 'read_mins'), isFalse);
    expect(state.trashItems.any((tr) => tr.title == 'Read'), isTrue);
    final trashItem = state.trashItems.firstWhere((tr) => tr.title == 'Read');
    await state.restoreFromTrash(trashItem);
    expect(state.habits.any((h) => h.id == 'read_mins'), isTrue);

    // 10. Password-encrypted backup round-trip
    final encrypted = state.exportBackupJson(password: 'secret123');
    expect(state.previewBackupJson(encrypted)?.isEncrypted, isTrue);
    final wrongRestore = AppState();
    expect(await wrongRestore.importBackupJson(encrypted, password: 'bad'), isFalse);
    final rightRestore = AppState();
    expect(await rightRestore.importBackupJson(encrypted, password: 'secret123'), isTrue);
    expect(rightRestore.habits.any((h) => h.id == 'plants_fixed'), isTrue);
  });

  test(
      'Weekly and monthly habits hide on remaining days of the period once quota is met and reappear next period',
      () async {
    final state = AppState();
    await state.load();
    await state.setFirstDayOfWeek(DateTime.saturday);

    // Monthly habit: 1x/month starting in December 2026
    final monthly = Habit(
      id: 'm_once',
      title: 'Pay bills',
      iconKey: 'wallet',
      colorValue: 0xFF00C9A7,
      goalKind: HabitGoalKind.build,
      scheduleType: HabitScheduleType.monthly,
      weekdays: const [1, 2, 3, 4, 5, 6, 7],
      targetPerPeriod: 1,
      dailyTargetCount: 1,
      timeOfDay: TimeOfDayGroup.anytime,
      createdAt: DateTime(2026, 12, 1),
    );
    await state.addHabit(monthly);

    // Before completing, visible in December
    expect(state.habitsForDate(DateTime(2026, 12, 28)).any((h) => h.id == 'm_once'), isTrue);
    expect(state.habitsForDate(DateTime(2026, 12, 29)).any((h) => h.id == 'm_once'), isTrue);

    // Snooze to Dec 29, then still complete it on Dec 28 -> must hide on Dec 29..31!
    await state.snoozeHabitToTomorrow(monthly, DateTime(2026, 12, 28));
    await state.markHabitDone(monthly, DateTime(2026, 12, 28));

    // Still visible on the day it was completed (for status & undo)
    expect(state.habitsForDate(DateTime(2026, 12, 28)).any((h) => h.id == 'm_once'), isTrue);
    // Hidden on all other days of December
    expect(state.habitsForDate(DateTime(2026, 12, 29)).any((h) => h.id == 'm_once'), isFalse);
    expect(state.habitsForDate(DateTime(2026, 12, 30)).any((h) => h.id == 'm_once'), isFalse);
    expect(state.habitsForDate(DateTime(2026, 12, 31)).any((h) => h.id == 'm_once'), isFalse);
    // Reappears on Jan 1 (next month!)
    expect(state.habitsForDate(DateTime(2027, 1, 1)).any((h) => h.id == 'm_once'), isTrue);
    expect(state.isHabitScheduledOnDate(monthly, DateTime(2026, 12, 29)), isFalse);
    expect(state.isHabitScheduledOnDate(monthly, DateTime(2027, 1, 1)), isTrue);
    expect(state.nextPeriodStartDate(monthly, DateTime(2026, 12, 28)), DateTime(2027, 1, 1));

    // Weekly habit: 2x/week (week starts Saturday Dec 26, 2026 -> ends Friday Jan 1, 2027)
    final weekly = Habit(
      id: 'w_twice',
      title: 'Gym',
      iconKey: 'dumbbell',
      colorValue: 0xFF38A5FF,
      goalKind: HabitGoalKind.build,
      scheduleType: HabitScheduleType.weekly,
      weekdays: const [1, 2, 3, 4, 5, 6, 7],
      targetPerPeriod: 2,
      dailyTargetCount: 1,
      timeOfDay: TimeOfDayGroup.evening,
      createdAt: DateTime(2026, 12, 26),
    );
    await state.addHabit(weekly);

    // 1st completion on Sat Dec 26 -> still visible on Sun Dec 27 (1/2)
    await state.markHabitDone(weekly, DateTime(2026, 12, 26));
    expect(state.habitsForDate(DateTime(2026, 12, 27)).any((h) => h.id == 'w_twice'), isTrue);

    // 2nd completion on Sun Dec 27 -> quota met (2/2)!
    await state.markHabitDone(weekly, DateTime(2026, 12, 27));
    // Visible on completion days
    expect(state.habitsForDate(DateTime(2026, 12, 26)).any((h) => h.id == 'w_twice'), isTrue);
    expect(state.habitsForDate(DateTime(2026, 12, 27)).any((h) => h.id == 'w_twice'), isTrue);
    // Hidden on Mon Dec 28 .. Fri Jan 1
    for (var offset = 2; offset <= 6; offset++) {
      final d = DateTime(2026, 12, 26).add(Duration(days: offset));
      expect(state.habitsForDate(d).any((h) => h.id == 'w_twice'), isFalse);
      expect(state.isHabitScheduledOnDate(weekly, d), isFalse);
    }
    // Reappears on Saturday Jan 2, 2027 (start of next week!)
    expect(state.habitsForDate(DateTime(2027, 1, 2)).any((h) => h.id == 'w_twice'), isTrue);
    expect(state.nextPeriodStartDate(weekly, DateTime(2026, 12, 28)), DateTime(2027, 1, 2));

    // Undoing one completion brings it back immediately for the rest of the week
    await state.toggleHabitDateDirect(weekly, DateTime(2026, 12, 27));
    expect(state.habitsForDate(DateTime(2026, 12, 28)).any((h) => h.id == 'w_twice'), isTrue);
  });

  testWidgets(
      'FocusScreen keeps timer clock LTR (minutes left, seconds right) in Arabic RTL for normal and Zen modes',
      (WidgetTester tester) async {
    final state = AppState();
    await state.load();
    await state.setLocale(const Locale('ar'));

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(AppThemeMode.dark),
        locale: const Locale('ar'),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: FocusScreen(state: state),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));

    final normalClock = tester.widget<Text>(find.text('25 : 00'));
    expect(normalClock.textDirection, TextDirection.ltr);

    // Switch to Zen mode and verify its clock is also forced LTR
    await tester.tap(find.byIcon(Icons.fullscreen_rounded));
    await tester.pump(const Duration(milliseconds: 250));

    final zenClock = tester.widget<Text>(find.text('25 : 00'));
    expect(zenClock.textDirection, TextDirection.ltr);
  });

  testWidgets(
      'CounterScreen displays dhikrText, counts down to 0, confirms completion, and supports undo/partial save',
      (WidgetTester tester) async {
    final state = AppState();
    await state.load();
    await state.setLocale(const Locale('ar'));
    final today = state.logicalToday();

    final dhikr = Habit(
      id: 'istighfar_3',
      title: 'الاستغفار',
      iconKey: 'star',
      colorValue: 0xFF00C9A7,
      goalKind: HabitGoalKind.build,
      scheduleType: HabitScheduleType.daily,
      weekdays: const [1, 2, 3, 4, 5, 6, 7],
      targetPerPeriod: 7,
      dailyTargetCount: 3,
      targetUnit: 'مرات',
      category: 'spiritual',
      dhikrText: 'أستغفر الله العظيم وأتوب إليه',
      timeOfDay: TimeOfDayGroup.anytime,
      createdAt: today,
    );
    await state.addHabit(dhikr);

    // JSON round-trip preserves dhikrText
    final restoredHabit = Habit.fromJson(dhikr.toJson());
    expect(restoredHabit.dhikrText, 'أستغفر الله العظيم وأتوب إليه');

    // Snooze + unsnooze brings habit right back to today
    await state.snoozeHabitToTomorrow(dhikr, today);
    expect(state.habitsForDate(today).any((h) => h.id == 'istighfar_3'), isFalse);
    await state.unsnoozeHabit(dhikr, today);
    expect(state.habitsForDate(today).any((h) => h.id == 'istighfar_3'), isTrue);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(AppThemeMode.dark),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: CounterScreen(
          state: state,
          habit: dhikr,
          date: today,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('أستغفر الله العظيم وأتوب إليه'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);

    // Tap once -> 2, undo -> 3
    await tester.tap(find.byKey(const ValueKey('counter_tap_box')));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('2'), findsOneWidget);

    await tester.tap(find.text('تراجع خطوة'));
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('3'), findsOneWidget);

    // Tap 3 times down to 0 -> completion dialog appears
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const ValueKey('counter_tap_box')));
      await tester.pump(const Duration(milliseconds: 120));
    }
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('أحسنت! خلصت العادة 🎉'), findsOneWidget);
    expect(find.text('تمام، تمّت العادة'), findsOneWidget);

    await tester.tap(find.text('تمام، تمّت العادة'));
    await tester.pump(const Duration(milliseconds: 250));

    expect(state.countForDate('istighfar_3', today), 3);
    expect(state.isCompletedOnDate(dhikr, today), isTrue);
  });

  testWidgets(
      'HabitCard shows Start pill for counted habits and CounterScreen auto-saves partial progress on back',
      (WidgetTester tester) async {
    final state = AppState();
    await state.load();
    await state.setLocale(const Locale('ar'));
    final today = state.logicalToday();

    final tasbih = Habit(
      id: 'tasbih_100',
      title: 'تسبيح',
      iconKey: 'star',
      colorValue: 0xFF00C9A7,
      goalKind: HabitGoalKind.build,
      scheduleType: HabitScheduleType.daily,
      weekdays: const [1, 2, 3, 4, 5, 6, 7],
      targetPerPeriod: 7,
      dailyTargetCount: 100,
      targetUnit: 'مرات',
      category: 'spiritual',
      dhikrText: 'سبحان الله وبحمده',
      timeOfDay: TimeOfDayGroup.anytime,
      createdAt: today,
    );
    await state.addHabit(tasbih);

    await tester.pumpWidget(HabitTrackerApp(state: state));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('ابدأ'), findsOneWidget);
    expect(find.text('سبحان الله وبحمده'), findsOneWidget);

    // Open CounterScreen from HabitCard "ابدأ" pill
    await tester.tap(find.text('ابدأ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('100'), findsOneWidget);

    // Tap twice -> 98 left (2 done)
    await tester.tap(find.byKey(const ValueKey('counter_tap_box')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const ValueKey('counter_tap_box')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('98'), findsOneWidget);

    // Go back -> partial progress (2) auto-saved
    await tester.tap(find.byIcon(Icons.chevron_left_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(state.countForDate('tasbih_100', today), 2);
  });

  testWidgets(
      'CounterScreen vibrating phone icon toggles haptics and counter completion dialog stays enabled even when celebrationEnabled is off',
      (WidgetTester tester) async {
    final state = AppState();
    await state.load();
    await state.setLocale(const Locale('ar'));
    await state.setCelebrationEnabled(false);
    final today = state.logicalToday();

    // Backup round-trip preserves celebrationEnabled and hapticsEnabled
    final exported = state.exportBackupJson();
    final restored = AppState();
    expect(await restored.importBackupJson(exported), isTrue);
    expect(restored.celebrationEnabled, isFalse);

    final adhkar = Habit(
      id: 'dhikr_1',
      title: 'ذكر سريع',
      iconKey: 'star',
      colorValue: 0xFF00C9A7,
      goalKind: HabitGoalKind.build,
      scheduleType: HabitScheduleType.daily,
      weekdays: const [1, 2, 3, 4, 5, 6, 7],
      targetPerPeriod: 7,
      dailyTargetCount: 1,
      targetUnit: 'مرات',
      category: 'spiritual',
      dhikrText: 'الحمد لله',
      timeOfDay: TimeOfDayGroup.anytime,
      createdAt: today,
    );
    await state.addHabit(adhkar);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(AppThemeMode.dark),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: CounterScreen(
          state: state,
          habit: adhkar,
          date: today,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    // Vibration icon starts enabled, toggles off then on
    expect(state.hapticsEnabled, isTrue);
    await tester.tap(find.byKey(const ValueKey('counter_vibration_toggle')));
    await tester.pump(const Duration(milliseconds: 150));
    expect(state.hapticsEnabled, isFalse);

    await tester.tap(find.byKey(const ValueKey('counter_vibration_toggle')));
    await tester.pump(const Duration(milliseconds: 150));
    expect(state.hapticsEnabled, isTrue);

    // Even with celebrationEnabled == false, finishing the counter ALWAYS shows the dialog
    await tester.tap(find.byKey(const ValueKey('counter_tap_box')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('أحسنت! خلصت العادة 🎉'), findsOneWidget);
  });

  testWidgets(
      'Progress dialog does not overflow or block Complete Remaining when keyboard is open in Arabic RTL',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetViewInsets();
    });

    final state = AppState();
    await state.load();
    await state.setLocale(const Locale('ar'));
    final today = state.logicalToday();

    final dhikr = Habit(
      id: 'istighfar_kbd',
      title: 'الاستغفار',
      iconKey: 'star',
      colorValue: 0xFF00C9A7,
      goalKind: HabitGoalKind.build,
      scheduleType: HabitScheduleType.daily,
      weekdays: const [1, 2, 3, 4, 5, 6, 7],
      targetPerPeriod: 7,
      dailyTargetCount: 100,
      targetUnit: 'مرات',
      category: 'spiritual',
      dhikrText: 'أستغفر الله',
      timeOfDay: TimeOfDayGroup.anytime,
      createdAt: today,
    );
    await state.addHabit(dhikr);
    await state.addHabitProgress(dhikr, today, 37);

    await tester.pumpWidget(HabitTrackerApp(state: state));
    await tester.pump(const Duration(milliseconds: 300));

    // Open progress dialog by tapping the progress circle ('37')
    await tester.tap(find.text('37').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // Now simulate keyboard sliding up while the dialog is open
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    final input = tester.widget<TextField>(find.byType(TextField).last);
    expect(input.autofocus, isFalse);
    expect(input.textDirection, TextDirection.ltr);
    expect(input.decoration?.hintTextDirection, TextDirection.ltr);

    // Ensure "إكمال المتبقي (63)" can be scrolled into view and tapped cleanly even with keyboard inset
    final completeBtn = find.text('إكمال المتبقي (63)');
    await tester.ensureVisible(completeBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(completeBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(state.countForDate('istighfar_kbd', today), 100);
    expect(state.isCompletedOnDate(dhikr, today), isTrue);
  });

  test(
      'v3.0: PrayerTimesCalculator (Cairo), DhikrStep/PrayerReminderRule/KhatmahPlan round-trips, and UTF-8 BOM CSV export',
      () async {
    final cairo = egyptCityById('cairo');
    final schedule = PrayerTimesCalculator.calculate(
      date: DateTime(2026, 12, 31),
      city: cairo,
      tzOffsetHours: 2.0,
    );
    int toMins((int, int) t) => t.$1 * 60 + t.$2;
    expect(toMins(schedule.fajr), lessThan(toMins(schedule.dhuhr)));
    expect(toMins(schedule.dhuhr), lessThan(toMins(schedule.asr)));
    expect(toMins(schedule.asr), lessThan(toMins(schedule.maghrib)));
    expect(toMins(schedule.maghrib), lessThan(toMins(schedule.isha)));
    expect(
      toMins(schedule.shiftedTime(PrayerKey.fajr, 15)),
      (toMins(schedule.fajr) + 15) % 1440,
    );
    expect(
      toMins(schedule.shiftedTime(PrayerKey.maghrib, -30)),
      (toMins(schedule.maghrib) - 30) % 1440,
    );

    // Quran lookup sanity
    expect(juzForPage(1), 1);
    expect(juzForPage(604), 30);
    expect(surahForPage(1).nameAr, 'الفاتحة');

    // JSON round-trip for dhikrSteps, prayerReminder, and khatmahPlan
    final state = AppState();
    await state.load();
    await state.setCityId('alexandria');
    await state.setVolumeButtonCounting(true);
    await state.setKeepScreenOn(false);
    await state.setDhikrFontSize(26.0);
    await state.updateKhatmahPlan(
      state.khatmahPlan.copyWith(enabled: true, currentPage: 120, targetDays: 30),
    );
    final seqHabit = Habit(
      id: 'tasbih_seq',
      title: 'تسبيح بعد الصلاة',
      iconKey: 'star',
      colorValue: 0xFF00C9A7,
      goalKind: HabitGoalKind.build,
      scheduleType: HabitScheduleType.daily,
      weekdays: const [1, 2, 3, 4, 5, 6, 7],
      targetPerPeriod: 7,
      dailyTargetCount: 100,
      targetUnit: 'مرات',
      dhikrSteps: const [
        DhikrStep(text: 'سبحان الله', target: 33),
        DhikrStep(text: 'الحمد لله', target: 33),
        DhikrStep(text: 'الله أكبر', target: 34),
      ],
      prayerReminder: const PrayerReminderRule(
        prayer: PrayerKey.fajr,
        offsetMinutes: 15,
      ),
      timeOfDay: TimeOfDayGroup.anytime,
      createdAt: dateOnly(DateTime.now()),
    );
    await state.addHabit(seqHabit);

    final backup = state.exportBackupJson();
    final restored = AppState();
    expect(await restored.importBackupJson(backup), isTrue);
    expect(restored.cityId, 'alexandria');
    expect(restored.volumeButtonCounting, isTrue);
    expect(restored.keepScreenOn, isFalse);
    expect(restored.dhikrFontSize, 26.0);
    expect(restored.khatmahPlan.currentPage, 120);
    final restoredHabit =
        restored.habits.firstWhere((h) => h.id == 'tasbih_seq');
    expect(restoredHabit.dhikrSteps.length, 3);
    expect(restoredHabit.prayerReminder?.prayer, PrayerKey.fajr);
    expect(restoredHabit.prayerReminder?.offsetMinutes, 15);

    // ReportExporter CSV starts with UTF-8 BOM and Arabic headers
    final csv = ReportExporter.buildCsv(restored, DateTime.now());
    expect(csv.startsWith('\uFEFF'), isTrue);
    expect(csv.contains('"التاريخ"'), isTrue);
    expect(csv.contains('تسبيح بعد الصلاة'), isTrue);
  });

  testWidgets(
      'CounterScreen advances multi-step dhikr sequence and toggles font size, volume counting, and keep-screen-on',
      (WidgetTester tester) async {
    final state = AppState();
    await state.load();
    await state.setLocale(const Locale('ar'));
    final today = state.logicalToday();

    final seq = Habit(
      id: 'seq_2_2',
      title: 'تسبيح قصير',
      iconKey: 'star',
      colorValue: 0xFF00C9A7,
      goalKind: HabitGoalKind.build,
      scheduleType: HabitScheduleType.daily,
      weekdays: const [1, 2, 3, 4, 5, 6, 7],
      targetPerPeriod: 7,
      dailyTargetCount: 4,
      targetUnit: 'مرات',
      dhikrSteps: const [
        DhikrStep(text: 'سبحان الله', target: 2),
        DhikrStep(text: 'الحمد لله', target: 2),
      ],
      timeOfDay: TimeOfDayGroup.anytime,
      createdAt: today,
    );
    await state.addHabit(seq);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(AppThemeMode.dark),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: CounterScreen(state: state, habit: seq, date: today),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('الذكر 1 من 2'), findsOneWidget);
    expect(find.text('سبحان الله'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);

    // Font size A+ / A- and toggles
    final initialFont = state.dhikrFontSize;
    await tester.tap(find.byKey(const ValueKey('dhikr_font_inc')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(state.dhikrFontSize, initialFont + 2);
    await tester.tap(find.byKey(const ValueKey('dhikr_font_dec')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(state.dhikrFontSize, initialFont);

    await tester.tap(find.byKey(const ValueKey('counter_volume_toggle')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(state.volumeButtonCounting, isTrue);

    await tester.tap(find.byKey(const ValueKey('counter_awake_toggle')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(state.keepScreenOn, isFalse);

    // Tap twice -> finishes step 1 and auto-advances to step 2
    await tester.tap(find.byKey(const ValueKey('counter_tap_box')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const ValueKey('counter_tap_box')));
    await tester.pump(const Duration(milliseconds: 150));

    expect(find.text('الذكر 2 من 2'), findsOneWidget);
    expect(find.text('الحمد لله'), findsOneWidget);

    // Tap twice more -> completes entire sequence
    await tester.tap(find.byKey(const ValueKey('counter_tap_box')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const ValueKey('counter_tap_box')));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('أحسنت! خلصت العادة 🎉'), findsOneWidget);
  });

  testWidgets('KhatmahScreen logs pages and updates Juz and completion progress',
      (WidgetTester tester) async {
    final state = AppState();
    await state.load();
    await state.setLocale(const Locale('ar'));

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(AppThemeMode.dark),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: KhatmahScreen(state: state),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('0 / 604'), findsOneWidget);
    await tester.tap(find.text('+20 (جزء كامل)'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(state.khatmahPlan.currentPage, 20);
    expect(find.text('20 / 604'), findsOneWidget);
  });

  testWidgets(
      'All 4 main tabs align TabHeaderBar title at the same vertical center and Today shows Weather on right and progress on left in Arabic RTL',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final state = AppState();
    await state.load();
    await state.setLocale(const Locale('ar'));

    await tester.pumpWidget(HabitTrackerApp(state: state));
    await tester.pump(const Duration(milliseconds: 300));

    double centerYOf(String title) =>
        tester.getCenter(find.descendant(
          of: find.byType(TabHeaderBar),
          matching: find.text(title),
        )).dy;

    final todayY = centerYOf('اليوم');
    final todayCenterX = tester
        .getCenter(find.descendant(
          of: find.byType(TabHeaderBar),
          matching: find.text('اليوم'),
        ))
        .dx;
    final weatherX = tester
        .getCenter(find.descendant(
          of: find.byType(TabHeaderBar),
          matching: find.text('--°'),
        ))
        .dx;
    final ratioX = tester
        .getCenter(find.descendant(
          of: find.byType(TabHeaderBar),
          matching: find.text('0/0'),
        ))
        .dx;
    // In Arabic RTL: right side has larger X than center; left side has smaller X than center
    expect(weatherX, greaterThan(todayCenterX));
    expect(ratioX, lessThan(todayCenterX));

    await tester.tap(find.byIcon(Icons.grid_view_outlined));
    await tester.pump(const Duration(milliseconds: 250));
    final habitsY = centerYOf('جميع العادات');

    await tester.tap(find.byIcon(Icons.bar_chart_outlined));
    await tester.pump(const Duration(milliseconds: 250));
    final statsY = centerYOf('الإحصائيات');

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump(const Duration(milliseconds: 250));
    final settingsY = centerYOf('الإعدادات');

    expect(habitsY, closeTo(todayY, 0.5));
    expect(statsY, closeTo(todayY, 0.5));
    expect(settingsY, closeTo(todayY, 0.5));
  });

  testWidgets(
      'WeekStrip scrolls horizontally between weeks and Today pill replaces Weather chip when browsing another day',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final state = AppState();
    await state.load();
    await state.setLocale(const Locale('ar'));
    final today = state.logicalToday();

    await tester.pumpWidget(HabitTrackerApp(state: state));
    await tester.pump(const Duration(milliseconds: 300));

    // On today: Weather chip is shown, no extra Today return pill in leading
    expect(
      find.descendant(of: find.byType(TabHeaderBar), matching: find.text('--°')),
      findsOneWidget,
    );

    // Swipe WeekStrip horizontally to move to an adjacent week
    final pageView = find.byType(PageView);
    expect(pageView, findsOneWidget);
    await tester.drag(pageView, const Offset(300, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(formatDateKey(state.selectedDate), isNot(equals(formatDateKey(today))));

    // While on another day: Weather chip hides and 'اليوم' pill appears
    expect(
      find.descendant(of: find.byType(TabHeaderBar), matching: find.text('--°')),
      findsNothing,
    );
    final todayPill = find.descendant(
      of: find.byType(TabHeaderBar),
      matching: find.text('اليوم'),
    );
    expect(todayPill, findsOneWidget);

    // Tapping 'اليوم' returns to today and restores Weather chip
    await tester.tap(todayPill);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(formatDateKey(state.selectedDate), equals(formatDateKey(today)));
    expect(
      find.descendant(of: find.byType(TabHeaderBar), matching: find.text('--°')),
      findsOneWidget,
    );
  });

  testWidgets(
      'HabitEditorScreen 33-33-34 preset stays mutable so steps can be deleted and added',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final state = AppState();
    await state.load();
    await state.setLocale(const Locale('ar'));

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(AppThemeMode.dark),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: HabitEditorScreen(state: state),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));

    final listView = find.byType(Scrollable).first;

    // Switch to 'times' unit so Dhikr sequence card is visible
    final timesChip = find.text('مرات');
    await tester.scrollUntilVisible(timesChip, 250, scrollable: listView);
    await tester.ensureVisible(timesChip);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(timesChip);
    await tester.pump(const Duration(milliseconds: 200));

    // Load 33-33-34 Tasbih preset
    final presetBtn = find.text('إضافة تسبيح ٣٣-٣٣-٣٤');
    await tester.scrollUntilVisible(presetBtn, 250, scrollable: listView);
    await tester.ensureVisible(presetBtn);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.tap(presetBtn);
    await tester.pump(const Duration(milliseconds: 200));

    await tester.scrollUntilVisible(find.text('×34'), 160, scrollable: listView);
    await tester.ensureVisible(find.text('×34'));
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('×33'), findsNWidgets(2));
    expect(find.text('×34'), findsOneWidget);

    // Delete the first step (should NOT throw UnsupportedError)
    final deleteStepBtn = find.byIcon(Icons.close_rounded).first;
    await tester.ensureVisible(deleteStepBtn);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(deleteStepBtn);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('×33'), findsOneWidget);

    // Add a new custom step ('واحد', 20)
    final addBtn = find.byTooltip('إضافة ذكر للتسلسل');
    await tester.scrollUntilVisible(addBtn, 160, scrollable: listView);
    await tester.ensureVisible(addBtn);
    await tester.pump(const Duration(milliseconds: 150));
    final textField = find.widgetWithText(TextField, 'نص الذكر');
    final countField = find.widgetWithText(TextField, 'العدد');
    await tester.enterText(textField, 'واحد');
    await tester.enterText(countField, '20');
    await Scrollable.ensureVisible(
      tester.element(addBtn),
      alignment: 0.5,
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(addBtn);
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('واحد'), findsOneWidget);
    expect(find.text('×20'), findsOneWidget);
  });

  testWidgets(
      'Interactive live weather background renders day, night, cloud, fog, rain, and storm skies and persists toggle',
      (WidgetTester tester) async {
    final state = AppState();
    await state.load();
    expect(state.liveWeatherBgEnabled, isTrue);
    expect(state.starryNightEnabled, isFalse);

    // Enabling Starry Night turns off Live Weather automatically
    await state.setStarryNightEnabled(true);
    expect(state.starryNightEnabled, isTrue);
    expect(state.liveWeatherBgEnabled, isFalse);

    // Enabling Live Weather turns off Starry Night automatically
    await state.setLiveWeatherBgEnabled(true);
    expect(state.liveWeatherBgEnabled, isTrue);
    expect(state.starryNightEnabled, isFalse);

    await state.setLiveWeatherBgEnabled(false);
    expect(state.liveWeatherBgEnabled, isFalse);
    expect(state.starryNightEnabled, isFalse);
    final backup = state.exportBackupJson();
    final restored = AppState();
    expect(await restored.importBackupJson(backup), isTrue);
    expect(restored.liveWeatherBgEnabled, isFalse);
    expect(restored.starryNightEnabled, isFalse);

    final samples = [
      (0, true, DateTime(2027, 1, 1, 12, 0)), // clear day
      (2, true, DateTime(2027, 1, 1, 17, 30)), // dusk partly cloudy
      (3, true, DateTime(2027, 1, 1, 14, 0)), // overcast day
      (45, false, DateTime(2027, 1, 1, 22, 0)), // foggy night
      (63, false, DateTime(2027, 1, 1, 23, 0)), // rainy night
      (95, false, DateTime(2027, 1, 1, 1, 0)), // thunderstorm night
      (0, false, DateTime(2027, 1, 1, 21, 0)), // clear starry night + moon
    ];

    for (final (code, isDay, now) in samples) {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(AppThemeMode.darkBlue),
          home: Scaffold(
            body: StarryNightBackground(
              height: 180,
              enabled: true,
              liveWeatherEnabled: true,
              nowOverride: now,
              weather: WeatherSnapshot(
                temperatureC: 20,
                weatherCode: code,
                isDay: isDay,
                cityId: 'cairo',
                fetchedAtIso: now.toUtc().toIso8601String(),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.takeException(), isNull);
    }

    // Verify Settings Hub shows categories and Appearance sub-page has the toggle
    await state.setLocale(const Locale('ar'));
    await tester.pumpWidget(HabitTrackerApp(state: state));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('المظهر والخلفية'), findsOneWidget);
    await tester.tap(find.text('المظهر والخلفية'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('خلفية الطقس التفاعلية'), findsOneWidget);
  });
}
