import 'dart:convert';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/do7a_sync_service.dart';
import '../data/home_widget_service.dart';
import '../data/notification_service.dart';
import '../models/habit.dart';
import '../theme/app_theme.dart';

class AppState extends ChangeNotifier {
  static const String _storageKey = 'habit360_personal_state_v1';
  static const String _autoBackupKey = 'habit360_auto_backup_v1';
  static const String _autoBackupDateKey = 'habit360_auto_backup_date_v1';

  final List<Habit> _habits = [];

  /// habitId -> { 'YYYY-MM-DD': count }
  /// Special values: kSkippedLogValue (-2) = skipped/freeze, kSlippedLogValue (-1) = slipped (quit habits).
  final Map<String, Map<String, int>> _logs = {};

  /// habitId -> { 'YYYY-MM-DD': 'note text' }
  final Map<String, Map<String, String>> _notes = {};

  /// habitId -> { 'YYYY-MM-DD': [0, 2, ...] } completed subtask indices
  final Map<String, Map<String, List<int>>> _subtaskLogs = {};

  final List<TodoTask> _todos = [];
  final List<FocusSession> _focusSessions = [];

  AppThemeMode _themeMode = AppThemeMode.darkBlue;
  int? _customAccentValue;
  bool _starryNightEnabled = true;
  bool _showDailyQuote = true;
  bool _showFocusCard = true;
  bool _showTodosCard = true;
  int _firstDayOfWeek = DateTime.saturday;
  Locale _locale = const Locale('ar');
  bool _morningSummaryEnabled = false;
  int _morningHour = 8;
  int _morningMinute = 0;
  bool _eveningSummaryEnabled = false;
  int _eveningHour = 21;
  int _eveningMinute = 0;
  String? _pinCode;
  bool _biometricsEnabled = false;
  bool _autoLockOnBackground = true;
  bool _freezeQuotaEnabled = false;
  int _monthlyFreezeLimit = 3;
  String? _lastAutoBackupIso;

  // Do7a Hub One-Way Summary Push
  String? _do7aSafFolderName;
  bool _do7aCloudEnabled = false;
  bool _do7aUseAppDataFolder = false;
  String _do7aDriveToken = '';
  String? _do7aLastHash;
  String? _do7aLastSyncIso;
  String _do7aLastStatus = '';

  DateTime _selectedDate = dateOnly(DateTime.now());
  TimeOfDayGroup? _selectedTimeFilter;
  bool _loaded = false;

  // --- Getters ---
  List<Habit> get habits => List.unmodifiable(_habits);
  List<Habit> get activeHabits =>
      _habits.where((h) => !h.archived).toList()
        ..sort((a, b) => a.order.compareTo(b.order));
  List<Habit> get archivedHabits =>
      _habits.where((h) => h.archived).toList()
        ..sort((a, b) => a.order.compareTo(b.order));

  List<TodoTask> get todos => List.unmodifiable(_todos);
  List<TodoTask> get pendingTodos =>
      _todos.where((t) => !t.completed).toList()
        ..sort((a, b) => b.priority.index.compareTo(a.priority.index));
  List<TodoTask> get completedTodos =>
      _todos.where((t) => t.completed).toList();

  List<FocusSession> get focusSessions =>
      List.unmodifiable(_focusSessions.reversed);

  AppThemeMode get themeMode => _themeMode;
  int? get customAccentValue => _customAccentValue;
  bool get starryNightEnabled => _starryNightEnabled;
  bool get showDailyQuote => _showDailyQuote;
  bool get showFocusCard => _showFocusCard;
  bool get showTodosCard => _showTodosCard;
  int get firstDayOfWeek => _firstDayOfWeek;
  Locale get locale => _locale;
  bool get isAr => _locale.languageCode == 'ar';
  bool get morningSummaryEnabled => _morningSummaryEnabled;
  int get morningHour => _morningHour;
  int get morningMinute => _morningMinute;
  bool get eveningSummaryEnabled => _eveningSummaryEnabled;
  int get eveningHour => _eveningHour;
  int get eveningMinute => _eveningMinute;
  String? get pinCode => _pinCode;
  bool get hasPinLock => _pinCode != null && _pinCode!.length == 4;
  bool get biometricsEnabled => _biometricsEnabled;
  bool get autoLockOnBackground => _autoLockOnBackground;
  bool get freezeQuotaEnabled => _freezeQuotaEnabled;
  int get monthlyFreezeLimit => _monthlyFreezeLimit;
  String? get lastAutoBackupIso => _lastAutoBackupIso;
  String? get do7aSafFolderName => _do7aSafFolderName;
  bool get do7aCloudEnabled => _do7aCloudEnabled;
  bool get do7aUseAppDataFolder => _do7aUseAppDataFolder;
  String get do7aDriveToken => _do7aDriveToken;
  String? get do7aLastHash => _do7aLastHash;
  String? get do7aLastSyncIso => _do7aLastSyncIso;
  String get do7aLastStatus => _do7aLastStatus;
  DateTime get selectedDate => _selectedDate;
  TimeOfDayGroup? get selectedTimeFilter => _selectedTimeFilter;
  bool get isLoaded => _loaded;

