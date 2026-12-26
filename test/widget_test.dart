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
}
