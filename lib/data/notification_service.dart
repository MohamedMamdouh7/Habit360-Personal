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
/// - Custom morning/evening summary times
/// - Interactive action buttons: Done, Skip (Freeze), Snooze 15m
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  NotificationActionHandler? _onAction;

  static const int _morningSummaryId = 900001;
  static const int _eveningSummaryId = 900002;
  static const String actionDone = 'action_done';
  static const String actionSkip = 'action_skip';
  static const String actionSnooze = 'action_snooze';

  void setActionHandler(NotificationActionHandler handler) {
    _onAction = handler;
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
      ((habitId.hashCode & 0x7FFFFFFF) % 100000) * 8;

  Future<void> scheduleSnooze({
    required String habitId,
    required String title,
    required bool isAr,
  }) async {
    if (kIsWeb || !_initialized) return;
    try {
      final scheduled =
          tz.TZDateTime.now(tz.local).add(const Duration(minutes: 15));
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

  Future<void> scheduleHabitReminder(Habit habit, {required bool isAr}) async {
    if (kIsWeb || !_initialized) return;
    await cancelHabitReminder(habit.id);
    if (!habit.hasReminder || habit.archived) return;

    try {
      await requestPermissions();
      final baseId = _baseIdForHabit(habit.id);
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
            AndroidNotificationAction(
              actionSnooze,
              isAr ? 'تأجيل 15 د' : 'Snooze 15m',
            ),
          ],
        ),
      );

      final body = isAr
          ? 'حان وقت الالتزام بعادتك اليوم وحافظ على سلسلتك!'
          : 'Time for your habit! Keep your streak alive.';

      if (habit.scheduleType == HabitScheduleType.daily &&
          habit.weekdays.isNotEmpty &&
          habit.weekdays.length < 7) {
        for (final weekday in habit.weekdays) {
          final scheduled = _nextInstanceOfWeekdayTime(
            weekday,
            habit.reminderHour!,
            habit.reminderMinute!,
          );
          await _plugin.zonedSchedule(
            id: baseId + weekday,
            scheduledDate: scheduled,
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            title: habit.title,
            body: body,
            payload: habit.id,
            matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          );
        }
      } else {
        final scheduled = _nextInstanceOfTime(
          habit.reminderHour!,
          habit.reminderMinute!,
        );
        await _plugin.zonedSchedule(
          id: baseId,
          scheduledDate: scheduled,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          title: habit.title,
          body: body,
          payload: habit.id,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      }
    } catch (_) {}
  }

  Future<void> cancelHabitReminder(String habitId) async {
    if (kIsWeb || !_initialized) return;
    try {
      final baseId = _baseIdForHabit(habitId);
      await _plugin.cancel(id: baseId);
      for (var d = 1; d <= 7; d++) {
        await _plugin.cancel(id: baseId + d);
      }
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
          scheduledDate: _nextInstanceOfTime(morningHour, morningMinute),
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
          scheduledDate: _nextInstanceOfTime(eveningHour, eveningMinute),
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
