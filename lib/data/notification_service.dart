import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../models/habit.dart';

typedef NotificationActionHandler = Future<void> Function(
  String habitId,
  String actionId,
);

/// Handles local reminders on Android with:
/// - Per-weekday scheduling for daily habits
/// - Exact next-due scheduling for interval habits (e.g. every 2 days / 2 months)
/// - Multiple reminders per habit
/// - Smart Nudge 2 hours before end of logical day (cancelled when done)
/// - Quiet Hours guard (shifts/skips reminders during quiet window)
/// - To-Do task reminders
/// - Interactive action buttons: Done, +Step (for quantified habits), Skip (Freeze), Snooze 15m
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  NotificationActionHandler? _onAction;

  // Global notification policies mirrored from AppState
  bool _quietHoursEnabled = false;
  int _quietStartHour = 23;
  int _quietEndHour = 7;
  bool _vacationPaused = false;
  int _dayResetHour = 0;

  static const int _morningSummaryId = 900001;
  static const int _eveningSummaryId = 900002;
  static const String actionDone = 'action_done';
  static const String actionSkip = 'action_skip';
  static const String actionSnooze = 'action_snooze';
  static const String actionIncrement = 'action_increment';

  void setActionHandler(NotificationActionHandler handler) {
    _onAction = handler;
  }

  void configurePolicies({
    required bool quietHoursEnabled,
    required int quietStartHour,
    required int quietEndHour,
    required bool vacationPaused,
    required int dayResetHour,
  }) {
    _quietHoursEnabled = quietHoursEnabled;
    _quietStartHour = quietStartHour;
    _quietEndHour = quietEndHour;
    _vacationPaused = vacationPaused;
    _dayResetHour = dayResetHour;
  }

  bool _isInQuietHours(int hour) {
    if (!_quietHoursEnabled) return false;
    if (_quietStartHour == _quietEndHour) return false;
    if (_quietStartHour < _quietEndHour) {
      return hour >= _quietStartHour && hour < _quietEndHour;
    }
    // Overnight window e.g. 23 -> 7
    return hour >= _quietStartHour || hour < _quietEndHour;
  }

  tz.TZDateTime _applyQuietHours(tz.TZDateTime dt) {
    if (!_isInQuietHours(dt.hour)) return dt;
    // Shift gently to quietEndHour:00
    var shifted = tz.TZDateTime(
      tz.local,
      dt.year,
      dt.month,
      dt.day,
      _quietEndHour,
      0,
    );
    if (!shifted.isAfter(dt)) {
      shifted = shifted.add(const Duration(days: 1));
    }
    return shifted;
  }

  Future<void> init() async {
    if (_initialized || kIsWeb) return;
    try {
      tz.initializeTimeZones();
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const settings = InitializationSettings(android: androidSettings);
      await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: (response) async {
          final payload = response.payload;
          final actionId = response.actionId;
          if (payload != null &&
              payload.isNotEmpty &&
              actionId != null &&
              actionId.isNotEmpty) {
            if (actionId == actionSnooze) {
              await scheduleSnooze(
                habitId: payload,
                title: 'Habit Reminder',
                isAr: true,
              );
            } else {
              await _onAction?.call(payload, actionId);
            }
          }
        },
      );
      _initialized = true;
    } catch (_) {
      // Safe fallback in headless tests or unsupported platforms.
    }
  }

  Future<void> requestPermissions() async {
    if (kIsWeb || !_initialized) return;
    try {
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
    } catch (_) {}
  }

  int _baseIdForHabit(String habitId) =>
      ((habitId.hashCode & 0x7FFFFFFF) % 40000) * 20;

  int _idForTodo(String todoId) =>
      820000 + ((todoId.hashCode & 0x7FFFFFFF) % 25000);

  Future<void> scheduleSnooze({
    required String habitId,
    required String title,
    required bool isAr,
  }) async {
    if (kIsWeb || !_initialized) return;
    try {
      final scheduled = _applyQuietHours(
        tz.TZDateTime.now(tz.local).add(const Duration(minutes: 15)),
      );
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          'habit_reminders',
          'Habit Reminders',
          channelDescription: 'Reminders for your scheduled habits',
          importance: Importance.high,
          priority: Priority.high,
          actions: [
            AndroidNotificationAction(actionDone, isAr ? 'تم ✓' : 'Done ✓'),
            AndroidNotificationAction(actionSkip, isAr ? 'تخطي ❄️' : 'Skip'),
          ],
        ),
      );
      await _plugin.zonedSchedule(
        id: 850000 + (habitId.hashCode & 0xFFF),
        scheduledDate: scheduled,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: title,
        body: isAr ? 'تذكير مؤجل لمدة 15 دقيقة' : 'Snoozed 15-minute reminder',
        payload: habitId,
      );
    } catch (_) {}
  }

  Future<void> scheduleHabitReminder(
    Habit habit, {
    required bool isAr,
    DateTime? nextIntervalDue,
    bool completedToday = false,
    int? remainingCount,
    DateTime? snoozeUntilDate,
  }) async {
    if (kIsWeb || !_initialized) return;
    await cancelHabitReminder(habit.id);
    if (habit.archived || habit.paused || _vacationPaused) return;

    final reminders = habit.allReminders;
    if (reminders.isEmpty && !habit.smartNudgeEnabled) return;

    try {
      await requestPermissions();
      final baseId = _baseIdForHabit(habit.id);
      final step = habit.quickIncrements.isNotEmpty
          ? habit.quickIncrements.first
          : (habit.dailyTargetCount >= 100 ? 100 : 1);
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          'habit_reminders',
          'Habit Reminders',
          channelDescription: 'Reminders for your scheduled habits',
          importance: Importance.high,
          priority: Priority.high,
          actions: [
            AndroidNotificationAction(actionDone, isAr ? 'تم ✓' : 'Done ✓'),
            if (habit.isQuantified)
              AndroidNotificationAction(
                actionIncrement,
                '+$step',
              ),
            AndroidNotificationAction(actionSkip, isAr ? 'تخطي ❄️' : 'Skip'),
            AndroidNotificationAction(
              actionSnooze,
              isAr ? 'تأجيل 15 د' : 'Snooze 15m',
            ),
          ],
        ),
      );

      final hasPartial = remainingCount != null &&
          remainingCount > 0 &&
          habit.isQuantified &&
          remainingCount < habit.dailyTargetCount;
      final unitSuffix =
          habit.targetUnit.trim().isEmpty ? '' : ' ${habit.targetUnit.trim()}';
      final body = hasPartial
          ? (isAr
              ? 'فاضلك $remainingCount$unitSuffix من ${habit.title} عشان تكمّل هدفك اليوم!'
              : '$remainingCount$unitSuffix left for ${habit.title} today!')
          : (isAr
              ? 'حان وقت الالتزام بعادتك اليوم وحافظ على سلسلتك!'
              : 'Time for your habit! Keep your streak alive.');

      var slot = 0;
      for (final (hour, minute) in reminders.take(4)) {
        if (snoozeUntilDate != null &&
            habit.scheduleType != HabitScheduleType.interval) {
          // Period goal already met (weekly/monthly): wait until the start of the next period.
          final target = dateOnly(snoozeUntilDate);
          final scheduled = _applyQuietHours(
            tz.TZDateTime(
              tz.local,
              target.year,
              target.month,
              target.day,
              hour,
              minute,
            ),
          );
          if (scheduled.isAfter(tz.TZDateTime.now(tz.local)) && slot < 16) {
            await _plugin.zonedSchedule(
              id: baseId + slot++,
              scheduledDate: scheduled,
              notificationDetails: details,
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              title: habit.title,
              body: body,
              payload: habit.id,
            );
          }
        } else if (habit.scheduleType == HabitScheduleType.interval) {
          // Schedule next 4 exact due dates (no spam on off-days!)
          var due = dateOnly(nextIntervalDue ?? habit.createdAt);
          final now = tz.TZDateTime.now(tz.local);
          var scheduled = tz.TZDateTime(
            tz.local,
            due.year,
            due.month,
            due.day,
            hour,
            minute,
          );
          var guard = 0;
          while (scheduled.isBefore(now) && guard < 32) {
            due = addInterval(due, habit.intervalValue, habit.intervalUnit);
            scheduled = tz.TZDateTime(
              tz.local,
              due.year,
              due.month,
              due.day,
              hour,
              minute,
            );
            guard++;
          }
          if (slot < 16) {
            await _plugin.zonedSchedule(
              id: baseId + slot++,
              scheduledDate: _applyQuietHours(scheduled),
              notificationDetails: details,
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              title: habit.title,
              body: body,
              payload: habit.id,
            );
          }
        } else if (habit.scheduleType == HabitScheduleType.daily &&
            habit.weekdays.isNotEmpty &&
            habit.weekdays.length < 7 &&
            reminders.length == 1) {
          for (final weekday in habit.weekdays) {
            if (slot >= 16) break;
            final scheduled = _applyQuietHours(
              _nextInstanceOfWeekdayTime(weekday, hour, minute),
            );
            await _plugin.zonedSchedule(
              id: baseId + slot++,
              scheduledDate: scheduled,
              notificationDetails: details,
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              title: habit.title,
              body: body,
              payload: habit.id,
              matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
            );
          }
        } else if (slot < 16) {
          final scheduled = _applyQuietHours(_nextInstanceOfTime(hour, minute));
          await _plugin.zonedSchedule(
            id: baseId + slot++,
            scheduledDate: scheduled,
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            title: habit.title,
            body: body,
            payload: habit.id,
            matchDateTimeComponents: DateTimeComponents.time,
          );
        }
      }

      // Smart Nudge: 2 hours before end of logical day if not done yet
      if (habit.smartNudgeEnabled && !completedToday) {
        final endHour = _dayResetHour == 0 ? 24 : _dayResetHour;
        final nudgeHour = (endHour - 2 + 24) % 24;
        final nudgeTime = _nextInstanceOfTime(nudgeHour, 0);
        if (!_isInQuietHours(nudgeTime.hour)) {
          final nudgeBody = hasPartial
              ? (isAr
                  ? 'فاضلك $remainingCount$unitSuffix من ${habit.title} — باقي ساعتين قبل نهاية اليوم!'
                  : '$remainingCount$unitSuffix left for ${habit.title} — 2 hours remaining today!')
              : (isAr
                  ? 'باقي ساعتين قبل نهاية اليوم — لسه تقدر تنجزها!'
                  : '2 hours left today — you still have time!');
          await _plugin.zonedSchedule(
            id: baseId + 18,
            scheduledDate: nudgeTime,
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            title: isAr
                ? 'تذكير لطيف: ${habit.title}'
                : 'Smart nudge: ${habit.title}',
            body: nudgeBody,
            payload: habit.id,
          );
        }
      }
    } catch (_) {}
  }

  Future<void> cancelHabitReminder(String habitId) async {
    if (kIsWeb || !_initialized) return;
    try {
      final baseId = _baseIdForHabit(habitId);
      for (var i = 0; i < 20; i++) {
        await _plugin.cancel(id: baseId + i);
      }
    } catch (_) {}
  }

  Future<void> cancelSmartNudge(String habitId) async {
    if (kIsWeb || !_initialized) return;
    try {
      await _plugin.cancel(id: _baseIdForHabit(habitId) + 18);
    } catch (_) {}
  }

  Future<void> scheduleTodoReminder(TodoTask task, {required bool isAr}) async {
    if (kIsWeb || !_initialized) return;
    await cancelTodoReminder(task.id);
    if (task.completed || !task.hasReminder || _vacationPaused) return;
    try {
      await requestPermissions();
      var scheduled = tz.TZDateTime(
        tz.local,
        task.dueDate.year,
        task.dueDate.month,
        task.dueDate.day,
        task.reminderHour!,
        task.reminderMinute!,
      );
      if (scheduled.isBefore(tz.TZDateTime.now(tz.local))) return;
      scheduled = _applyQuietHours(scheduled);
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'todo_reminders',
          'Task Reminders',
          channelDescription: 'Reminders for your To-Do tasks',
          importance: Importance.high,
          priority: Priority.high,
        ),
      );
      await _plugin.zonedSchedule(
        id: _idForTodo(task.id),
        scheduledDate: scheduled,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: isAr ? 'تذكير مهمة: ${task.title}' : 'Task: ${task.title}',
        body: task.note.isNotEmpty
            ? task.note
            : (isAr ? 'حان موعد تنفيذ المهمة' : 'Time to complete this task'),
      );
    } catch (_) {}
  }

  Future<void> cancelTodoReminder(String todoId) async {
    if (kIsWeb || !_initialized) return;
    try {
      await _plugin.cancel(id: _idForTodo(todoId));
    } catch (_) {}
  }

  Future<void> scheduleDailySummaries({
    required bool morningEnabled,
    required int morningHour,
    required int morningMinute,
    required bool eveningEnabled,
    required int eveningHour,
    required int eveningMinute,
    required bool isAr,
  }) async {
    if (kIsWeb || !_initialized) return;
    try {
      if (_vacationPaused) {
        await _plugin.cancel(id: _morningSummaryId);
        await _plugin.cancel(id: _eveningSummaryId);
        return;
      }
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_summaries',
          'Daily Summaries',
          channelDescription: 'Start-of-day and end-of-day habit summaries',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      );

      if (morningEnabled) {
        await requestPermissions();
        await _plugin.zonedSchedule(
          id: _morningSummaryId,
          scheduledDate: _applyQuietHours(
            _nextInstanceOfTime(morningHour, morningMinute),
          ),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: isAr ? 'صباح الإنجاز ☀️' : 'Good Morning ☀️',
          body: isAr
              ? 'راجع عاداتك ومهامك لليوم وابدأ يومك بقوة.'
              : 'Review your habits and tasks for today and start strong.',
          matchDateTimeComponents: DateTimeComponents.time,
        );
      } else {
        await _plugin.cancel(id: _morningSummaryId);
      }

      if (eveningEnabled) {
        await requestPermissions();
        await _plugin.zonedSchedule(
          id: _eveningSummaryId,
          scheduledDate: _applyQuietHours(
            _nextInstanceOfTime(eveningHour, eveningMinute),
          ),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: isAr ? 'ملخص نهاية اليوم 🌙' : 'End-of-Day Check-In 🌙',
          body: isAr
              ? 'لا تنسَ تسجيل عاداتك المكتملة قبل النوم!'
              : "Don't forget to check off today's habits before bed!",
          matchDateTimeComponents: DateTimeComponents.time,
        );
      } else {
        await _plugin.cancel(id: _eveningSummaryId);
      }
    } catch (_) {}
  }

  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  tz.TZDateTime _nextInstanceOfWeekdayTime(
    int weekday,
    int hour,
    int minute,
  ) {
    var scheduled = _nextInstanceOfTime(hour, minute);
    while (scheduled.weekday != weekday) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
