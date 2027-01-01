import 'package:material_ui/material_ui.dart';
import '../data/prayer_times.dart';

/// Special log values stored in `logs[habitId][dateKey]`.
const int kSkippedLogValue = -2;
const int kSlippedLogValue = -1;

/// Built-in category keys for grouping and filtering habits & todos.
const List<String> kHabitCategories = [
  'spiritual',
  'health',
  'work',
  'study',
  'home',
  'finance',
];

/// Built-in quit-habit slip trigger keys.
const List<String> kSlipTriggerKeys = [
  'boredom',
  'stress',
  'lateNight',
  'social',
  'fatigue',
  'other',
];

/// Built-in bottom nav tab IDs.
const List<String> kAllNavTabIds = ['today', 'habits', 'stats', 'settings'];

/// Whether the user is building a positive habit or breaking/quitting a bad one.
enum HabitGoalKind { build, quit }

/// Scheduling modes matching Habit360 + custom interval repeats.
enum HabitScheduleType {
  /// Occurs on specific weekdays (default: all 7 days).
  daily,

  /// Target N completions per week (e.g. Gym 5x/week).
  weekly,

  /// Target N completions per month (e.g. Guitar 2x/month).
  monthly,

  /// Repeats every N days, weeks, or months (e.g. water plants every 2 days / every 2 months).
  interval,
}

/// Unit for [HabitScheduleType.interval].
enum IntervalUnit { days, weeks, months }

/// Anchor mode for [HabitScheduleType.interval].
enum IntervalAnchor {
  /// Fixed cadence calculated from `createdAt` (startDate + k * interval).
  startDate,

  /// Adaptive cadence calculated from the last completion date (great for watering plants / maintenance).
  lastCompleted,
}

/// Recurrence mode for To-Do tasks.
enum TodoRecurrenceType { none, daily, weekly, monthly, interval }

/// Font size scale preference.
enum AppFontScale { small, medium, large }

