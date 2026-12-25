import 'package:material_ui/material_ui.dart';

/// Special log values stored in `logs[habitId][dateKey]`.
const int kSkippedLogValue = -2;
const int kSlippedLogValue = -1;

/// Whether the user is building a positive habit or breaking/quitting a bad one.
enum HabitGoalKind { build, quit }

/// Scheduling modes matching Habit360.
enum HabitScheduleType {
  /// Occurs on specific weekdays (default: all 7 days).
  daily,

  /// Target N completions per week (e.g. Gym 5x/week).
  weekly,

  /// Target N completions per month (e.g. Guitar 2x/month).
  monthly,
}

/// Grouping by time of day.
enum TimeOfDayGroup { morning, afternoon, evening, anytime }

/// Priority levels for To-Do tasks.
enum TodoPriority { low, medium, high }

/// Formats a [DateTime] as local calendar date key `YYYY-MM-DD`.
String formatDateKey(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

DateTime parseDateKey(String key) {
  final parts = key.split('-');
  if (parts.length != 3) return dateOnly(DateTime.now());
  return DateTime(
    int.tryParse(parts[0]) ?? DateTime.now().year,
    int.tryParse(parts[1]) ?? DateTime.now().month,
    int.tryParse(parts[2]) ?? DateTime.now().day,
  );
}

/// Returns the start of the week containing [date] using [firstDayOfWeek]
/// (ISO weekday: 6 = Saturday, 7 = Sunday, 1 = Monday).
DateTime startOfWeek(DateTime date, {int firstDayOfWeek = DateTime.saturday}) {
  final d = dateOnly(date);
  final diff = (d.weekday - firstDayOfWeek + 7) % 7;
  return d.subtract(Duration(days: diff));
}

class Habit {
  const Habit({
    required this.id,
    required this.title,
    required this.iconKey,
    required this.colorValue,
    required this.goalKind,
    required this.scheduleType,
    required this.weekdays,
    required this.targetPerPeriod,
    required this.dailyTargetCount,
    required this.timeOfDay,
    required this.createdAt,
    this.reminderHour,
    this.reminderMinute,
    this.archived = false,
    this.order = 0,
    this.note = '',
    this.subtasks = const [],
    this.dailySavedMoney = 0.0,
    this.dailySavedMinutes = 0,
    this.targetUnit = '',
  });

  final String id;
  final String title;
  final String iconKey;
  final int colorValue;
  final HabitGoalKind goalKind;
  final HabitScheduleType scheduleType;

  /// ISO weekdays: 1 = Monday .. 7 = Sunday. Used when [scheduleType] == daily.
  final List<int> weekdays;

  /// For weekly (e.g. 5x/week) or monthly (e.g. 2x/month).
  final int targetPerPeriod;

  /// For daily check-off (1) or daily target (e.g. 1000 times, 20 pages, 8 glasses).
  final int dailyTargetCount;

  /// Unit label for [dailyTargetCount] (e.g. 'times', 'pages', 'minutes', or custom).
  final String targetUnit;

  final TimeOfDayGroup timeOfDay;
  final DateTime createdAt;
  final int? reminderHour;
  final int? reminderMinute;
  final bool archived;
  final int order;
  final String note;

  /// Optional ordered sub-steps for habit stacking / routine checklist.
  final List<String> subtasks;

  /// Optional daily savings for Quit habits (money in EGP / minutes saved).
  final double dailySavedMoney;
  final int dailySavedMinutes;

  Color get color => Color(colorValue);

  bool get hasReminder => reminderHour != null && reminderMinute != null;

  bool get isEveryDay =>
      scheduleType == HabitScheduleType.daily && weekdays.length == 7;

  bool isScheduledOn(DateTime date) {
    final d = dateOnly(date);
    if (d.isBefore(dateOnly(createdAt))) return false;
    return switch (scheduleType) {
      HabitScheduleType.daily => weekdays.contains(d.weekday),
      HabitScheduleType.weekly => true,
      HabitScheduleType.monthly => true,
    };
  }

  Habit copyWith({
    String? id,
    String? title,
    String? iconKey,
    int? colorValue,
    HabitGoalKind? goalKind,
    HabitScheduleType? scheduleType,
    List<int>? weekdays,
    int? targetPerPeriod,
    int? dailyTargetCount,
    String? targetUnit,
    TimeOfDayGroup? timeOfDay,
    DateTime? createdAt,
    int? reminderHour,
    int? reminderMinute,
    bool clearReminder = false,
    bool? archived,
    int? order,
    String? note,
    List<String>? subtasks,
    double? dailySavedMoney,
    int? dailySavedMinutes,
  }) {
    return Habit(
      id: id ?? this.id,
      title: title ?? this.title,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
      goalKind: goalKind ?? this.goalKind,
      scheduleType: scheduleType ?? this.scheduleType,
      weekdays: weekdays ?? this.weekdays,
      targetPerPeriod: targetPerPeriod ?? this.targetPerPeriod,
      dailyTargetCount: dailyTargetCount ?? this.dailyTargetCount,
      targetUnit: targetUnit ?? this.targetUnit,
      timeOfDay: timeOfDay ?? this.timeOfDay,
      createdAt: createdAt ?? this.createdAt,
      reminderHour: clearReminder ? null : (reminderHour ?? this.reminderHour),
      reminderMinute:
          clearReminder ? null : (reminderMinute ?? this.reminderMinute),
      archived: archived ?? this.archived,
      order: order ?? this.order,
      note: note ?? this.note,
      subtasks: subtasks ?? this.subtasks,
      dailySavedMoney: dailySavedMoney ?? this.dailySavedMoney,
      dailySavedMinutes: dailySavedMinutes ?? this.dailySavedMinutes,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'iconKey': iconKey,
        'colorValue': colorValue,
        'goalKind': goalKind.name,
        'scheduleType': scheduleType.name,
        'weekdays': weekdays,
        'targetPerPeriod': targetPerPeriod,
        'dailyTargetCount': dailyTargetCount,
        'targetUnit': targetUnit,
        'timeOfDay': timeOfDay.name,
        'createdAt': formatDateKey(createdAt),
        'reminderHour': reminderHour,
        'reminderMinute': reminderMinute,
        'archived': archived,
        'order': order,
        'note': note,
        'subtasks': subtasks,
        'dailySavedMoney': dailySavedMoney,
        'dailySavedMinutes': dailySavedMinutes,
      };

  factory Habit.fromJson(Map<String, dynamic> json) {
    final weekdaysRaw = json['weekdays'];
    final parsedWeekdays = weekdaysRaw is List
        ? weekdaysRaw.map((e) => (e as num).toInt()).toList()
        : const [1, 2, 3, 4, 5, 6, 7];

    final subtasksRaw = json['subtasks'];
    final parsedSubtasks = subtasksRaw is List
        ? subtasksRaw.map((e) => e.toString()).where((s) => s.isNotEmpty).toList()
        : const <String>[];

    return Habit(
      id: json['id'] as String? ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      title: json['title'] as String? ?? '',
      iconKey: json['iconKey'] as String? ?? 'star',
      colorValue: (json['colorValue'] as num?)?.toInt() ?? 0xFF00BFA5,
      goalKind: HabitGoalKind.values.firstWhere(
        (e) => e.name == json['goalKind'],
        orElse: () => HabitGoalKind.build,
      ),
      scheduleType: HabitScheduleType.values.firstWhere(
        (e) => e.name == json['scheduleType'],
        orElse: () => HabitScheduleType.daily,
      ),
      weekdays: parsedWeekdays.isEmpty
          ? const [1, 2, 3, 4, 5, 6, 7]
          : parsedWeekdays,
      targetPerPeriod: (json['targetPerPeriod'] as num?)?.toInt() ?? 3,
      dailyTargetCount: (json['dailyTargetCount'] as num?)?.toInt() ?? 1,
      targetUnit: json['targetUnit'] as String? ?? '',
      timeOfDay: TimeOfDayGroup.values.firstWhere(
        (e) => e.name == json['timeOfDay'],
        orElse: () => TimeOfDayGroup.anytime,
      ),
      createdAt: json['createdAt'] is String
          ? parseDateKey(json['createdAt'] as String)
          : dateOnly(DateTime.now()),
      reminderHour: (json['reminderHour'] as num?)?.toInt(),
      reminderMinute: (json['reminderMinute'] as num?)?.toInt(),
      archived: json['archived'] as bool? ?? false,
      order: (json['order'] as num?)?.toInt() ?? 0,
      note: json['note'] as String? ?? '',
      subtasks: parsedSubtasks,
      dailySavedMoney: (json['dailySavedMoney'] as num?)?.toDouble() ?? 0.0,
      dailySavedMinutes: (json['dailySavedMinutes'] as num?)?.toInt() ?? 0,
    );
  }
}

/// One-time To-Do task inspired by Habit360.
class TodoTask {
  const TodoTask({
    required this.id,
    required this.title,
    required this.dueDate,
    this.priority = TodoPriority.medium,
    this.completed = false,
    this.note = '',
    this.createdAt,
  });

  final String id;
  final String title;
  final DateTime dueDate;
  final TodoPriority priority;
  final bool completed;
  final String note;
  final DateTime? createdAt;

  TodoTask copyWith({
    String? id,
    String? title,
    DateTime? dueDate,
    TodoPriority? priority,
    bool? completed,
    String? note,
  }) {
    return TodoTask(
      id: id ?? this.id,
      title: title ?? this.title,
      dueDate: dueDate ?? this.dueDate,
      priority: priority ?? this.priority,
      completed: completed ?? this.completed,
      note: note ?? this.note,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'dueDate': formatDateKey(dueDate),
        'priority': priority.name,
        'completed': completed,
        'note': note,
      };

  factory TodoTask.fromJson(Map<String, dynamic> json) {
    return TodoTask(
      id: json['id'] as String? ??
          't_${DateTime.now().microsecondsSinceEpoch}',
      title: json['title'] as String? ?? '',
      dueDate: json['dueDate'] is String
          ? parseDateKey(json['dueDate'] as String)
          : dateOnly(DateTime.now()),
      priority: TodoPriority.values.firstWhere(
        (e) => e.name == json['priority'],
        orElse: () => TodoPriority.medium,
      ),
      completed: json['completed'] as bool? ?? false,
      note: json['note'] as String? ?? '',
    );
  }
}

/// Completed Pomodoro focus session log.
class FocusSession {
  const FocusSession({
    required this.id,
    required this.label,
    required this.durationMinutes,
    required this.completedAt,
    this.linkedHabitId,
  });

  final String id;
  final String label;
  final int durationMinutes;
  final DateTime completedAt;
  final String? linkedHabitId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'durationMinutes': durationMinutes,
        'completedAt': completedAt.toIso8601String(),
        'linkedHabitId': linkedHabitId,
      };

  factory FocusSession.fromJson(Map<String, dynamic> json) {
    return FocusSession(
      id: json['id'] as String? ??
          'f_${DateTime.now().microsecondsSinceEpoch}',
      label: json['label'] as String? ?? 'Focus',
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 25,
      completedAt: json['completedAt'] is String
          ? (DateTime.tryParse(json['completedAt'] as String) ?? DateTime.now())
          : DateTime.now(),
      linkedHabitId: json['linkedHabitId'] as String?,
    );
  }
}

/// Summary statistics for an individual habit.
class HabitStats {
  const HabitStats({
    required this.daysSinceStarted,
    required this.currentStreak,
    required this.bestStreak,
    required this.totalCompletions,
    required this.skippedDays,
    required this.completionRate,
  });

  final int daysSinceStarted;
  final int currentStreak;
  final int bestStreak;
  final int totalCompletions;
  final int skippedDays;

  /// Value in range [0.0, 1.0].
  final double completionRate;
}

/// Day completion status for calendars and week strips.
enum DayStatus { none, skipped, partial, full }