  Future<void> load() async {
    await NotificationService.instance.init();
    NotificationService.instance.setActionHandler((habitId, actionId) async {
      final matches = _habits.where((h) => h.id == habitId);
      if (matches.isEmpty) return;
      final habit = matches.first;
      final today = dateOnly(DateTime.now());
      if (actionId == NotificationService.actionDone) {
        await markHabitDone(habit, today);
      } else if (actionId == NotificationService.actionSkip) {
        await toggleSkipHabit(habit, today);
      }
    });

    final prefs = await SharedPreferences.getInstance();
    _lastAutoBackupIso = prefs.getString(_autoBackupDateKey);
    final raw = prefs.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        _applyJsonMap(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {}
    }

    await _maybeAutoBackup(prefs);
    _syncHomeWidget();
    refreshDo7aFolderName();
    _loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(_toJsonMap()));
    _syncHomeWidget();
  }

  Future<void> _maybeAutoBackup(SharedPreferences prefs) async {
    final last = _lastAutoBackupIso != null
        ? DateTime.tryParse(_lastAutoBackupIso!)
        : null;
    if (last == null || DateTime.now().difference(last).inDays >= 7) {
      await performAutoBackup(prefs: prefs);
    }
  }

  Future<void> performAutoBackup({SharedPreferences? prefs}) async {
    final p = prefs ?? await SharedPreferences.getInstance();
    final nowIso = DateTime.now().toIso8601String();
    await p.setString(_autoBackupKey, exportBackupJson());
    await p.setString(_autoBackupDateKey, nowIso);
    _lastAutoBackupIso = nowIso;
    notifyListeners();
  }

  Future<bool> restoreAutoBackup() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_autoBackupKey);
    if (raw == null || raw.isEmpty) return false;
    return importBackupJson(raw);
  }

  Future<void> _syncHomeWidget() async {
    final today = dateOnly(DateTime.now());
    final todayHabits = habitsForDate(today);
    final done = todayHabits.where((h) => isCompletedOnDate(h, today)).length;
    final pendingTitles = todayHabits
        .where((h) =>
            !isCompletedOnDate(h, today) && !isSkippedOnDate(h, today))
        .map((h) => '• ${h.title}')
        .toList();
    await HomeWidgetService.updateWidget(
      title: isAr ? 'عاداتي اليوم' : "Today's Habits",
      subtitle: isAr
          ? '$done من ${todayHabits.length} مكتملة'
          : '$done of ${todayHabits.length} completed',
      doneCount: done,
      totalCount: todayHabits.length,
      pendingLines: pendingTitles,
    );
  }

  Map<String, dynamic> _toJsonMap() => {
        'version': 3,
        'exportedAt': DateTime.now().toIso8601String(),
        'settings': {
          'themeMode': _themeMode.name,
          'customAccentValue': _customAccentValue,
          'starryNightEnabled': _starryNightEnabled,
          'showDailyQuote': _showDailyQuote,
          'showFocusCard': _showFocusCard,
          'showTodosCard': _showTodosCard,
          'firstDayOfWeek': _firstDayOfWeek,
          'locale': _locale.languageCode,
          'morningSummaryEnabled': _morningSummaryEnabled,
          'morningHour': _morningHour,
          'morningMinute': _morningMinute,
          'eveningSummaryEnabled': _eveningSummaryEnabled,
          'eveningHour': _eveningHour,
          'eveningMinute': _eveningMinute,
          'pinCode': _pinCode,
          'biometricsEnabled': _biometricsEnabled,
          'autoLockOnBackground': _autoLockOnBackground,
          'freezeQuotaEnabled': _freezeQuotaEnabled,
          'monthlyFreezeLimit': _monthlyFreezeLimit,
          'do7aCloudEnabled': _do7aCloudEnabled,
          'do7aUseAppDataFolder': _do7aUseAppDataFolder,
          'do7aDriveToken': _do7aDriveToken,
          'do7aLastHash': _do7aLastHash,
          'do7aLastSyncIso': _do7aLastSyncIso,
          'do7aLastStatus': _do7aLastStatus,
        },
        'habits': _habits.map((h) => h.toJson()).toList(),
        'logs': _logs,
        'notes': _notes,
        'subtaskLogs': _subtaskLogs,
        'todos': _todos.map((t) => t.toJson()).toList(),
        'focusSessions': _focusSessions.map((f) => f.toJson()).toList(),
      };

  void _applyJsonMap(Map<String, dynamic> map) {
    final settings = map['settings'] as Map<String, dynamic>?;
    if (settings != null) {
      _themeMode = AppThemeMode.values.firstWhere(
        (m) => m.name == settings['themeMode'],
        orElse: () => AppThemeMode.darkBlue,
      );
      _customAccentValue = (settings['customAccentValue'] as num?)?.toInt();
      _starryNightEnabled = settings['starryNightEnabled'] as bool? ?? true;
      _showDailyQuote = settings['showDailyQuote'] as bool? ?? true;
      _showFocusCard = settings['showFocusCard'] as bool? ?? true;
      _showTodosCard = settings['showTodosCard'] as bool? ?? true;
      _firstDayOfWeek =
          (settings['firstDayOfWeek'] as num?)?.toInt() ?? DateTime.saturday;
      final lang = settings['locale'] as String? ?? 'ar';
      _locale = Locale(lang == 'en' ? 'en' : 'ar');
      _morningSummaryEnabled =
          settings['morningSummaryEnabled'] as bool? ?? false;
      _morningHour = (settings['morningHour'] as num?)?.toInt() ?? 8;
      _morningMinute = (settings['morningMinute'] as num?)?.toInt() ?? 0;
      _eveningSummaryEnabled =
          settings['eveningSummaryEnabled'] as bool? ?? false;
      _eveningHour = (settings['eveningHour'] as num?)?.toInt() ?? 21;
      _eveningMinute = (settings['eveningMinute'] as num?)?.toInt() ?? 0;
      final pin = settings['pinCode'];
      _pinCode = (pin is String && pin.length == 4) ? pin : null;
      _biometricsEnabled = settings['biometricsEnabled'] as bool? ?? false;
      _autoLockOnBackground = settings['autoLockOnBackground'] as bool? ?? true;
      _freezeQuotaEnabled = settings['freezeQuotaEnabled'] as bool? ?? false;
      _monthlyFreezeLimit =
          (settings['monthlyFreezeLimit'] as num?)?.toInt() ?? 3;
      _do7aCloudEnabled = settings['do7aCloudEnabled'] as bool? ?? false;
      _do7aUseAppDataFolder =
          settings['do7aUseAppDataFolder'] as bool? ?? false;
      _do7aDriveToken = settings['do7aDriveToken'] as String? ?? '';
      _do7aLastHash = settings['do7aLastHash'] as String?;
      _do7aLastSyncIso = settings['do7aLastSyncIso'] as String?;
      _do7aLastStatus = settings['do7aLastStatus'] as String? ?? '';
    }

    _habits.clear();
    final habitsList = map['habits'] as List<dynamic>? ?? [];
    for (final item in habitsList) {
      if (item is Map<String, dynamic>) {
        _habits.add(Habit.fromJson(item));
      }
    }

    _logs.clear();
    final logsMap = map['logs'] as Map<String, dynamic>? ?? {};
    for (final entry in logsMap.entries) {
      if (entry.value is Map) {
        final inner = <String, int>{};
        for (final dayEntry in (entry.value as Map).entries) {
          inner[dayEntry.key.toString()] = (dayEntry.value as num).toInt();
        }
        _logs[entry.key] = inner;
      }
    }

    _notes.clear();
    final notesMap = map['notes'] as Map<String, dynamic>? ?? {};
    for (final entry in notesMap.entries) {
      if (entry.value is Map) {
        final inner = <String, String>{};
        for (final dayEntry in (entry.value as Map).entries) {
          inner[dayEntry.key.toString()] = dayEntry.value.toString();
        }
        _notes[entry.key] = inner;
      }
    }

    _subtaskLogs.clear();
    final subMap = map['subtaskLogs'] as Map<String, dynamic>? ?? {};
    for (final entry in subMap.entries) {
      if (entry.value is Map) {
        final inner = <String, List<int>>{};
        for (final dayEntry in (entry.value as Map).entries) {
          if (dayEntry.value is List) {
            inner[dayEntry.key.toString()] = (dayEntry.value as List)
                .map((e) => (e as num).toInt())
                .toList();
          }
        }
        _subtaskLogs[entry.key] = inner;
      }
    }

    _todos.clear();
    final todosList = map['todos'] as List<dynamic>? ?? [];
    for (final item in todosList) {
      if (item is Map<String, dynamic>) {
        _todos.add(TodoTask.fromJson(item));
      }
    }

    _focusSessions.clear();
    final focusList = map['focusSessions'] as List<dynamic>? ?? [];
    for (final item in focusList) {
      if (item is Map<String, dynamic>) {
        _focusSessions.add(FocusSession.fromJson(item));
      }
    }
  }

  String exportBackupJson() {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(_toJsonMap());
  }

  String exportCsvReport(DateTime month) {
    final buf = StringBuffer();
    buf.writeln(
      'Habit,Type,Schedule,Current Streak,Best Streak,Total Done,Skipped (Freeze),Completion %',
    );
    for (final h in _habits) {
      final st = statsForHabit(h);
      final pct = (st.completionRate * 100).round();
      final safeTitle = h.title.replaceAll(',', ' ');
      buf.writeln(
        '$safeTitle,${h.goalKind.name},${h.scheduleType.name},${st.currentStreak},${st.bestStreak},${st.totalCompletions},${st.skippedDays},$pct%',
      );
    }
    return buf.toString();
  }

  Future<bool> importBackupJson(String rawJson) async {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) return false;
      if (decoded['habits'] is! List) return false;
      _applyJsonMap(decoded);
      await _persist();
      for (final h in _habits) {
        await NotificationService.instance.scheduleHabitReminder(h, isAr: isAr);
      }
      await _syncSummaryNotifications();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _syncSummaryNotifications() async {
    await NotificationService.instance.scheduleDailySummaries(
      morningEnabled: _morningSummaryEnabled,
      morningHour: _morningHour,
      morningMinute: _morningMinute,
      eveningEnabled: _eveningSummaryEnabled,
      eveningHour: _eveningHour,
      eveningMinute: _eveningMinute,
      isAr: isAr,
    );
  }

  // --- Settings mutations ---

  Future<void> setThemeMode(AppThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await _persist();
  }

  Future<void> setCustomAccentValue(int? colorValue) async {
    _customAccentValue = colorValue;
    notifyListeners();
    await _persist();
  }

  Future<void> setStarryNightEnabled(bool value) async {
    _starryNightEnabled = value;
    notifyListeners();
    await _persist();
  }

  Future<void> setShowDailyQuote(bool value) async {
    _showDailyQuote = value;
    notifyListeners();
    await _persist();
  }

  Future<void> setShowFocusCard(bool value) async {
    _showFocusCard = value;
    notifyListeners();
    await _persist();
  }

  Future<void> setShowTodosCard(bool value) async {
    _showTodosCard = value;
    notifyListeners();
    await _persist();
  }

  Future<void> setFirstDayOfWeek(int weekday) async {
    _firstDayOfWeek = weekday;
    notifyListeners();
    await _persist();
  }

  Future<void> setLocale(Locale locale) async {
    _locale = locale;
    notifyListeners();
    await _persist();
  }

  Future<void> toggleLanguage() async {
    await setLocale(isAr ? const Locale('en') : const Locale('ar'));
  }

  Future<void> setMorningSummary(bool value) async {
    _morningSummaryEnabled = value;
    notifyListeners();
    await _persist();
    await _syncSummaryNotifications();
  }

  Future<void> setMorningTime(int hour, int minute) async {
    _morningHour = hour;
    _morningMinute = minute;
    notifyListeners();
    await _persist();
    await _syncSummaryNotifications();
  }

  Future<void> setEveningSummary(bool value) async {
    _eveningSummaryEnabled = value;
    notifyListeners();
    await _persist();
    await _syncSummaryNotifications();
  }

  Future<void> setEveningTime(int hour, int minute) async {
    _eveningHour = hour;
    _eveningMinute = minute;
    notifyListeners();
    await _persist();
    await _syncSummaryNotifications();
  }

  Future<void> setPinCode(String? pin) async {
    _pinCode = (pin != null && pin.length == 4) ? pin : null;
    if (_pinCode == null) _biometricsEnabled = false;
    notifyListeners();
    await _persist();
  }

  Future<void> setBiometricsEnabled(bool value) async {
    _biometricsEnabled = value;
    notifyListeners();
    await _persist();
  }

  Future<void> setAutoLockOnBackground(bool value) async {
    _autoLockOnBackground = value;
    notifyListeners();
    await _persist();
  }

  Future<void> setFreezeQuotaEnabled(bool value) async {
    _freezeQuotaEnabled = value;
    notifyListeners();
    await _persist();
  }

  Future<void> setMonthlyFreezeLimit(int limit) async {
    _monthlyFreezeLimit = limit.clamp(1, 15);
    notifyListeners();
    await _persist();
  }

  // --- Navigation / Filters ---

  void selectDate(DateTime date) {
    _selectedDate = dateOnly(date);
    notifyListeners();
  }

  void setTimeFilter(TimeOfDayGroup? group) {
    _selectedTimeFilter = group;
    notifyListeners();
  }

  // --- Habit CRUD & Reorder ---

  Future<void> addHabit(Habit habit) async {
    final ordered = habit.copyWith(order: _habits.length);
    _habits.add(ordered);
    notifyListeners();
    await _persist();
    await NotificationService.instance.scheduleHabitReminder(ordered, isAr: isAr);
  }

  Future<void> updateHabit(Habit updated) async {
    final idx = _habits.indexWhere((h) => h.id == updated.id);
    if (idx == -1) return;
    _habits[idx] = updated;
    notifyListeners();
    await _persist();
    await NotificationService.instance.scheduleHabitReminder(updated, isAr: isAr);
  }

  Future<void> reorderActiveHabits(int oldIndex, int newIndex) async {
    final list = activeHabits;
    if (newIndex > oldIndex) newIndex -= 1;
    final moved = list.removeAt(oldIndex);
    list.insert(newIndex, moved);
    for (var i = 0; i < list.length; i++) {
      final idx = _habits.indexWhere((h) => h.id == list[i].id);
      if (idx != -1) {
        _habits[idx] = _habits[idx].copyWith(order: i);
      }
    }
    notifyListeners();
    await _persist();
  }

  Future<void> toggleArchiveHabit(String habitId) async {
    final idx = _habits.indexWhere((h) => h.id == habitId);
    if (idx == -1) return;
    final toggled = _habits[idx].copyWith(archived: !_habits[idx].archived);
    _habits[idx] = toggled;
    notifyListeners();
    await _persist();
    await NotificationService.instance.scheduleHabitReminder(toggled, isAr: isAr);
  }

  Future<(Habit, Map<String, int>, Map<String, String>)?> deleteHabitWithUndo(
    String habitId,
  ) async {
    final idx = _habits.indexWhere((h) => h.id == habitId);
    if (idx == -1) return null;
    final removed = _habits.removeAt(idx);
    final removedLogs = Map<String, int>.from(_logs.remove(habitId) ?? {});
    final removedNotes = Map<String, String>.from(_notes.remove(habitId) ?? {});
    notifyListeners();
    await _persist();
    await NotificationService.instance.cancelHabitReminder(habitId);
    return (removed, removedLogs, removedNotes);
  }

  Future<void> restoreHabit(
    Habit habit,
    Map<String, int> logs,
    Map<String, String> notes,
  ) async {
    _habits.add(habit);
    if (logs.isNotEmpty) _logs[habit.id] = logs;
    if (notes.isNotEmpty) _notes[habit.id] = notes;
    notifyListeners();
    await _persist();
    await NotificationService.instance.scheduleHabitReminder(habit, isAr: isAr);
  }

  Future<void> deleteHabit(String habitId) async {
    await deleteHabitWithUndo(habitId);
  }

  // --- Sub-steps (Routine Checklist) ---

  bool isSubtaskDone(String habitId, DateTime date, int index) {
    final list = _subtaskLogs[habitId]?[formatDateKey(date)];
    return list != null && list.contains(index);
  }

  int completedSubtasksCount(Habit habit, DateTime date) {
    final list = _subtaskLogs[habit.id]?[formatDateKey(date)];
    if (list == null) return 0;
    return list.where((i) => i >= 0 && i < habit.subtasks.length).length;
  }

  Future<void> toggleSubtask(Habit habit, DateTime date, int index) async {
    final key = formatDateKey(date);
    final habitMap = _subtaskLogs.putIfAbsent(habit.id, () => {});
    final list = List<int>.from(habitMap[key] ?? []);
    if (list.contains(index)) {
      list.remove(index);
    } else {
      list.add(index);
    }
    habitMap[key] = list;
    // Auto-complete parent habit if all subtasks are checked off!
    if (habit.subtasks.isNotEmpty && list.length >= habit.subtasks.length) {
      await setRawLogValue(
        habit.id,
        date,
        habit.goalKind == HabitGoalKind.quit ? 1 : habit.dailyTargetCount,
      );
      return;
    }
    notifyListeners();
    await _persist();
  }

  // --- Logging, Skip/Freeze Quota & Daily Notes ---

  int rawLogForDate(String habitId, DateTime date) {
    return _logs[habitId]?[formatDateKey(date)] ?? 0;
  }

  int countForDate(String habitId, DateTime date) {
    final v = rawLogForDate(habitId, date);
    return v > 0 ? v : 0;
  }

  bool isSkippedOnDate(Habit habit, DateTime date) {
    return rawLogForDate(habit.id, date) == kSkippedLogValue;
  }

  int skipsUsedInMonth(DateTime monthDate) {
    final prefix =
        '${monthDate.year.toString().padLeft(4, '0')}-${monthDate.month.toString().padLeft(2, '0')}-';
    var count = 0;
    for (final map in _logs.values) {
      for (final e in map.entries) {
        if (e.key.startsWith(prefix) && e.value == kSkippedLogValue) {
          count++;
        }
      }
    }
    return count;
  }

  int freezesLeftInMonth(DateTime monthDate) {
    return (_monthlyFreezeLimit - skipsUsedInMonth(monthDate))
        .clamp(0, _monthlyFreezeLimit);
  }

  bool canSkipHabitOnDate(Habit habit, DateTime date) {
    if (!_freezeQuotaEnabled) return true;
    if (isSkippedOnDate(habit, date)) return true; // allow un-skipping
    return skipsUsedInMonth(date) < _monthlyFreezeLimit;
  }

  bool isCompletedOnDate(Habit habit, DateTime date) {
    final val = rawLogForDate(habit.id, date);
    if (val == kSkippedLogValue) return false;
    if (habit.goalKind == HabitGoalKind.quit) {
      return val >= 1;
    }
    return val >= habit.dailyTargetCount;
  }

  bool isSlippedOnDate(Habit habit, DateTime date) {
    if (habit.goalKind != HabitGoalKind.quit) return false;
    return rawLogForDate(habit.id, date) == kSlippedLogValue;
  }

  Future<void> setRawLogValue(String habitId, DateTime date, int value) async {
    final key = formatDateKey(date);
    final habitLogs = _logs.putIfAbsent(habitId, () => {});
    if (value == 0) {
      habitLogs.remove(key);
    } else {
      habitLogs[key] = value;
    }
    notifyListeners();
    await _persist();
  }

  /// Marks a habit as skipped (streak freeze) on [date], or clears skip.
  /// Returns `null` if blocked by monthly freeze quota.
  Future<int?> toggleSkipHabit(Habit habit, DateTime date) async {
    if (!canSkipHabitOnDate(habit, date)) return null;
    final prev = rawLogForDate(habit.id, date);
    final key = formatDateKey(date);
    final habitLogs = _logs.putIfAbsent(habit.id, () => {});
    if (prev == kSkippedLogValue) {
      habitLogs.remove(key);
    } else {
      habitLogs[key] = kSkippedLogValue;
    }
    notifyListeners();
    await _persist();
    return prev;
  }

  Future<int> markHabitDone(Habit habit, DateTime date) async {
    final prev = rawLogForDate(habit.id, date);
    final target =
        habit.goalKind == HabitGoalKind.quit ? 1 : habit.dailyTargetCount;
    await setRawLogValue(habit.id, date, target);
    return prev;
  }

  /// Adds [delta] to a habit's progress for [date], strictly clamped so it
  /// can never exceed `habit.dailyTargetCount`. Returns the previous raw value.
  Future<int> addHabitProgress(Habit habit, DateTime date, int delta) async {
    final prev = rawLogForDate(habit.id, date);
    final current = prev > 0 ? prev : 0;
    final next = (current + delta).clamp(0, habit.dailyTargetCount);
    await setRawLogValue(habit.id, date, next);
    return prev;
  }

  String noteForDate(String habitId, DateTime date) {
    return _notes[habitId]?[formatDateKey(date)] ?? '';
  }

  Future<void> setNoteForDate(
    String habitId,
    DateTime date,
    String text,
  ) async {
    final key = formatDateKey(date);
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      _notes[habitId]?.remove(key);
    } else {
      _notes.putIfAbsent(habitId, () => {})[key] = trimmed;
    }
    notifyListeners();
    await _persist();
  }

  int completionsInWeek(Habit habit, DateTime date) {
    final start = startOfWeek(date, firstDayOfWeek: _firstDayOfWeek);
    var total = 0;
    for (var i = 0; i < 7; i++) {
      final d = start.add(Duration(days: i));
      if (isCompletedOnDate(habit, d)) total++;
    }
    return total;
  }

  int completionsInMonth(Habit habit, DateTime date) {
    final daysInMonth = DateUtils.getDaysInMonth(date.year, date.month);
    var total = 0;
    for (var day = 1; day <= daysInMonth; day++) {
      if (isCompletedOnDate(habit, DateTime(date.year, date.month, day))) {
        total++;
      }
    }
    return total;
  }

  double progressRatioOnDate(Habit habit, DateTime date) {
    if (isSkippedOnDate(habit, date)) return 1.0;
    if (habit.goalKind == HabitGoalKind.quit) {
      return isCompletedOnDate(habit, date) ? 1.0 : 0.0;
    }
    return switch (habit.scheduleType) {
      HabitScheduleType.daily => habit.dailyTargetCount <= 1
          ? (isCompletedOnDate(habit, date) ? 1.0 : 0.0)
          : (countForDate(habit.id, date) / habit.dailyTargetCount)
              .clamp(0.0, 1.0),
      HabitScheduleType.weekly =>
        (completionsInWeek(habit, date) / math.max(1, habit.targetPerPeriod))
            .clamp(0.0, 1.0),
      HabitScheduleType.monthly =>
        (completionsInMonth(habit, date) / math.max(1, habit.targetPerPeriod))
            .clamp(0.0, 1.0),
    };
  }

  Future<int> toggleOrIncrementHabit(Habit habit, DateTime date) async {
    final key = formatDateKey(date);
    final habitLogs = _logs.putIfAbsent(habit.id, () => {});
    final prev = habitLogs[key] ?? 0;

    if (prev == kSkippedLogValue || prev == kSlippedLogValue) {
      habitLogs[key] = 1;
    } else if (habit.goalKind == HabitGoalKind.quit) {
      if (prev >= 1) {
        habitLogs.remove(key);
      } else {
        habitLogs[key] = 1;
      }
    } else if (habit.dailyTargetCount > 1) {
      if (prev >= habit.dailyTargetCount) {
        habitLogs.remove(key);
      } else {
        habitLogs[key] = prev + 1;
      }
    } else {
      if (prev >= 1) {
        habitLogs.remove(key);
      } else {
        habitLogs[key] = 1;
      }
    }

    notifyListeners();
    await _persist();
    return prev;
  }

  Future<void> toggleSlipHabit(Habit habit, DateTime date) async {
    if (habit.goalKind != HabitGoalKind.quit) return;
    final key = formatDateKey(date);
    final habitLogs = _logs.putIfAbsent(habit.id, () => {});
    if (habitLogs[key] == kSlippedLogValue) {
      habitLogs.remove(key);
    } else {
      habitLogs[key] = kSlippedLogValue;
    }
    notifyListeners();
    await _persist();
  }

  Future<void> toggleHabitDateDirect(Habit habit, DateTime date) async {
    final key = formatDateKey(date);
    final habitLogs = _logs.putIfAbsent(habit.id, () => {});
    if (isCompletedOnDate(habit, date)) {
      habitLogs.remove(key);
    } else {
      habitLogs[key] =
          habit.goalKind == HabitGoalKind.quit ? 1 : habit.dailyTargetCount;
    }
    notifyListeners();
    await _persist();
  }

  List<Habit> habitsForDate(DateTime date, {TimeOfDayGroup? timeFilter}) {
    return activeHabits.where((h) {
      if (timeFilter != null && h.timeOfDay != timeFilter) return false;
      final d = dateOnly(date);
      if (h.scheduleType == HabitScheduleType.daily) {
        return h.weekdays.contains(d.weekday);
      }
      return true;
    }).toList();
  }

  DayStatus dayStatus(DateTime date) {
    final d = dateOnly(date);
    final today = dateOnly(DateTime.now());
    if (d.isAfter(today)) return DayStatus.none;

    final scheduled = activeHabits.where((h) {
      if (d.isBefore(dateOnly(h.createdAt))) return false;
      if (h.scheduleType == HabitScheduleType.daily) {
        return h.weekdays.contains(d.weekday);
      }
      return false;
    }).toList();

    final anyDoneOnDay =
        activeHabits.where((h) => isCompletedOnDate(h, d)).length;
    final anySkippedOnDay =
        activeHabits.where((h) => isSkippedOnDate(h, d)).length;

    if (scheduled.isEmpty) {
      if (anyDoneOnDay > 0) return DayStatus.full;
      if (anySkippedOnDay > 0) return DayStatus.skipped;
      return DayStatus.none;
    }

    final doneScheduled =
        scheduled.where((h) => isCompletedOnDate(h, d)).length;
    final skippedScheduled =
        scheduled.where((h) => isSkippedOnDate(h, d)).length;

    if (doneScheduled == 0 && anyDoneOnDay == 0) {
      return skippedScheduled > 0 ? DayStatus.skipped : DayStatus.none;
    }
    if (doneScheduled + skippedScheduled >= scheduled.length) {
      return doneScheduled > 0 ? DayStatus.full : DayStatus.skipped;
    }
    return DayStatus.partial;
  }

  double dayCompletionIntensity(DateTime date) {
    final d = dateOnly(date);
    final scheduled = activeHabits.where((h) {
      if (d.isBefore(dateOnly(h.createdAt))) return false;
      if (h.scheduleType == HabitScheduleType.daily) {
        return h.weekdays.contains(d.weekday);
      }
      return false;
    }).toList();
    if (scheduled.isEmpty) return 0.0;
    final done = scheduled.where((h) => isCompletedOnDate(h, d)).length;
    final skipped = scheduled.where((h) => isSkippedOnDate(h, d)).length;
    final denom = scheduled.length - skipped;
    if (denom <= 0) return skipped > 0 ? 0.5 : 0.0;
    return (done / denom).clamp(0.0, 1.0);
  }

  double totalMoneySaved(Habit habit) {
    if (habit.goalKind != HabitGoalKind.quit || habit.dailySavedMoney <= 0) {
      return 0;
    }
    return statsForHabit(habit).totalCompletions * habit.dailySavedMoney;
  }

  int totalMinutesSaved(Habit habit) {
    if (habit.goalKind != HabitGoalKind.quit || habit.dailySavedMinutes <= 0) {
      return 0;
    }
    return statsForHabit(habit).totalCompletions * habit.dailySavedMinutes;
  }

  HabitStats statsForHabit(Habit habit) {
    final today = dateOnly(DateTime.now());
    final start = dateOnly(habit.createdAt).isAfter(today)
        ? today
        : dateOnly(habit.createdAt);
    final daysSinceStarted = today.difference(start).inDays + 1;

    final habitLogs = _logs[habit.id] ?? const {};
    var totalCompletions = 0;
    var skippedDays = 0;
    for (final entry in habitLogs.entries) {
      if (entry.value == kSkippedLogValue) {
        skippedDays++;
        continue;
      }
      final isDone = habit.goalKind == HabitGoalKind.quit
          ? entry.value >= 1
          : entry.value >= habit.dailyTargetCount;
      if (isDone) totalCompletions++;
    }

    var currentStreak = 0;
    var bestStreak = 0;

    if (habit.scheduleType == HabitScheduleType.daily) {
      var running = 0;
      for (var i = 0; i < daysSinceStarted; i++) {
        final d = start.add(Duration(days: i));
        if (!habit.weekdays.contains(d.weekday)) continue;
        if (isSkippedOnDate(habit, d)) continue;
        if (isCompletedOnDate(habit, d)) {
          running++;
          if (running > bestStreak) bestStreak = running;
        } else {
          running = 0;
        }
      }

      var cursor = today;
      if (habit.weekdays.contains(cursor.weekday) &&
          !isCompletedOnDate(habit, cursor) &&
          !isSkippedOnDate(habit, cursor)) {
        cursor = cursor.subtract(const Duration(days: 1));
      }
      while (!cursor.isBefore(start)) {
        if (!habit.weekdays.contains(cursor.weekday) ||
            isSkippedOnDate(habit, cursor)) {
          cursor = cursor.subtract(const Duration(days: 1));
          continue;
        }
        if (isCompletedOnDate(habit, cursor)) {
          currentStreak++;
          cursor = cursor.subtract(const Duration(days: 1));
        } else {
          break;
        }
      }
      if (currentStreak > bestStreak) bestStreak = currentStreak;
    } else {
      var running = 0;
      for (var i = 0; i < daysSinceStarted; i++) {
        final d = start.add(Duration(days: i));
        if (isSkippedOnDate(habit, d)) continue;
        if (isCompletedOnDate(habit, d)) {
          running++;
          if (running > bestStreak) bestStreak = running;
        } else {
          running = 0;
        }
      }
      var cursor = today;
      if (!isCompletedOnDate(habit, cursor) &&
          !isSkippedOnDate(habit, cursor)) {
        cursor = cursor.subtract(const Duration(days: 1));
      }
      while (!cursor.isBefore(start)) {
        if (isSkippedOnDate(habit, cursor)) {
          cursor = cursor.subtract(const Duration(days: 1));
          continue;
        }
        if (isCompletedOnDate(habit, cursor)) {
          currentStreak++;
          cursor = cursor.subtract(const Duration(days: 1));
        } else {
          break;
        }
      }
      if (currentStreak > bestStreak) bestStreak = currentStreak;
    }

    double rate;
    if (habit.scheduleType == HabitScheduleType.daily) {
      var scheduledCount = 0;
      for (var i = 0; i < daysSinceStarted; i++) {
        final d = start.add(Duration(days: i));
        if (habit.weekdays.contains(d.weekday) && !isSkippedOnDate(habit, d)) {
          scheduledCount++;
        }
      }
      rate = scheduledCount == 0
          ? 0.0
          : (totalCompletions / scheduledCount).clamp(0.0, 1.0);
    } else if (habit.scheduleType == HabitScheduleType.weekly) {
      final weeks = math.max(1, (daysSinceStarted / 7).ceil());
      rate = (totalCompletions / (weeks * math.max(1, habit.targetPerPeriod)))
          .clamp(0.0, 1.0);
    } else {
      final months = math.max(1, (daysSinceStarted / 30).ceil());
      rate = (totalCompletions / (months * math.max(1, habit.targetPerPeriod)))
          .clamp(0.0, 1.0);
    }

    return HabitStats(
      daysSinceStarted: daysSinceStarted,
      currentStreak: currentStreak,
      bestStreak: bestStreak,
      totalCompletions: totalCompletions,
      skippedDays: skippedDays,
      completionRate: rate,
    );
  }

  double get overallCompletionRate {
    final active = activeHabits;
    if (active.isEmpty) return 0;
    final sum = active.fold<double>(
      0,
      (acc, h) => acc + statsForHabit(h).completionRate,
    );
    return sum / active.length;
  }

  Habit? get topHabitForReview {
    final active = activeHabits;
    if (active.isEmpty) return null;
    active.sort((a, b) => statsForHabit(b)
        .completionRate
        .compareTo(statsForHabit(a).completionRate));
    return active.first;
  }

  Habit? get weakestHabitForReview {
    final active = activeHabits;
    if (active.length < 2) return null;
    active.sort((a, b) => statsForHabit(a)
        .completionRate
        .compareTo(statsForHabit(b).completionRate));
    return active.first;
  }

  int get bestOverallStreak {
    var best = 0;
    for (final h in _habits) {
      final s = statsForHabit(h).bestStreak;
      if (s > best) best = s;
    }
    return best;
  }

  int get totalCheckInsAllHabits {
    var total = 0;
    for (final h in _habits) {
      total += statsForHabit(h).totalCompletions;
    }
    return total;
  }

  double _weekRate(DateTime weekStart) {
    final today = dateOnly(DateTime.now());
    var total = 0.0;
    var days = 0;
    for (var i = 0; i < 7; i++) {
      final d = weekStart.add(Duration(days: i));
      if (d.isAfter(today)) continue;
      total += dayCompletionIntensity(d);
      days++;
    }
    if (days == 0) return 0.0;
    return (total / days).clamp(0.0, 1.0);
  }

  double get thisWeekCompletionRate =>
      _weekRate(startOfWeek(DateTime.now(), firstDayOfWeek: _firstDayOfWeek));

  double get lastWeekCompletionRate => _weekRate(
        startOfWeek(DateTime.now(), firstDayOfWeek: _firstDayOfWeek)
            .subtract(const Duration(days: 7)),
      );

  int perfectDaysInMonth(DateTime monthDate) {
    final days = DateUtils.getDaysInMonth(monthDate.year, monthDate.month);
    var count = 0;
    for (var day = 1; day <= days; day++) {
      if (dayStatus(DateTime(monthDate.year, monthDate.month, day)) ==
          DayStatus.full) {
        count++;
      }
    }
    return count;
  }

  // --- To-Do CRUD ---

  Future<void> addTodo(TodoTask task) async {
    _todos.insert(0, task);
    notifyListeners();
    await _persist();
  }

  Future<void> toggleTodo(String id) async {
    final idx = _todos.indexWhere((t) => t.id == id);
    if (idx == -1) return;
    _todos[idx] = _todos[idx].copyWith(completed: !_todos[idx].completed);
    notifyListeners();
    await _persist();
  }

  Future<void> deleteTodo(String id) async {
    _todos.removeWhere((t) => t.id == id);
    notifyListeners();
    await _persist();
  }

  Future<void> restoreTodo(TodoTask task) async {
    _todos.insert(0, task);
    notifyListeners();
    await _persist();
  }

  // --- Pomodoro Focus Sessions ---

  int get focusMinutesToday {
    final todayKey = formatDateKey(DateTime.now());
    return _focusSessions
        .where((f) => formatDateKey(f.completedAt) == todayKey)
        .fold(0, (acc, f) => acc + f.durationMinutes);
  }

  int get focusMinutesTotal =>
      _focusSessions.fold(0, (acc, f) => acc + f.durationMinutes);

  Future<void> logFocusSession(FocusSession session) async {
    _focusSessions.add(session);
    notifyListeners();
    await _persist();
  }

  // --- Do7a Hub One-Way Summary Push ---

  Do7aSummary buildDo7aSummary({DateTime? now}) {
    final ts = now ?? DateTime.now();
    final today = dateOnly(ts);
    final todayHabits = habitsForDate(today);
    final total = todayHabits.length;
    final done = todayHabits.where((h) => isCompletedOnDate(h, today)).length;
    final skipped = todayHabits.where((h) => isSkippedOnDate(h, today)).length;
    final denom = total - skipped;
    final pct = denom <= 0
        ? (skipped > 0 ? 100 : 0)
        : ((done / denom) * 100).round().clamp(0, 100);

    return Do7aSummary.build(
      date: formatDateKey(today),
      totalHabits: total,
      doneToday: done,
      skippedToday: skipped,
      completionPct: pct,
      bestStreak: bestOverallStreak,
      now: ts,
    );
  }

  Future<void> refreshDo7aFolderName() async {
    _do7aSafFolderName = await Do7aSyncService.getSafFolderName();
    notifyListeners();
  }

  Future<String?> pickDo7aSafFolder() async {
    final name = await Do7aSyncService.pickSafFolder();
    if (name != null) {
      _do7aSafFolderName = name;
      notifyListeners();
      await syncToDo7aHub(force: true);
    }
    return name;
  }

  Future<void> clearDo7aSafFolder() async {
    await Do7aSyncService.clearSafFolder();
    _do7aSafFolderName = null;
    notifyListeners();
  }

  Future<void> setDo7aCloudEnabled(bool value) async {
    _do7aCloudEnabled = value;
    notifyListeners();
    await _persist();
  }

  Future<void> setDo7aUseAppDataFolder(bool value) async {
    _do7aUseAppDataFolder = value;
    notifyListeners();
    await _persist();
  }

  Future<void> setDo7aDriveToken(String token) async {
    _do7aDriveToken = token.trim();
    notifyListeners();
    await _persist();
  }

  /// Smart hash-gated one-way summary push (0 KB written/uploaded when unchanged).
  Future<Do7aSyncResult> syncToDo7aHub({bool force = false}) async {
    final summary = buildDo7aSummary();
    if (!force && summary.hash == _do7aLastHash) {
      _do7aLastStatus = isAr
          ? 'بدون تغيير (0 KB — تم التخطي)'
          : 'Unchanged (0 KB — skipped)';
      notifyListeners();
      return Do7aSyncResult(
        status: Do7aSyncStatus.skippedUnchanged,
        hash: summary.hash,
      );
    }

    final jsonContent = summary.toPrettyJson();
    var localOk = false;
    var cloudQueued = false;

    if (_do7aSafFolderName != null && _do7aSafFolderName!.isNotEmpty) {
      localOk = await Do7aSyncService.writeLocalSummary(jsonContent);
    }

    if (_do7aCloudEnabled && _do7aDriveToken.isNotEmpty) {
      cloudQueued = await Do7aSyncService.enqueueCloudSync(
        jsonContent: jsonContent,
        hash: summary.hash,
        accessToken: _do7aDriveToken,
        useAppDataFolder: _do7aUseAppDataFolder,
      );
    }

    if (localOk || cloudQueued) {
      _do7aLastHash = summary.hash;
      _do7aLastSyncIso = summary.updatedAt;
      final parts = <String>[
        if (localOk) (isAr ? 'محلي SAF ✓' : 'Local SAF ✓'),
        if (cloudQueued) (isAr ? 'Drive بالخلفية ✓' : 'Drive queued ✓'),
      ];
      _do7aLastStatus = parts.join(' · ');
      notifyListeners();
      await _persist();
      return Do7aSyncResult(
        status: Do7aSyncStatus.synced,
        localWritten: localOk,
        cloudQueued: cloudQueued,
        hash: summary.hash,
      );
    }

    if (_do7aSafFolderName == null && !_do7aCloudEnabled) {
      _do7aLastStatus = isAr
          ? 'اختر مجلد Do7aHubSync أولاً'
          : 'Pick Do7aHubSync folder first';
      notifyListeners();
      return Do7aSyncResult(
        status: Do7aSyncStatus.missingFolder,
        hash: summary.hash,
      );
    }

    if (_do7aCloudEnabled && _do7aDriveToken.isEmpty && !localOk) {
      _do7aLastStatus = isAr
          ? 'أضف رمز Drive OAuth للرفع السحابي'
          : 'Add Drive OAuth token for cloud upload';
      notifyListeners();
      return Do7aSyncResult(
        status: Do7aSyncStatus.missingDriveToken,
        hash: summary.hash,
      );
    }

    _do7aLastStatus = isAr ? 'تعذّرت المزامنة' : 'Sync failed';
    notifyListeners();
    return Do7aSyncResult(
      status: Do7aSyncStatus.error,
      hash: summary.hash,
    );
  }
}