extension AppFontScaleFactor on AppFontScale {
  double get factor => switch (this) {
        AppFontScale.small => 0.92,
        AppFontScale.medium => 1.0,
        AppFontScale.large => 1.12,
      };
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

/// Adds [value] units of [unit] to [base] safely (clamping month end day).
DateTime addInterval(DateTime base, int value, IntervalUnit unit) {
  final d = dateOnly(base);
  final step = value < 1 ? 1 : value;
  switch (unit) {
    case IntervalUnit.days:
      return d.add(Duration(days: step));
    case IntervalUnit.weeks:
      return d.add(Duration(days: step * 7));
    case IntervalUnit.months:
      final totalMonths = (d.year * 12 + (d.month - 1)) + step;
      final year = totalMonths ~/ 12;
      final month = (totalMonths % 12) + 1;
      final maxDay = DateUtils.getDaysInMonth(year, month);
      final day = d.day > maxDay ? maxDay : d.day;
      return DateTime(year, month, day);
  }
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
    this.extraReminders = const [],
    this.smartNudgeEnabled = false,
    this.archived = false,
    this.paused = false,
    this.endDate,
    this.order = 0,
    this.note = '',
    this.subtasks = const [],
    this.dailySavedMoney = 0.0,
    this.dailySavedMinutes = 0,
    this.targetUnit = '',
    this.intervalValue = 2,
    this.intervalUnit = IntervalUnit.days,
    this.intervalAnchor = IntervalAnchor.startDate,
    this.category = '',
    this.quickIncrements = const [],
    this.snoozedDates = const [],
    this.snoozedToDates = const [],
    this.cardGradient = false,
    this.dhikrText = '',
    this.dhikrSteps = const [],
    this.prayerReminder,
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

  /// For daily/interval check-off (1) or target (e.g. 1000 times, 20 pages, 8 glasses).
  final int dailyTargetCount;

  /// Unit label for [dailyTargetCount] (e.g. 'times', 'pages', 'minutes', or custom).
  final String targetUnit;

  /// Interval settings used when [scheduleType] == [HabitScheduleType.interval].
  final int intervalValue;
  final IntervalUnit intervalUnit;
  final IntervalAnchor intervalAnchor;

  final TimeOfDayGroup timeOfDay;
  final DateTime createdAt;
  final int? reminderHour;
  final int? reminderMinute;

  /// Additional reminder times stored as `"HH:mm"`.
  final List<String> extraReminders;

  /// Smart nudge 2 hours before logical day ends if not completed.
  final bool smartNudgeEnabled;

  final bool archived;

  /// Temporarily paused without breaking streaks.
  final bool paused;

  /// Optional challenge end date; auto-archives once passed.
  final DateTime? endDate;

  final int order;
  final String note;

  /// Optional category key from [kHabitCategories] or custom label.
  final String category;

  /// Optional custom quick-increment steps (e.g. [1, 10, 100]).
  final List<int> quickIncrements;

  /// Date keys (`YYYY-MM-DD`) snoozed forward to the next day.
  final List<String> snoozedDates;

  /// Date keys (`YYYY-MM-DD`) that received a snoozed habit from the prior day.
  final List<String> snoozedToDates;

  /// Subtle tinted card gradient styling.
  final bool cardGradient;

  /// Optional dhikr, supplication, or mantra shown above the interactive tap counter.
  final String dhikrText;

  /// Optional ordered sequence of dhikr steps (e.g. SubhanAllah 33 -> Alhamdulillah 33 -> Allahu Akbar 34).
  final List<DhikrStep> dhikrSteps;

  /// Optional prayer-time relative reminder rule (e.g. 15 minutes after Fajr).
  final PrayerReminderRule? prayerReminder;

  bool get hasDhikrSequence => dhikrSteps.isNotEmpty;

  /// Optional ordered sub-steps for habit stacking / routine checklist.
  final List<String> subtasks;

  /// Optional daily savings for Quit habits (money in EGP / minutes saved).
  final double dailySavedMoney;
  final int dailySavedMinutes;

  Color get color => Color(colorValue);

  bool get hasReminder => reminderHour != null && reminderMinute != null;

  bool get isEveryDay =>
      scheduleType == HabitScheduleType.daily && weekdays.length == 7;

  bool get isInterval => scheduleType == HabitScheduleType.interval;

  bool get isQuantified =>
      goalKind == HabitGoalKind.build && dailyTargetCount > 1;

  /// Returns all configured reminder `(hour, minute)` pairs deduplicated.
  List<(int, int)> get allReminders {
    final seen = <String>{};
    final out = <(int, int)>[];
    if (hasReminder) {
      final k = '$reminderHour:$reminderMinute';
      seen.add(k);
      out.add((reminderHour!, reminderMinute!));
    }
    for (final raw in extraReminders) {
      final parts = raw.split(':');
      if (parts.length != 2) continue;
      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
        continue;
      }
      final k = '$h:$m';
      if (seen.add(k)) out.add((h, m));
    }
    return out;
  }

  /// Checks if fixed-start interval matches [date].
  bool isFixedIntervalDueOn(DateTime date) {
    final d = dateOnly(date);
    final start = dateOnly(createdAt);
    if (d.isBefore(start)) return false;
    final step = intervalValue < 1 ? 1 : intervalValue;
    switch (intervalUnit) {
      case IntervalUnit.days:
        return d.difference(start).inDays % step == 0;
      case IntervalUnit.weeks:
        return d.difference(start).inDays % (step * 7) == 0;
      case IntervalUnit.months:
        final monthsDiff = (d.year - start.year) * 12 + (d.month - start.month);
        if (monthsDiff < 0 || monthsDiff % step != 0) return false;
        final maxDay = DateUtils.getDaysInMonth(d.year, d.month);
        final targetDay = start.day > maxDay ? maxDay : start.day;
        return d.day == targetDay;
    }
  }

