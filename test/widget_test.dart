import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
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
  });

  test('AppState handles skip/freeze streak preservation, notes, todos, focus, PIN, and JSON backup',
      () async {
    final state = AppState();
    await state.load();
    expect(state.activeHabits.isNotEmpty, isTrue);

    final today = dateOnly(DateTime.now());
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
    // Day -3 done, Day -2 done, Day -1 SKIPPED (freeze), Today done -> streak = 3!
    await state.markHabitDone(h, today.subtract(const Duration(days: 3)));
    await state.markHabitDone(h, today.subtract(const Duration(days: 2)));
    await state.toggleSkipHabit(h, today.subtract(const Duration(days: 1)));
    await state.markHabitDone(h, today);

    final stats = state.statsForHabit(h);
    expect(stats.skippedDays, 1);
    expect(stats.currentStreak, 3);
    expect(stats.completionRate, 1.0); // freeze does not penalize completion %

    // Daily note persistence
    await state.setNoteForDate(h.id, today, 'Finished chapter 4');
    expect(state.noteForDate(h.id, today), 'Finished chapter 4');

    // To-Do & Focus session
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
  });

  testWidgets('HabitTrackerApp renders tabs without outer starry night toggle and navigates cleanly',
      (WidgetTester tester) async {
    final state = AppState();
    await state.load();

    await tester.pumpWidget(HabitTrackerApp(state: state));
    await tester.pump(const Duration(milliseconds: 300));

    // Today screen renders without the old starry night quick toggle button
    expect(find.text('اليوم'), findsWidgets);
    expect(find.byTooltip('السماء المرصعة بالنجوم'), findsNothing);

    // Navigate to Statistics tab
    await tester.tap(find.byIcon(Icons.bar_chart_outlined));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('الإحصائيات'), findsWidgets);
    expect(find.text('مقارنة هذا الأسبوع بالسابق'), findsOneWidget);
    expect(find.text('أوسمة الإنجاز'), findsOneWidget);

    // Navigate to Settings tab and scroll to toggle English
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('الإعدادات'), findsWidgets);
    expect(find.text('السماء المرصعة بالنجوم'), findsOneWidget);

    final settingsList = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );
    await tester.drag(settingsList.first, const Offset(0, -500));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('English'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Settings'), findsWidgets);
    await tester.drag(settingsList.first, const Offset(0, -400));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Passcode Lock (PIN)'), findsOneWidget);
  });
}
