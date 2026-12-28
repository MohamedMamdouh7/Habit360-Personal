import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_habit_tracker/data/do7a_sync_service.dart';
import 'package:my_habit_tracker/main.dart';
import 'package:my_habit_tracker/models/habit.dart';
import 'package:my_habit_tracker/state/app_state.dart';
import 'package:my_habit_tracker/theme/app_theme.dart';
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

    // Navigate to Settings and verify "Load sample habits" is gone
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('إضافة عادات تجريبية'), findsNothing);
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
}