  bool isScheduledOn(DateTime date) {
    final d = dateOnly(date);
    if (d.isBefore(dateOnly(createdAt))) return false;
    if (endDate != null && d.isAfter(dateOnly(endDate!))) return false;
    return switch (scheduleType) {
      HabitScheduleType.daily => weekdays.contains(d.weekday),
      HabitScheduleType.weekly => true,
      HabitScheduleType.monthly => true,
      HabitScheduleType.interval => isFixedIntervalDueOn(d),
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
    int? intervalValue,
    IntervalUnit? intervalUnit,
    IntervalAnchor? intervalAnchor,
    TimeOfDayGroup? timeOfDay,
    DateTime? createdAt,
    int? reminderHour,
    int? reminderMinute,
    bool clearReminder = false,
    List<String>? extraReminders,
    bool? smartNudgeEnabled,
    bool? archived,
    bool? paused,
    DateTime? endDate,
    bool clearEndDate = false,
    int? order,
    String? note,
    String? category,
    List<int>? quickIncrements,
    List<String>? snoozedDates,
    List<String>? snoozedToDates,
    bool? cardGradient,
    String? dhikrText,
    List<DhikrStep>? dhikrSteps,
    PrayerReminderRule? prayerReminder,
    bool clearPrayerReminder = false,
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
      intervalValue: intervalValue ?? this.intervalValue,
      intervalUnit: intervalUnit ?? this.intervalUnit,
      intervalAnchor: intervalAnchor ?? this.intervalAnchor,
      timeOfDay: timeOfDay ?? this.timeOfDay,
      createdAt: createdAt ?? this.createdAt,
      reminderHour: clearReminder ? null : (reminderHour ?? this.reminderHour),
      reminderMinute:
          clearReminder ? null : (reminderMinute ?? this.reminderMinute),
      extraReminders: extraReminders ?? this.extraReminders,
      smartNudgeEnabled: smartNudgeEnabled ?? this.smartNudgeEnabled,
      archived: archived ?? this.archived,
      paused: paused ?? this.paused,
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      order: order ?? this.order,
      note: note ?? this.note,
      category: category ?? this.category,
      quickIncrements: quickIncrements ?? this.quickIncrements,
      snoozedDates: snoozedDates ?? this.snoozedDates,
      snoozedToDates: snoozedToDates ?? this.snoozedToDates,
      cardGradient: cardGradient ?? this.cardGradient,
      dhikrText: dhikrText ?? this.dhikrText,
      dhikrSteps: dhikrSteps ?? this.dhikrSteps,
      prayerReminder: clearPrayerReminder
          ? null
          : (prayerReminder ?? this.prayerReminder),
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
        'intervalValue': intervalValue,
        'intervalUnit': intervalUnit.name,
        'intervalAnchor': intervalAnchor.name,
        'timeOfDay': timeOfDay.name,
        'createdAt': formatDateKey(createdAt),
        'reminderHour': reminderHour,
        'reminderMinute': reminderMinute,
        'extraReminders': extraReminders,
        'smartNudgeEnabled': smartNudgeEnabled,
        'archived': archived,
        'paused': paused,
        'endDate': endDate != null ? formatDateKey(endDate!) : null,
        'order': order,
        'note': note,
        'category': category,
        'quickIncrements': quickIncrements,
        'snoozedDates': snoozedDates,
        'snoozedToDates': snoozedToDates,
        'cardGradient': cardGradient,
        'dhikrText': dhikrText,
        'dhikrSteps': dhikrSteps.map((s) => s.toJson()).toList(),
        'prayerReminder': prayerReminder?.toJson(),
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

    final extraRemRaw = json['extraReminders'];
    final parsedExtraRem = extraRemRaw is List
        ? extraRemRaw.map((e) => e.toString()).where((s) => s.contains(':')).toList()
        : const <String>[];

    final quickRaw = json['quickIncrements'];
    final parsedQuick = quickRaw is List
        ? quickRaw.map((e) => (e as num).toInt()).where((n) => n > 0).toList()
        : const <int>[];

    final snoozedRaw = json['snoozedDates'];
    final parsedSnoozed = snoozedRaw is List
        ? snoozedRaw.map((e) => e.toString()).toList()
        : const <String>[];

    final snoozedToRaw = json['snoozedToDates'];
    final parsedSnoozedTo = snoozedToRaw is List
        ? snoozedToRaw.map((e) => e.toString()).toList()
        : const <String>[];

    final stepsRaw = json['dhikrSteps'];
    final parsedSteps = stepsRaw is List
        ? stepsRaw
            .whereType<Map>()
            .map((m) => DhikrStep.fromJson(Map<String, dynamic>.from(m)))
            .where((s) => s.text.trim().isNotEmpty && s.target > 0)
            .toList()
        : const <DhikrStep>[];

    final prayerRaw = json['prayerReminder'];
    final parsedPrayer = prayerRaw is Map
        ? PrayerReminderRule.fromJson(Map<String, dynamic>.from(prayerRaw))
        : null;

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
      intervalValue: ((json['intervalValue'] as num?)?.toInt() ?? 2).clamp(1, 365),
      intervalUnit: IntervalUnit.values.firstWhere(
        (e) => e.name == json['intervalUnit'],
        orElse: () => IntervalUnit.days,
      ),
      intervalAnchor: IntervalAnchor.values.firstWhere(
        (e) => e.name == json['intervalAnchor'],
        orElse: () => IntervalAnchor.startDate,
      ),
      timeOfDay: TimeOfDayGroup.values.firstWhere(
        (e) => e.name == json['timeOfDay'],
        orElse: () => TimeOfDayGroup.anytime,
      ),
      createdAt: json['createdAt'] is String
          ? parseDateKey(json['createdAt'] as String)
          : dateOnly(DateTime.now()),
      reminderHour: (json['reminderHour'] as num?)?.toInt(),
      reminderMinute: (json['reminderMinute'] as num?)?.toInt(),
      extraReminders: parsedExtraRem,
      smartNudgeEnabled: json['smartNudgeEnabled'] as bool? ?? false,
      archived: json['archived'] as bool? ?? false,
      paused: json['paused'] as bool? ?? false,
      endDate: json['endDate'] is String && (json['endDate'] as String).isNotEmpty
          ? parseDateKey(json['endDate'] as String)
          : null,
      order: (json['order'] as num?)?.toInt() ?? 0,
      note: json['note'] as String? ?? '',
      category: json['category'] as String? ?? '',
      quickIncrements: parsedQuick,
      snoozedDates: parsedSnoozed,
      snoozedToDates: parsedSnoozedTo,
      cardGradient: json['cardGradient'] as bool? ?? false,
      dhikrText: json['dhikrText'] as String? ?? '',
      dhikrSteps: parsedSteps,
      prayerReminder: parsedPrayer,
      subtasks: parsedSubtasks,
      dailySavedMoney: (json['dailySavedMoney'] as num?)?.toDouble() ?? 0.0,
      dailySavedMinutes: (json['dailySavedMinutes'] as num?)?.toInt() ?? 0,
    );
  }
}

/// To-Do task supporting recurrence, subtasks, reminder time, and category.
class TodoTask {
  const TodoTask({
    required this.id,
    required this.title,
    required this.dueDate,
    this.priority = TodoPriority.medium,
    this.completed = false,
    this.note = '',
    this.createdAt,
    this.recurrence = TodoRecurrenceType.none,
    this.intervalValue = 2,
    this.intervalUnit = IntervalUnit.days,
    this.subtasks = const [],
    this.completedSubtasks = const [],
    this.reminderHour,
    this.reminderMinute,
    this.category = '',
  });

  final String id;
  final String title;
  final DateTime dueDate;
  final TodoPriority priority;
  final bool completed;
  final String note;
  final DateTime? createdAt;
  final TodoRecurrenceType recurrence;
  final int intervalValue;
  final IntervalUnit intervalUnit;
  final List<String> subtasks;
  final List<int> completedSubtasks;
  final int? reminderHour;
  final int? reminderMinute;
  final String category;

  bool get hasReminder => reminderHour != null && reminderMinute != null;

  DateTime? nextOccurrenceAfter(DateTime from) {
    final base = dateOnly(from);
    return switch (recurrence) {
      TodoRecurrenceType.none => null,
      TodoRecurrenceType.daily => base.add(const Duration(days: 1)),
      TodoRecurrenceType.weekly => base.add(const Duration(days: 7)),
      TodoRecurrenceType.monthly => addInterval(base, 1, IntervalUnit.months),
      TodoRecurrenceType.interval =>
        addInterval(base, intervalValue, intervalUnit),
    };
  }

  TodoTask copyWith({
    String? id,
    String? title,
    DateTime? dueDate,
    TodoPriority? priority,
    bool? completed,
    String? note,
    TodoRecurrenceType? recurrence,
    int? intervalValue,
    IntervalUnit? intervalUnit,
    List<String>? subtasks,
    List<int>? completedSubtasks,
    int? reminderHour,
    int? reminderMinute,
    bool clearReminder = false,
    String? category,
  }) {
    return TodoTask(
      id: id ?? this.id,
      title: title ?? this.title,
      dueDate: dueDate ?? this.dueDate,
      priority: priority ?? this.priority,
      completed: completed ?? this.completed,
      note: note ?? this.note,
      createdAt: createdAt,
      recurrence: recurrence ?? this.recurrence,
      intervalValue: intervalValue ?? this.intervalValue,
      intervalUnit: intervalUnit ?? this.intervalUnit,
      subtasks: subtasks ?? this.subtasks,
      completedSubtasks: completedSubtasks ?? this.completedSubtasks,
      reminderHour: clearReminder ? null : (reminderHour ?? this.reminderHour),
      reminderMinute:
          clearReminder ? null : (reminderMinute ?? this.reminderMinute),
      category: category ?? this.category,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'dueDate': formatDateKey(dueDate),
        'priority': priority.name,
        'completed': completed,
        'note': note,
        'recurrence': recurrence.name,
        'intervalValue': intervalValue,
        'intervalUnit': intervalUnit.name,
        'subtasks': subtasks,
        'completedSubtasks': completedSubtasks,
        'reminderHour': reminderHour,
        'reminderMinute': reminderMinute,
        'category': category,
      };

  factory TodoTask.fromJson(Map<String, dynamic> json) {
    final subRaw = json['subtasks'];
    final doneSubRaw = json['completedSubtasks'];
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
      recurrence: TodoRecurrenceType.values.firstWhere(
        (e) => e.name == json['recurrence'],
        orElse: () => TodoRecurrenceType.none,
      ),
      intervalValue: ((json['intervalValue'] as num?)?.toInt() ?? 2).clamp(1, 365),
      intervalUnit: IntervalUnit.values.firstWhere(
        (e) => e.name == json['intervalUnit'],
        orElse: () => IntervalUnit.days,
      ),
      subtasks: subRaw is List
          ? subRaw.map((e) => e.toString()).where((s) => s.isNotEmpty).toList()
          : const [],
      completedSubtasks: doneSubRaw is List
          ? doneSubRaw.map((e) => (e as num).toInt()).toList()
          : const [],
      reminderHour: (json['reminderHour'] as num?)?.toInt(),
      reminderMinute: (json['reminderMinute'] as num?)?.toInt(),
      category: json['category'] as String? ?? '',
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

/// Recently deleted habit or todo stored in Trash for up to 30 days.
class TrashItem {
  const TrashItem({
    required this.id,
    required this.kind,
    required this.title,
    required this.deletedAt,
    required this.payload,
    this.logs = const {},
    this.notes = const {},
    this.subtaskLogs = const {},
    this.slipTriggers = const {},
  });

  final String id;
  /// `'habit'` or `'todo'`.
  final String kind;
  final String title;
  final DateTime deletedAt;
  final Map<String, dynamic> payload;
  final Map<String, int> logs;
  final Map<String, String> notes;
  final Map<String, List<int>> subtaskLogs;
  final Map<String, String> slipTriggers;

  int daysRemaining(DateTime now) {
    final elapsed = now.difference(deletedAt).inDays;
    return (30 - elapsed).clamp(0, 30);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind,
        'title': title,
        'deletedAt': deletedAt.toIso8601String(),
        'payload': payload,
        'logs': logs,
        'notes': notes,
        'subtaskLogs': subtaskLogs,
        'slipTriggers': slipTriggers,
      };

  factory TrashItem.fromJson(Map<String, dynamic> json) {
    final logsRaw = json['logs'];
    final notesRaw = json['notes'];
    final subRaw = json['subtaskLogs'];
    final trigRaw = json['slipTriggers'];
    return TrashItem(
      id: json['id'] as String? ?? 'tr_${DateTime.now().microsecondsSinceEpoch}',
      kind: json['kind'] as String? ?? 'habit',
      title: json['title'] as String? ?? '',
      deletedAt: json['deletedAt'] is String
          ? (DateTime.tryParse(json['deletedAt'] as String) ?? DateTime.now())
          : DateTime.now(),
      payload: json['payload'] is Map
          ? Map<String, dynamic>.from(json['payload'] as Map)
          : const {},
      logs: logsRaw is Map
          ? logsRaw.map((k, v) => MapEntry(k.toString(), (v as num).toInt()))
          : const {},
      notes: notesRaw is Map
          ? notesRaw.map((k, v) => MapEntry(k.toString(), v.toString()))
          : const {},
      subtaskLogs: subRaw is Map
          ? subRaw.map((k, v) => MapEntry(
                k.toString(),
                v is List
                    ? v.map((e) => (e as num).toInt()).toList()
                    : const <int>[],
              ))
          : const {},
      slipTriggers: trigRaw is Map
          ? trigRaw.map((k, v) => MapEntry(k.toString(), v.toString()))
          : const {},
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
    this.habitScore = 0,
    this.bestWeekday,
    this.weakestWeekday,
    this.nextDueDate,
    this.overdueDays = 0,
  });

  final int daysSinceStarted;
  final int currentStreak;
  final int bestStreak;
  final int totalCompletions;
  final int skippedDays;

  /// Value in range [0.0, 1.0].
  final double completionRate;

  /// Exponentially weighted habit strength score (0..100).
  final int habitScore;

  /// ISO weekday (1..7) with highest completion ratio.
  final int? bestWeekday;

  /// ISO weekday (1..7) with lowest completion ratio.
  final int? weakestWeekday;

  /// Next scheduled due date (for interval habits).
  final DateTime? nextDueDate;

  /// Days overdue (for interval habits using adaptive/lastCompleted anchor).
  final int overdueDays;
}

/// Day completion status for calendars and week strips.
enum DayStatus { none, skipped, partial, full }

/// A single step inside a multi-dhikr sequence (e.g. SubhanAllah × 33).
class DhikrStep {
  const DhikrStep({
    required this.text,
    required this.target,
  });

  final String text;
  final int target;

  Map<String, dynamic> toJson() => {
        'text': text,
        'target': target,
      };

  factory DhikrStep.fromJson(Map<String, dynamic> json) => DhikrStep(
        text: json['text'] as String? ?? '',
        target: ((json['target'] as num?)?.toInt() ?? 1).clamp(1, 100000),
      );
}

/// Reminder anchored relative to one of the 5 daily prayers (negative = before, positive = after).
class PrayerReminderRule {
  const PrayerReminderRule({
    required this.prayer,
    this.offsetMinutes = 0,
  });

  final PrayerKey prayer;
  final int offsetMinutes;

  String label(bool isAr) {
    final p = prayer.label(isAr);
    if (offsetMinutes == 0) {
      return isAr ? 'عند أذان $p' : 'At $p';
    }
    final abs = offsetMinutes.abs();
    if (offsetMinutes < 0) {
      return isAr ? 'قبل $p بـ $abs د' : '${abs}m before $p';
    }
    return isAr ? 'بعد $p بـ $abs د' : '${abs}m after $p';
  }

  Map<String, dynamic> toJson() => {
        'prayer': prayer.name,
        'offsetMinutes': offsetMinutes,
      };

  factory PrayerReminderRule.fromJson(Map<String, dynamic> json) =>
      PrayerReminderRule(
        prayer: PrayerKey.values.firstWhere(
          (k) => k.name == json['prayer'],
          orElse: () => PrayerKey.fajr,
        ),
        offsetMinutes: ((json['offsetMinutes'] as num?)?.toInt() ?? 0).clamp(-180, 180),
      );
}

/// Quran Khatmah progress tracker (standard 604-page Madani Mushaf).
class KhatmahPlan {
  const KhatmahPlan({
    this.enabled = false,
    this.currentPage = 0,
    this.targetDays = 30,
    this.startDate,
    this.completedKhatmahs = 0,
  });

  final bool enabled;
  final int currentPage;
  final int targetDays;
  final DateTime? startDate;
  final int completedKhatmahs;

  int get remainingPages => (604 - currentPage).clamp(0, 604);

  int get dailyGoalPages {
    final d = targetDays < 1 ? 1 : targetDays;
    return (604 / d).ceil().clamp(1, 604);
  }

  DateTime estimatedFinishDate(DateTime today) {
    if (remainingPages <= 0) return dateOnly(today);
    final daysLeft = (remainingPages / dailyGoalPages).ceil();
    return dateOnly(today).add(Duration(days: daysLeft));
  }

  KhatmahPlan copyWith({
    bool? enabled,
    int? currentPage,
    int? targetDays,
    DateTime? startDate,
    int? completedKhatmahs,
  }) =>
      KhatmahPlan(
        enabled: enabled ?? this.enabled,
        currentPage: currentPage ?? this.currentPage,
        targetDays: targetDays ?? this.targetDays,
        startDate: startDate ?? this.startDate,
        completedKhatmahs: completedKhatmahs ?? this.completedKhatmahs,
      );

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'currentPage': currentPage,
        'targetDays': targetDays,
        'startDate': startDate != null ? formatDateKey(startDate!) : null,
        'completedKhatmahs': completedKhatmahs,
      };

  factory KhatmahPlan.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const KhatmahPlan();
    return KhatmahPlan(
      enabled: json['enabled'] as bool? ?? false,
      currentPage: ((json['currentPage'] as num?)?.toInt() ?? 0).clamp(0, 604),
      targetDays: ((json['targetDays'] as num?)?.toInt() ?? 30).clamp(1, 365),
      startDate: json['startDate'] is String
          ? parseDateKey(json['startDate'] as String)
          : null,
      completedKhatmahs: ((json['completedKhatmahs'] as num?)?.toInt() ?? 0).clamp(0, 10000),
    );
  }
}

enum HapticStrength { light, medium, heavy }

enum TickSoundStyle { off, softBead, system }

/// Weekly or 30-day habit challenge with daily check-in tracking.
class ChallengeItem {
  const ChallengeItem({
    required this.id,
    required this.title,
    required this.targetDays,
    required this.startDateIso,
    this.completedDates = const [],
    this.iconKey = 'star',
    this.colorValue = 0xFF00C9A7,
  });

  final String id;
  final String title;
  final int targetDays;
  final String startDateIso;
  final List<String> completedDates;
  final String iconKey;
  final int colorValue;

  int get completedCount => completedDates.length;
  bool get isCompleted => completedCount >= targetDays;
  double get progressRatio =>
      targetDays <= 0 ? 0.0 : (completedCount / targetDays).clamp(0.0, 1.0);

  bool isDoneOn(DateTime date) => completedDates.contains(formatDateKey(date));

  ChallengeItem copyWith({
    String? title,
    int? targetDays,
    String? startDateIso,
    List<String>? completedDates,
    String? iconKey,
    int? colorValue,
  }) {
    return ChallengeItem(
      id: id,
      title: title ?? this.title,
      targetDays: targetDays ?? this.targetDays,
      startDateIso: startDateIso ?? this.startDateIso,
      completedDates: completedDates ?? this.completedDates,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'targetDays': targetDays,
        'startDateIso': startDateIso,
        'completedDates': completedDates,
        'iconKey': iconKey,
        'colorValue': colorValue,
      };

  factory ChallengeItem.fromJson(Map<String, dynamic> json) {
    final rawDates = json['completedDates'];
    return ChallengeItem(
      id: json['id'] as String? ?? 'c_${DateTime.now().microsecondsSinceEpoch}',
      title: json['title'] as String? ?? '',
      targetDays: ((json['targetDays'] as num?)?.toInt() ?? 7).clamp(1, 365),
      startDateIso:
          json['startDateIso'] as String? ?? formatDateKey(DateTime.now()),
      completedDates: rawDates is List
          ? rawDates.map((e) => e.toString()).toList()
          : const [],
      iconKey: json['iconKey'] as String? ?? 'star',
      colorValue: (json['colorValue'] as num?)?.toInt() ?? 0xFF00C9A7,
    );
  }
}
