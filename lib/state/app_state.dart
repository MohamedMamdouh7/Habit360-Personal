import 'dart:convert';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/backup_crypto.dart';
import '../data/device_controls.dart';
import '../data/do7a_sync_service.dart';
import '../data/drive_backup_service.dart';
import '../data/egypt_cities.dart';
import '../data/home_widget_service.dart';
import '../data/notification_service.dart';
import '../data/prayer_times.dart';
import '../data/weather_service.dart';
import '../models/habit.dart';
import '../theme/app_theme.dart';

class BackupPreview {
  const BackupPreview({
    required this.isEncrypted,
    this.exportedAt,
    this.habitCount = 0,
    this.todoCount = 0,
  });

  final bool isEncrypted;
  final String? exportedAt;
  final int habitCount;
  final int todoCount;
}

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

  /// habitId -> { 'YYYY-MM-DD': 'triggerKey' } for quit habit slips
  final Map<String, Map<String, String>> _slipTriggers = {};

  final List<TodoTask> _todos = [];
  final List<FocusSession> _focusSessions = [];
  final List<TrashItem> _trash = [];

  AppThemeMode _themeMode = AppThemeMode.darkBlue;
  int? _customAccentValue;
  bool _starryNightEnabled = false;
  bool _liveWeatherBgEnabled = true;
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
  bool _quietHoursEnabled = false;
  int _quietStartHour = 23;
  int _quietEndHour = 7;
  int _dayResetHour = 0;
  bool _vacationModeEnabled = false;
  String? _vacationStartIso;
  String? _vacationEndIso;
  bool _compactView = false;
  bool _hapticsEnabled = true;
  HapticStrength _hapticStrength = HapticStrength.medium;
  bool _soundEnabled = true;
  TickSoundStyle _tickSoundStyle = TickSoundStyle.softBead;
  bool _celebrationEnabled = true;
  String _cityId = 'cairo';
  bool _weatherEnabled = true;
  WeatherSnapshot? _cachedWeather;
  bool _weatherLoading = false;
  bool _volumeButtonCounting = false;
  bool _keepScreenOn = true;
  double _dhikrFontSize = 22.0;
  KhatmahPlan _khatmahPlan = const KhatmahPlan();
  final Map<String, int> _adhkarProgress = {};
  final List<ChallengeItem> _challenges = [];
  AppFontScale _fontScale = AppFontScale.medium;
  List<String> _visibleNavTabs = List<String>.from(kAllNavTabIds);
  final Set<String> _hiddenCategories = {};

  String? _pinCode;
  bool _biometricsEnabled = false;
  bool _autoLockOnBackground = true;
  bool _freezeQuotaEnabled = false;
  int _monthlyFreezeLimit = 3;
  String? _lastAutoBackupIso;

  // Full Google Drive Cloud Backup (appDataFolder)
  bool _driveBackupEnabled = false;
  String _driveBackupToken = '';
  String? _driveAccountEmail;
  String? _driveBackupLastIso;
  String? _driveBackupLastHash;
  String _driveBackupLastStatus = '';

  // Do7a Hub One-Way Summary Push
  String? _do7aSafFolderName;
  bool _do7aCloudEnabled = false;
  bool _do7aUseAppDataFolder = false;
  bool _do7aIncludeExtended = false;
  String _do7aDriveToken = '';
  String? _do7aLastHash;
  String? _do7aLastSyncIso;
  String _do7aLastStatus = '';

  DateTime _selectedDate = dateOnly(DateTime.now());
  TimeOfDayGroup? _selectedTimeFilter;
  String? _selectedCategoryFilter;
  bool _loaded = false;

  // --- Logical Day Helper ---
  /// Returns the logical calendar day honoring [dayResetHour] (0..6 AM).
  DateTime logicalToday([DateTime? now]) {
    final ts = now ?? DateTime.now();
    if (_dayResetHour > 0 && ts.hour < _dayResetHour) {
      return dateOnly(ts.subtract(const Duration(days: 1)));
    }
    return dateOnly(ts);
  }

  /// Haptic feedback wrapper honoring [hapticsEnabled] and [hapticStrength].
  void triggerHaptic({bool medium = false, bool heavy = false}) {
    if (!_hapticsEnabled) return;
    if (heavy) {
      HapticFeedback.heavyImpact();
      return;
    }
    if (medium) {
      switch (_hapticStrength) {
        case HapticStrength.light:
          HapticFeedback.lightImpact();
        case HapticStrength.medium:
          HapticFeedback.mediumImpact();
        case HapticStrength.heavy:
          HapticFeedback.heavyImpact();
      }
      return;
    }
    switch (_hapticStrength) {
      case HapticStrength.light:
        HapticFeedback.selectionClick();
      case HapticStrength.medium:
        HapticFeedback.lightImpact();
      case HapticStrength.heavy:
        HapticFeedback.mediumImpact();
    }
  }

  /// Optional system sound feedback honoring [soundEnabled].
  void triggerSound() {
    if (!_soundEnabled) return;
    try {
      SystemSound.play(SystemSoundType.click);
    } catch (_) {}
  }

  /// Plays soft wooden Tasbih bead click or system click according to [tickSoundStyle].
  void triggerTickSound() {
    if (!_soundEnabled || _tickSoundStyle == TickSoundStyle.off) return;
    DeviceControls.playTasbihTick(_tickSoundStyle.name);
  }

  // --- Getters ---
  List<Habit> get habits => List.unmodifiable(_habits);
  List<Habit> get activeHabits =>
      _habits.where((h) => !h.archived).toList()
        ..sort((a, b) => a.order.compareTo(b.order));
  List<Habit> get archivedHabits =>
      _habits.where((h) => h.archived).toList()
        ..sort((a, b) => a.order.compareTo(b.order));
  List<Habit> get pausedHabits =>
      _habits.where((h) => !h.archived && h.paused).toList()
        ..sort((a, b) => a.order.compareTo(b.order));

  List<TodoTask> get todos => List.unmodifiable(_todos);
  List<TodoTask> get pendingTodos =>
      _todos.where((t) => !t.completed).toList()
        ..sort((a, b) {
          final pCmp = b.priority.index.compareTo(a.priority.index);
          if (pCmp != 0) return pCmp;
          return a.dueDate.compareTo(b.dueDate);
        });
  List<TodoTask> get overdueTodos {
    final today = logicalToday();
    return pendingTodos
        .where((t) => dateOnly(t.dueDate).isBefore(today))
        .toList();
  }
  List<TodoTask> get completedTodos =>
      _todos.where((t) => t.completed).toList();

  List<FocusSession> get focusSessions =>
      List.unmodifiable(_focusSessions.reversed);
  List<TrashItem> get trashItems => List.unmodifiable(_trash);

  List<String> get allUsedCategories {
    final set = <String>{...kHabitCategories};
    for (final h in _habits) {
      if (h.category.trim().isNotEmpty) set.add(h.category.trim());
    }
    for (final t in _todos) {
      if (t.category.trim().isNotEmpty) set.add(t.category.trim());
    }
    return set.toList();
  }

  AppThemeMode get themeMode => _themeMode;
  int? get customAccentValue => _customAccentValue;
  bool get starryNightEnabled => _starryNightEnabled;
  bool get liveWeatherBgEnabled => _liveWeatherBgEnabled;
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
  bool get quietHoursEnabled => _quietHoursEnabled;
  int get quietStartHour => _quietStartHour;
  int get quietEndHour => _quietEndHour;
  int get dayResetHour => _dayResetHour;
  bool get vacationModeEnabled => _vacationModeEnabled;
  String? get vacationStartIso => _vacationStartIso;
  String? get vacationEndIso => _vacationEndIso;
  bool get compactView => _compactView;
  bool get hapticsEnabled => _hapticsEnabled;
  HapticStrength get hapticStrength => _hapticStrength;
  bool get soundEnabled => _soundEnabled;
  TickSoundStyle get tickSoundStyle => _tickSoundStyle;
  bool get celebrationEnabled => _celebrationEnabled;
  String get cityId => _cityId;
  EgyptCity get currentCity => egyptCityById(_cityId);
  bool get weatherEnabled => _weatherEnabled;
  WeatherSnapshot? get cachedWeather => _cachedWeather;
  bool get weatherLoading => _weatherLoading;
  bool get volumeButtonCounting => _volumeButtonCounting;
  bool get keepScreenOn => _keepScreenOn;
  double get dhikrFontSize => _dhikrFontSize;
  KhatmahPlan get khatmahPlan => _khatmahPlan;
  List<ChallengeItem> get challenges => List.unmodifiable(_challenges);
  bool get driveBackupEnabled => _driveBackupEnabled;
  String get driveBackupToken => _driveBackupToken;
  String? get driveAccountEmail => _driveAccountEmail;
  String? get driveBackupLastIso => _driveBackupLastIso;
  String? get driveBackupLastHash => _driveBackupLastHash;
  String get driveBackupLastStatus => _driveBackupLastStatus;
  AppFontScale get fontScale => _fontScale;
  List<String> get visibleNavTabs => List.unmodifiable(_visibleNavTabs);
  Set<String> get hiddenCategories => Set.unmodifiable(_hiddenCategories);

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
  bool get do7aIncludeExtended => _do7aIncludeExtended;
  String get do7aDriveToken => _do7aDriveToken;
  String? get do7aLastHash => _do7aLastHash;
  String? get do7aLastSyncIso => _do7aLastSyncIso;
  String get do7aLastStatus => _do7aLastStatus;
  DateTime get selectedDate => _selectedDate;
  TimeOfDayGroup? get selectedTimeFilter => _selectedTimeFilter;
  String? get selectedCategoryFilter => _selectedCategoryFilter;
  bool get isLoaded => _loaded;

  bool isOnVacationOnDate(DateTime date) {
    if (!_vacationModeEnabled) return false;
    final d = dateOnly(date);
    final start = _vacationStartIso != null ? parseDateKey(_vacationStartIso!) : null;
    final end = _vacationEndIso != null ? parseDateKey(_vacationEndIso!) : null;
    if (start != null && d.isBefore(start)) return false;
    if (end != null && d.isAfter(end)) return false;
    return true;
  }

  void _syncNotificationPolicies() {
    NotificationService.instance.configurePolicies(
      quietHoursEnabled: _quietHoursEnabled,
      quietStartHour: _quietStartHour,
      quietEndHour: _quietEndHour,
      vacationPaused: isOnVacationOnDate(logicalToday()),
      dayResetHour: _dayResetHour,
    );
  }

  Future<void> _rescheduleHabitReminder(Habit habit) async {
    _syncNotificationPolicies();
    final today = logicalToday();
    final periodMet = isPeriodGoalMetOn(habit, today);
    final remaining = habit.isQuantified
        ? (habit.dailyTargetCount - countForDate(habit.id, today))
            .clamp(0, habit.dailyTargetCount)
        : null;

    var effectiveHabit = habit;
    if (habit.prayerReminder != null) {
      final schedule = PrayerTimesCalculator.calculate(
        date: today,
        city: currentCity,
      );
      final (ph, pm) = schedule.shiftedTime(
        habit.prayerReminder!.prayer,
        habit.prayerReminder!.offsetMinutes,
      );
      effectiveHabit = habit.copyWith(reminderHour: ph, reminderMinute: pm);
    }

    await NotificationService.instance.scheduleHabitReminder(
      effectiveHabit,
      isAr: isAr,
      nextIntervalDue: nextDueDateForHabit(habit),
      completedToday: isCompletedOnDate(habit, today) || periodMet,
      remainingCount: remaining,
      snoozeUntilDate: periodMet ? nextPeriodStartDate(habit, today) : null,
    );
  }

  Future<void> rescheduleAllNotifications() async {
    _syncNotificationPolicies();
    for (final h in _habits) {
      await _rescheduleHabitReminder(h);
    }
    for (final t in _todos) {
      await NotificationService.instance.scheduleTodoReminder(t, isAr: isAr);
    }
    await _syncSummaryNotifications();
  }

  Future<void> load() async {
    await NotificationService.instance.init();
    NotificationService.instance.setActionHandler((habitId, actionId) async {
      final matches = _habits.where((h) => h.id == habitId);
      if (matches.isEmpty) return;
      final habit = matches.first;
      final today = logicalToday();
      if (actionId == NotificationService.actionDone) {
        await markHabitDone(habit, today);
      } else if (actionId == NotificationService.actionSkip) {
        await toggleSkipHabit(habit, today);
      } else if (actionId == NotificationService.actionIncrement) {
        final step = habit.quickIncrements.isNotEmpty
            ? habit.quickIncrements.first
            : (habit.dailyTargetCount >= 100 ? 100 : 1);
        await addHabitProgress(habit, today, step);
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

    _selectedDate = logicalToday();
    _pruneExpiredTrash();
    _autoArchiveExpiredHabits();
    _syncNotificationPolicies();
    await _maybeAutoBackup(prefs);
    await applyPendingWidgetCompletions();
    await applyPendingTasbihTaps();
    _syncHomeWidget();
    refreshDo7aFolderName();
    if (_weatherEnabled) {
      refreshWeather();
    }
    _loaded = true;
    notifyListeners();
  }

  void _pruneExpiredTrash() {
    final now = DateTime.now();
    _trash.removeWhere((item) => item.daysRemaining(now) <= 0);
  }

  void _autoArchiveExpiredHabits() {
    final today = logicalToday();
    for (var i = 0; i < _habits.length; i++) {
      final h = _habits[i];
      if (!h.archived && h.endDate != null && today.isAfter(dateOnly(h.endDate!))) {
        _habits[i] = h.copyWith(archived: true);
      }
    }
  }

  /// Processes any quick-complete actions queued by the native Android Home Widget.
  Future<void> applyPendingWidgetCompletions() async {
    final ids = await HomeWidgetService.consumePendingWidgetCompletions();
    if (ids.isEmpty) return;
    final today = logicalToday();
    var changed = false;
    for (final id in ids) {
      final matches = _habits.where((h) => h.id == id);
      if (matches.isEmpty) continue;
      final habit = matches.first;
      final target =
          habit.goalKind == HabitGoalKind.quit ? 1 : habit.dailyTargetCount;
      _logs.putIfAbsent(habit.id, () => {})[formatDateKey(today)] = target;
      await NotificationService.instance.cancelSmartNudge(habit.id);
      changed = true;
    }
    if (changed) {
      notifyListeners();
      await _persist();
    }
  }

  /// Processes any `+1` tasbih taps queued by the native Android Tasbih Home Widget.
  Future<void> applyPendingTasbihTaps() async {
    final taps = await HomeWidgetService.consumePendingTasbihTaps();
    if (taps.isEmpty) return;
    final today = logicalToday();
    var changed = false;
    for (final entry in taps.entries) {
      if (entry.value <= 0) continue;
      final matches = _habits.where((h) => h.id == entry.key);
      if (matches.isEmpty) continue;
      final habit = matches.first;
      final key = formatDateKey(today);
      final current =
          (_logs[habit.id]?[key] ?? 0).clamp(0, habit.dailyTargetCount);
      final next = (current + entry.value).clamp(0, habit.dailyTargetCount);
      _logs.putIfAbsent(habit.id, () => {})[key] = next;
      changed = true;
    }
    if (changed) {
      notifyListeners();
      await _persist();
    }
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

  Future<BackupPreview?> previewAutoBackup() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_autoBackupKey);
    if (raw == null || raw.isEmpty) return null;
    return previewBackupJson(raw);
  }

  BackupPreview? previewBackupJson(String raw) {
    try {
      if (BackupCrypto.isEncrypted(raw)) {
        return const BackupPreview(isEncrypted: true);
      }
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final habitsList = decoded['habits'] as List<dynamic>? ?? const [];
      final todosList = decoded['todos'] as List<dynamic>? ?? const [];
      return BackupPreview(
        isEncrypted: false,
        exportedAt: decoded['exportedAt'] as String?,
        habitCount: habitsList.length,
        todoCount: todosList.length,
      );
    } catch (_) {
      return null;
    }
  }

  Future<bool> restoreAutoBackup() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_autoBackupKey);
    if (raw == null || raw.isEmpty) return false;
    return importBackupJson(raw);
  }

  Future<void> _syncHomeWidget() async {
    final today = logicalToday();
    final todayHabits = habitsForDate(today);
    final done = todayHabits.where((h) => isCompletedOnDate(h, today)).length;
    final pendingList = todayHabits
        .where((h) =>
            !isCompletedOnDate(h, today) && !isSkippedOnDate(h, today))
        .toList();
    final pendingTitles = pendingList.map((h) => '• ${h.title}').toList();
    final top = pendingList.isNotEmpty ? pendingList.first : null;
    await HomeWidgetService.updateWidget(
      title: isAr ? 'عاداتي اليوم' : "Today's Habits",
      subtitle: isAr
          ? '$done من ${todayHabits.length} مكتملة'
          : '$done of ${todayHabits.length} completed',
      doneCount: done,
      totalCount: todayHabits.length,
      pendingLines: pendingTitles,
      topPendingHabitId: top?.id,
      topPendingHabitTitle: top?.title,
    );

    final tasbihCandidates = pendingList
        .where((h) =>
            h.goalKind == HabitGoalKind.build &&
            (h.dhikrText.trim().isNotEmpty ||
                h.hasDhikrSequence ||
                h.category == 'spiritual') &&
            h.dailyTargetCount > 1)
        .toList();
    final fallbackCounted = pendingList
        .where((h) => h.goalKind == HabitGoalKind.build && h.dailyTargetCount > 1)
        .toList();
    final pickedTasbih = tasbihCandidates.isNotEmpty
        ? tasbihCandidates.first
        : (fallbackCounted.isNotEmpty ? fallbackCounted.first : null);
    if (pickedTasbih != null) {
      final doneCount = countForDate(pickedTasbih.id, today);
      final left = (pickedTasbih.dailyTargetCount - doneCount)
          .clamp(0, pickedTasbih.dailyTargetCount);
      final dhikrLine = pickedTasbih.hasDhikrSequence
          ? pickedTasbih.dhikrSteps.first.text
          : pickedTasbih.dhikrText.trim();
      await HomeWidgetService.updateTasbihWidget(
        habitId: pickedTasbih.id,
        title: pickedTasbih.title,
        dhikr: dhikrLine.isNotEmpty ? dhikrLine : pickedTasbih.title,
        remaining: left,
        target: pickedTasbih.dailyTargetCount,
      );
    } else {
      await HomeWidgetService.updateTasbihWidget(
        habitId: '',
        title: isAr ? 'المسبحة' : 'Tasbih',
        dhikr: isAr ? 'أضف عادة أذكار للبدء' : 'Add a dhikr habit to start',
        remaining: 0,
        target: 0,
      );
    }
  }

  Map<String, dynamic> _toJsonMap() => {
        'version': 5,
        'exportedAt': DateTime.now().toIso8601String(),
        'settings': {
          'themeMode': _themeMode.name,
          'customAccentValue': _customAccentValue,
          'starryNightEnabled': _starryNightEnabled,
          'liveWeatherBgEnabled': _liveWeatherBgEnabled,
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
          'quietHoursEnabled': _quietHoursEnabled,
          'quietStartHour': _quietStartHour,
          'quietEndHour': _quietEndHour,
          'dayResetHour': _dayResetHour,
          'vacationModeEnabled': _vacationModeEnabled,
          'vacationStartIso': _vacationStartIso,
          'vacationEndIso': _vacationEndIso,
          'compactView': _compactView,
          'hapticsEnabled': _hapticsEnabled,
          'hapticStrength': _hapticStrength.name,
          'soundEnabled': _soundEnabled,
          'tickSoundStyle': _tickSoundStyle.name,
          'celebrationEnabled': _celebrationEnabled,
          'cityId': _cityId,
          'weatherEnabled': _weatherEnabled,
          'cachedWeather': _cachedWeather?.toJson(),
          'volumeButtonCounting': _volumeButtonCounting,
          'keepScreenOn': _keepScreenOn,
          'dhikrFontSize': _dhikrFontSize,
          'khatmahPlan': _khatmahPlan.toJson(),
          'driveBackupEnabled': _driveBackupEnabled,
          'driveBackupToken': _driveBackupToken,
          'driveAccountEmail': _driveAccountEmail,
          'driveBackupLastIso': _driveBackupLastIso,
          'driveBackupLastHash': _driveBackupLastHash,
          'driveBackupLastStatus': _driveBackupLastStatus,
          'fontScale': _fontScale.name,
          'visibleNavTabs': _visibleNavTabs,
          'hiddenCategories': _hiddenCategories.toList(),
          'pinCode': _pinCode,
          'biometricsEnabled': _biometricsEnabled,
          'autoLockOnBackground': _autoLockOnBackground,
          'freezeQuotaEnabled': _freezeQuotaEnabled,
          'monthlyFreezeLimit': _monthlyFreezeLimit,
          'do7aCloudEnabled': _do7aCloudEnabled,
          'do7aUseAppDataFolder': _do7aUseAppDataFolder,
          'do7aIncludeExtended': _do7aIncludeExtended,
          'do7aDriveToken': _do7aDriveToken,
          'do7aLastHash': _do7aLastHash,
          'do7aLastSyncIso': _do7aLastSyncIso,
          'do7aLastStatus': _do7aLastStatus,
        },
        'habits': _habits.map((h) => h.toJson()).toList(),
        'logs': _logs,
        'notes': _notes,
        'subtaskLogs': _subtaskLogs,
        'slipTriggers': _slipTriggers,
        'adhkarProgress': _adhkarProgress,
        'challenges': _challenges.map((c) => c.toJson()).toList(),
        'todos': _todos.map((t) => t.toJson()).toList(),
        'focusSessions': _focusSessions.map((f) => f.toJson()).toList(),
        'trash': _trash.map((tr) => tr.toJson()).toList(),
      };

  void _applyJsonMap(Map<String, dynamic> map) {
    final settings = map['settings'] as Map<String, dynamic>?;
    if (settings != null) {
      _themeMode = AppThemeMode.values.firstWhere(
        (m) => m.name == settings['themeMode'],
        orElse: () => AppThemeMode.darkBlue,
      );
      _customAccentValue = (settings['customAccentValue'] as num?)?.toInt();
      _liveWeatherBgEnabled = settings['liveWeatherBgEnabled'] as bool? ?? true;
      _starryNightEnabled = settings['starryNightEnabled'] as bool? ?? false;
      if (_liveWeatherBgEnabled && _starryNightEnabled) {
        _starryNightEnabled = false;
      }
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
      _quietHoursEnabled = settings['quietHoursEnabled'] as bool? ?? false;
      _quietStartHour = (settings['quietStartHour'] as num?)?.toInt() ?? 23;
      _quietEndHour = (settings['quietEndHour'] as num?)?.toInt() ?? 7;
      _dayResetHour = ((settings['dayResetHour'] as num?)?.toInt() ?? 0).clamp(0, 6);
      _vacationModeEnabled = settings['vacationModeEnabled'] as bool? ?? false;
      _vacationStartIso = settings['vacationStartIso'] as String?;
      _vacationEndIso = settings['vacationEndIso'] as String?;
      _compactView = settings['compactView'] as bool? ?? false;
      _hapticsEnabled = settings['hapticsEnabled'] as bool? ?? true;
      _hapticStrength = HapticStrength.values.firstWhere(
        (e) => e.name == settings['hapticStrength'],
        orElse: () => HapticStrength.medium,
      );
      _soundEnabled = settings['soundEnabled'] as bool? ?? true;
      _tickSoundStyle = TickSoundStyle.values.firstWhere(
        (e) => e.name == settings['tickSoundStyle'],
        orElse: () => TickSoundStyle.softBead,
      );
      _celebrationEnabled = settings['celebrationEnabled'] as bool? ?? true;
      _cityId = settings['cityId'] as String? ?? 'cairo';
      _weatherEnabled = settings['weatherEnabled'] as bool? ?? true;
      final weatherRaw = settings['cachedWeather'];
      _cachedWeather = weatherRaw is Map
          ? WeatherSnapshot.fromJson(Map<String, dynamic>.from(weatherRaw))
          : null;
      _volumeButtonCounting =
          settings['volumeButtonCounting'] as bool? ?? false;
      _keepScreenOn = settings['keepScreenOn'] as bool? ?? true;
      _dhikrFontSize =
          ((settings['dhikrFontSize'] as num?)?.toDouble() ?? 22.0)
              .clamp(16.0, 36.0);
      final khatmahRaw = settings['khatmahPlan'];
      _khatmahPlan = khatmahRaw is Map
          ? KhatmahPlan.fromJson(Map<String, dynamic>.from(khatmahRaw))
          : const KhatmahPlan();
      _driveBackupEnabled = settings['driveBackupEnabled'] as bool? ?? false;
      _driveBackupToken = settings['driveBackupToken'] as String? ?? '';
      _driveAccountEmail = settings['driveAccountEmail'] as String?;
      _driveBackupLastIso = settings['driveBackupLastIso'] as String?;
      _driveBackupLastHash = settings['driveBackupLastHash'] as String?;
      _driveBackupLastStatus =
          settings['driveBackupLastStatus'] as String? ?? '';
      _fontScale = AppFontScale.values.firstWhere(
        (f) => f.name == settings['fontScale'],
        orElse: () => AppFontScale.medium,
      );
      final tabsRaw = settings['visibleNavTabs'];
      if (tabsRaw is List && tabsRaw.isNotEmpty) {
        final cleaned = tabsRaw
            .map((e) => e.toString())
            .where((id) => kAllNavTabIds.contains(id))
            .toList();
        if (!cleaned.contains('today')) cleaned.insert(0, 'today');
        if (!cleaned.contains('settings')) cleaned.add('settings');
        _visibleNavTabs = cleaned;
      } else {
        _visibleNavTabs = List<String>.from(kAllNavTabIds);
      }
      _hiddenCategories.clear();
      final hiddenRaw = settings['hiddenCategories'];
      if (hiddenRaw is List) {
        _hiddenCategories.addAll(hiddenRaw.map((e) => e.toString()));
      }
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
      _do7aIncludeExtended = settings['do7aIncludeExtended'] as bool? ?? false;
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

    _slipTriggers.clear();
    final trigMap = map['slipTriggers'] as Map<String, dynamic>? ?? {};
    for (final entry in trigMap.entries) {
      if (entry.value is Map) {
        final inner = <String, String>{};
        for (final dayEntry in (entry.value as Map).entries) {
          inner[dayEntry.key.toString()] = dayEntry.value.toString();
        }
        _slipTriggers[entry.key] = inner;
      }
    }

    _adhkarProgress.clear();
    final adhkarRaw = map['adhkarProgress'];
    if (adhkarRaw is Map) {
      for (final entry in adhkarRaw.entries) {
        _adhkarProgress[entry.key.toString()] =
            (entry.value as num?)?.toInt() ?? 0;
      }
    }

    _challenges.clear();
    final challengesRaw = map['challenges'];
    if (challengesRaw is List) {
      for (final item in challengesRaw) {
        if (item is Map<String, dynamic>) {
          _challenges.add(ChallengeItem.fromJson(item));
        } else if (item is Map) {
          _challenges.add(ChallengeItem.fromJson(Map<String, dynamic>.from(item)));
        }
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

    _trash.clear();
    final trashList = map['trash'] as List<dynamic>? ?? [];
    for (final item in trashList) {
      if (item is Map<String, dynamic>) {
        _trash.add(TrashItem.fromJson(item));
      }
    }
  }

  String exportBackupJson({String? password}) {
    const encoder = JsonEncoder.withIndent('  ');
    final plain = encoder.convert(_toJsonMap());
    if (password != null && password.isNotEmpty) {
      return BackupCrypto.encrypt(plain, password);
    }
    return plain;
  }

  String exportCsvReport(DateTime month) {
    final buf = StringBuffer();
    buf.writeln(
      'Habit,Type,Category,Schedule,Habit Score %,Current Streak,Best Streak,Total Done,Skipped (Freeze),Completion %',
    );
    for (final h in _habits) {
      final st = statsForHabit(h);
      final pct = (st.completionRate * 100).round();
      final safeTitle = h.title.replaceAll(',', ' ');
      final safeCat = h.category.replaceAll(',', ' ');
      buf.writeln(
        '$safeTitle,${h.goalKind.name},$safeCat,${h.scheduleType.name},${st.habitScore}%,${st.currentStreak},${st.bestStreak},${st.totalCompletions},${st.skippedDays},$pct%',
      );
    }
    return buf.toString();
  }

  Future<bool> importBackupJson(String rawJson, {String? password}) async {
    try {
      var content = rawJson;
      if (BackupCrypto.isEncrypted(rawJson)) {
        if (password == null || password.isEmpty) return false;
        final decrypted = BackupCrypto.decrypt(rawJson, password);
        if (decrypted == null) return false;
        content = decrypted;
      }
      final decoded = jsonDecode(content);
      if (decoded is! Map<String, dynamic>) return false;
      if (decoded['habits'] is! List) return false;
      _applyJsonMap(decoded);
      await _persist();
      await rescheduleAllNotifications();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _syncSummaryNotifications() async {
    _syncNotificationPolicies();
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
    if (value) {
      _liveWeatherBgEnabled = false;
    }
    notifyListeners();
    await _persist();
  }

  Future<void> setLiveWeatherBgEnabled(bool value) async {
    _liveWeatherBgEnabled = value;
    if (value) {
      _starryNightEnabled = false;
    }
    notifyListeners();
    await _persist();
  }

  Future<void> setHapticStrength(HapticStrength strength) async {
    _hapticStrength = strength;
    triggerHaptic(medium: true);
    notifyListeners();
    await _persist();
  }

  Future<void> setTickSoundStyle(TickSoundStyle style) async {
    _tickSoundStyle = style;
    if (style != TickSoundStyle.off && _soundEnabled) {
      DeviceControls.playTasbihTick(style.name);
    }
    notifyListeners();
    await _persist();
  }

  // --- Split Morning / Evening Adhkar Progress ---
  String _adhkarKey(DateTime date, String id) => '${formatDateKey(date)}:$id';

  int adhkarCountFor(DateTime date, String id) {
    return _adhkarProgress[_adhkarKey(date, id)] ?? 0;
  }

  Future<void> tapAdhkarItem(DateTime date, String id, int maxCount) async {
    final key = _adhkarKey(date, id);
    final curr = _adhkarProgress[key] ?? 0;
    if (curr >= maxCount) return;
    _adhkarProgress[key] = curr + 1;
    if (curr + 1 >= maxCount) {
      triggerHaptic(heavy: true);
    } else {
      triggerHaptic();
    }
    triggerTickSound();
    notifyListeners();
    await _persist();
  }

  Future<void> resetAdhkarSection(DateTime date, List<String> ids) async {
    final prefix = '${formatDateKey(date)}:';
    for (final id in ids) {
      _adhkarProgress.remove('$prefix$id');
    }
    notifyListeners();
    await _persist();
  }

  // --- Challenges (Weekly / 30-day) ---
  Future<void> addChallenge(ChallengeItem item) async {
    _challenges.add(item);
    notifyListeners();
    await _persist();
  }

  Future<void> toggleChallengeDay(String challengeId, DateTime date) async {
    final idx = _challenges.indexWhere((c) => c.id == challengeId);
    if (idx == -1) return;
    final current = _challenges[idx];
    final key = formatDateKey(date);
    final nextDates = List<String>.from(current.completedDates);
    if (nextDates.contains(key)) {
      nextDates.remove(key);
    } else {
      nextDates.add(key);
      triggerHaptic(medium: true);
    }
    _challenges[idx] = current.copyWith(completedDates: nextDates);
    notifyListeners();
    await _persist();
  }

  Future<void> deleteChallenge(String challengeId) async {
    _challenges.removeWhere((c) => c.id == challengeId);
    notifyListeners();
    await _persist();
  }

  // --- Google Drive Full Backup & Cross-Device Restore ---
  Future<void> setDriveBackupEnabled(bool value) async {
    _driveBackupEnabled = value;
    notifyListeners();
    await _persist();
  }

  Future<void> setDriveBackupToken(String token) async {
    _driveBackupToken = token.trim();
    notifyListeners();
    await _persist();
  }

  /// One-tap Google Sign-In scoped only to `drive.appdata`.
  Future<({bool ok, String message})> signInDriveWithGoogle() async {
    final res = await GoogleDriveAuthService.signIn(isAr: isAr);
    if (res.ok && res.accessToken != null && res.accessToken!.isNotEmpty) {
      _driveAccountEmail = res.email;
      _driveBackupToken = res.accessToken!;
      _driveBackupEnabled = true;
      _driveBackupLastStatus = isAr
          ? 'تم الربط بحساب ${res.email ?? "Google"}'
          : 'Connected as ${res.email ?? "Google"}';
      notifyListeners();
      await _persist();
      return (ok: true, message: _driveBackupLastStatus);
    }
    final msg = res.errorMessage ??
        (isAr ? 'تعذر تسجيل الدخول بـ Google' : 'Google Sign-In failed');
    if (!res.cancelled) {
      _driveBackupLastStatus = msg;
      notifyListeners();
      await _persist();
    }
    return (ok: false, message: msg);
  }

  Future<void> signOutDrive() async {
    await GoogleDriveAuthService.signOut();
    _driveAccountEmail = null;
    _driveBackupToken = '';
    _driveBackupLastStatus =
        isAr ? 'تم تسجيل الخروج من Google Drive' : 'Signed out of Google Drive';
    notifyListeners();
    await _persist();
  }

  Future<String> _resolveDriveToken() async {
    if (_driveAccountEmail != null && _driveAccountEmail!.isNotEmpty) {
      final fresh = await GoogleDriveAuthService.refreshTokenSilently();
      if (fresh != null && fresh.isNotEmpty) {
        if (fresh != _driveBackupToken) {
          _driveBackupToken = fresh;
        }
        return fresh;
      }
    }
    return _driveBackupToken.trim();
  }

  /// Uploads full state JSON to Google Drive `appDataFolder` via WorkManager (and local SAF if configured).
  Future<bool> backupAllToDriveNow({bool force = false}) async {
    final payload = exportBackupJson();
    final hash = GoogleDriveBackupService.computeHash(payload);

    // Always try saving a local full backup inside SAF folder if picked
    await GoogleDriveBackupService.writeLocalFullBackup(payload);

    final token = await _resolveDriveToken();
    if (token.isEmpty) {
      _driveBackupLastStatus = isAr
          ? 'سجّل الدخول بحساب Google أولاً'
          : 'Sign in with Google first';
      notifyListeners();
      await _persist();
      return false;
    }

    if (!force && _driveBackupLastHash == hash) {
      _driveBackupLastStatus =
          isAr ? 'لا توجد تغييرات جديدة (0 KB)' : 'No changes (0 KB)';
      notifyListeners();
      await _persist();
      return true;
    }

    final queued = await GoogleDriveBackupService.enqueueUpload(
      content: payload,
      hash: hash,
      accessToken: token,
      force: force,
    );
    if (queued) {
      _driveBackupLastHash = hash;
      _driveBackupLastIso = DateTime.now().toIso8601String();
      _driveBackupLastStatus = isAr
          ? 'تمت جدولة الرفع على Google Drive'
          : 'Backup queued for Google Drive';
    } else {
      _driveBackupLastStatus =
          isAr ? 'تعذر جدولة الرفع على هذا الجهاز' : 'Could not queue backup';
    }
    notifyListeners();
    await _persist();
    return queued;
  }

  /// Downloads and restores the full backup JSON from Google Drive `appDataFolder`.
  Future<bool> restoreAllFromDrive() async {
    final token = await _resolveDriveToken();
    if (token.isEmpty) return false;
    final jsonText = await GoogleDriveBackupService.downloadBackup(
      accessToken: token,
    );
    if (jsonText == null || jsonText.trim().isEmpty) return false;
    final ok = await importBackupJson(jsonText);
    if (ok) {
      _driveBackupLastStatus =
          isAr ? 'تم استرجاع النسخة من Google Drive بنجاح' : 'Restored from Drive';
      notifyListeners();
      await _persist();
    }
    return ok;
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

  Future<void> setQuietHours({
    bool? enabled,
    int? startHour,
    int? endHour,
  }) async {
    if (enabled != null) _quietHoursEnabled = enabled;
    if (startHour != null) _quietStartHour = startHour.clamp(0, 23);
    if (endHour != null) _quietEndHour = endHour.clamp(0, 23);
    notifyListeners();
    await _persist();
    await rescheduleAllNotifications();
  }

  Future<void> setDayResetHour(int hour) async {
    _dayResetHour = hour.clamp(0, 6);
    _selectedDate = logicalToday();
    notifyListeners();
    await _persist();
    await rescheduleAllNotifications();
  }

  Future<void> setVacationMode(
    bool enabled, {
    DateTime? start,
    DateTime? end,
  }) async {
    _vacationModeEnabled = enabled;
    if (enabled) {
      _vacationStartIso =
          formatDateKey(start ?? logicalToday());
      _vacationEndIso = end != null ? formatDateKey(end) : null;
    } else {
      _vacationStartIso = null;
      _vacationEndIso = null;
    }
    notifyListeners();
    await _persist();
    await rescheduleAllNotifications();
  }

  Future<void> setCompactView(bool value) async {
    _compactView = value;
    notifyListeners();
    await _persist();
  }

  Future<void> setHapticsEnabled(bool value) async {
    _hapticsEnabled = value;
    notifyListeners();
    await _persist();
  }

  Future<void> setSoundEnabled(bool value) async {
    _soundEnabled = value;
    notifyListeners();
    await _persist();
  }

  Future<void> setCelebrationEnabled(bool value) async {
    _celebrationEnabled = value;
    notifyListeners();
    await _persist();
  }

  Future<void> setCityId(String id) async {
    if (_cityId == id) return;
    _cityId = id;
    notifyListeners();
    await _persist();
    await rescheduleAllNotifications();
    if (_weatherEnabled) {
      await refreshWeather(force: true);
    }
  }

  Future<void> setWeatherEnabled(bool value) async {
    _weatherEnabled = value;
    notifyListeners();
    await _persist();
    if (value) {
      await refreshWeather();
    }
  }

  Future<void> refreshWeather({bool force = false}) async {
    if (_weatherLoading) return;
    if (!force && _cachedWeather != null && _cachedWeather!.isFreshFor(_cityId)) {
      return;
    }
    _weatherLoading = true;
    notifyListeners();
    final fetched = await WeatherService.fetchCurrent(currentCity);
    _weatherLoading = false;
    if (fetched != null) {
      _cachedWeather = fetched;
      await _persist();
    }
    notifyListeners();
  }

  Future<void> setVolumeButtonCounting(bool value) async {
    _volumeButtonCounting = value;
    notifyListeners();
    await _persist();
  }

  Future<void> setKeepScreenOn(bool value) async {
    _keepScreenOn = value;
    notifyListeners();
    await _persist();
  }

  Future<void> setDhikrFontSize(double size) async {
    _dhikrFontSize = size.clamp(16.0, 36.0);
    notifyListeners();
    await _persist();
  }

  Future<void> updateKhatmahPlan(KhatmahPlan plan) async {
    _khatmahPlan = plan;
    notifyListeners();
    await _persist();
  }

  /// Logs [delta] pages toward the active Khatmah plan and returns `true` if a Khatmah was just completed.
  Future<bool> logKhatmahPages(int delta) async {
    final nextPage = (_khatmahPlan.currentPage + delta).clamp(0, 604);
    final justFinished = _khatmahPlan.currentPage < 604 && nextPage == 604;
    _khatmahPlan = _khatmahPlan.copyWith(
      enabled: true,
      currentPage: nextPage,
      startDate: _khatmahPlan.startDate ?? logicalToday(),
      completedKhatmahs: justFinished
          ? _khatmahPlan.completedKhatmahs + 1
          : _khatmahPlan.completedKhatmahs,
    );
    notifyListeners();
    await _persist();
    return justFinished;
  }

  Future<void> startNewKhatmah(int targetDays) async {
    _khatmahPlan = KhatmahPlan(
      enabled: true,
      currentPage: 0,
      targetDays: targetDays.clamp(1, 365),
      startDate: logicalToday(),
      completedKhatmahs: _khatmahPlan.completedKhatmahs,
    );
    notifyListeners();
    await _persist();
  }

  /// Total raw reps/counts logged for [habit] in [monthDate].
  int habitRepsInMonth(Habit habit, DateTime monthDate) {
    final prefix =
        '${monthDate.year.toString().padLeft(4, '0')}-${monthDate.month.toString().padLeft(2, '0')}-';
    final map = _logs[habit.id];
    if (map == null) return 0;
    var sum = 0;
    for (final entry in map.entries) {
      if (entry.key.startsWith(prefix) && entry.value > 0) {
        sum += entry.value;
      }
    }
    return sum;
  }

  /// Total raw reps/counts logged for [habit] across all time.
  int habitTotalRepsAllTime(Habit habit) {
    final map = _logs[habit.id];
    if (map == null) return 0;
    var sum = 0;
    for (final v in map.values) {
      if (v > 0) sum += v;
    }
    return sum;
  }

  /// Combined raw reps/counts across all quantified build habits for [monthDate].
  int totalRepsInMonth(DateTime monthDate) {
    var sum = 0;
    for (final h in _habits) {
      if (h.goalKind == HabitGoalKind.build && h.dailyTargetCount > 1) {
        sum += habitRepsInMonth(h, monthDate);
      }
    }
    return sum;
  }

  /// Combined raw reps/counts across all quantified build habits for all time.
  int get totalRepsAllTime {
    var sum = 0;
    for (final h in _habits) {
      if (h.goalKind == HabitGoalKind.build && h.dailyTargetCount > 1) {
        sum += habitTotalRepsAllTime(h);
      }
    }
    return sum;
  }

  /// Total focus session minutes recorded in [monthDate].
  int focusMinutesInMonth(DateTime monthDate) {
    var sum = 0;
    for (final fs in _focusSessions) {
      if (fs.completedAt.year == monthDate.year &&
          fs.completedAt.month == monthDate.month) {
        sum += fs.durationMinutes;
      }
    }
    return sum;
  }

  /// Highest-completion habit in [monthDate] (for Monthly Recap card).
  Habit? bestHabitInMonth(DateTime monthDate) {
    final list = activeHabits;
    if (list.isEmpty) return null;
    final daysInMonth = DateUtils.getDaysInMonth(monthDate.year, monthDate.month);
    Habit? best;
    var bestRate = -1.0;
    for (final h in list) {
      var scheduled = 0;
      var done = 0;
      for (var day = 1; day <= daysInMonth; day++) {
        final d = DateTime(monthDate.year, monthDate.month, day);
        if (d.isAfter(logicalToday())) break;
        if (!isHabitScheduledOnDate(h, d)) continue;
        scheduled++;
        if (isCompletedOnDate(h, d)) done++;
      }
      if (scheduled == 0) continue;
      final rate = done / scheduled;
      if (rate > bestRate) {
        bestRate = rate;
        best = h;
      }
    }
    return best;
  }

  Future<void> setFontScale(AppFontScale scale) async {
    _fontScale = scale;
    notifyListeners();
    await _persist();
  }

  Future<void> setVisibleNavTabs(List<String> tabs) async {
    final cleaned = tabs.where((id) => kAllNavTabIds.contains(id)).toList();
    if (!cleaned.contains('today')) cleaned.insert(0, 'today');
    if (!cleaned.contains('settings')) cleaned.add('settings');
    _visibleNavTabs = cleaned;
    notifyListeners();
    await _persist();
  }

  Future<void> toggleHiddenCategory(String category) async {
    if (_hiddenCategories.contains(category)) {
      _hiddenCategories.remove(category);
    } else {
      _hiddenCategories.add(category);
    }
    notifyListeners();
    await _persist();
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

  void setCategoryFilter(String? category) {
    _selectedCategoryFilter =
        (category == null || category.isEmpty) ? null : category;
    notifyListeners();
  }

  // --- Habit CRUD, Pause, Snooze & Reorder ---

  Future<void> addHabit(Habit habit) async {
    final ordered = habit.copyWith(order: _habits.length);
    _habits.add(ordered);
    notifyListeners();
    await _persist();
    await _rescheduleHabitReminder(ordered);
  }

  Future<void> updateHabit(Habit updated) async {
    final idx = _habits.indexWhere((h) => h.id == updated.id);
    if (idx == -1) return;
    _habits[idx] = updated;
    notifyListeners();
    await _persist();
    await _rescheduleHabitReminder(updated);
  }

  Future<void> togglePauseHabit(String habitId) async {
    final idx = _habits.indexWhere((h) => h.id == habitId);
    if (idx == -1) return;
    final toggled = _habits[idx].copyWith(paused: !_habits[idx].paused);
    _habits[idx] = toggled;
    notifyListeners();
    await _persist();
    await _rescheduleHabitReminder(toggled);
  }

  /// Snoozes [habit] from [date] to tomorrow (hides on [date], shows on `date + 1`).
  Future<void> snoozeHabitToTomorrow(Habit habit, DateTime date) async {
    final idx = _habits.indexWhere((h) => h.id == habit.id);
    if (idx == -1) return;
    final fromKey = formatDateKey(dateOnly(date));
    final toKey = formatDateKey(dateOnly(date).add(const Duration(days: 1)));
    final fromSet = Set<String>.from(_habits[idx].snoozedDates)..add(fromKey);
    final toSet = Set<String>.from(_habits[idx].snoozedToDates)..add(toKey);
    _habits[idx] = _habits[idx].copyWith(
      snoozedDates: fromSet.toList(),
      snoozedToDates: toSet.toList(),
    );
    notifyListeners();
    await _persist();
  }

  /// Reverts a snooze action for [habit] from [date] to `date + 1`.
  Future<void> unsnoozeHabit(Habit habit, DateTime date) async {
    final idx = _habits.indexWhere((h) => h.id == habit.id);
    if (idx == -1) return;
    final fromKey = formatDateKey(dateOnly(date));
    final toKey = formatDateKey(dateOnly(date).add(const Duration(days: 1)));
    final fromSet = Set<String>.from(_habits[idx].snoozedDates)..remove(fromKey);
    final toSet = Set<String>.from(_habits[idx].snoozedToDates)..remove(toKey);
    _habits[idx] = _habits[idx].copyWith(
      snoozedDates: fromSet.toList(),
      snoozedToDates: toSet.toList(),
    );
    notifyListeners();
    await _persist();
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
    await _rescheduleHabitReminder(toggled);
  }

  Future<(Habit, Map<String, int>, Map<String, String>)?> deleteHabitWithUndo(
    String habitId,
  ) async {
    final idx = _habits.indexWhere((h) => h.id == habitId);
    if (idx == -1) return null;
    final removed = _habits.removeAt(idx);
    final removedLogs = Map<String, int>.from(_logs.remove(habitId) ?? {});
    final removedNotes = Map<String, String>.from(_notes.remove(habitId) ?? {});
    final removedSubLogs =
        Map<String, List<int>>.from(_subtaskLogs.remove(habitId) ?? {});
    final removedTriggers =
        Map<String, String>.from(_slipTriggers.remove(habitId) ?? {});
    // Store in 30-day Trash Bin
    _trash.insert(
      0,
      TrashItem(
        id: 'tr_h_${removed.id}_${DateTime.now().microsecondsSinceEpoch}',
        kind: 'habit',
        title: removed.title,
        deletedAt: DateTime.now(),
        payload: removed.toJson(),
        logs: removedLogs,
        notes: removedNotes,
        subtaskLogs: removedSubLogs,
        slipTriggers: removedTriggers,
      ),
    );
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
    _trash.removeWhere(
      (t) => t.kind == 'habit' && t.payload['id'] == habit.id,
    );
    if (!_habits.any((h) => h.id == habit.id)) {
      _habits.add(habit);
    }
    if (logs.isNotEmpty) _logs[habit.id] = logs;
    if (notes.isNotEmpty) _notes[habit.id] = notes;
    notifyListeners();
    await _persist();
    await _rescheduleHabitReminder(habit);
  }

  Future<void> deleteHabit(String habitId) async {
    await deleteHabitWithUndo(habitId);
  }

  // --- Trash Bin ---

  Future<void> restoreFromTrash(TrashItem item) async {
    _trash.removeWhere((t) => t.id == item.id);
    if (item.kind == 'habit') {
      final habit = Habit.fromJson(item.payload);
      if (!_habits.any((h) => h.id == habit.id)) {
        _habits.add(habit);
      }
      if (item.logs.isNotEmpty) _logs[habit.id] = Map<String, int>.from(item.logs);
      if (item.notes.isNotEmpty) {
        _notes[habit.id] = Map<String, String>.from(item.notes);
      }
      if (item.subtaskLogs.isNotEmpty) {
        _subtaskLogs[habit.id] =
            Map<String, List<int>>.from(item.subtaskLogs);
      }
      if (item.slipTriggers.isNotEmpty) {
        _slipTriggers[habit.id] =
            Map<String, String>.from(item.slipTriggers);
      }
      await _rescheduleHabitReminder(habit);
    } else if (item.kind == 'todo') {
      final todo = TodoTask.fromJson(item.payload);
      if (!_todos.any((t) => t.id == todo.id)) {
        _todos.insert(0, todo);
      }
      await NotificationService.instance.scheduleTodoReminder(todo, isAr: isAr);
    }
    notifyListeners();
    await _persist();
  }

  Future<void> permanentlyDeleteTrashItem(String trashId) async {
    _trash.removeWhere((t) => t.id == trashId);
    notifyListeners();
    await _persist();
  }

  Future<void> emptyTrash() async {
    _trash.clear();
    notifyListeners();
    await _persist();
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

  // --- Interval Due Date Calculation ---

  DateTime? lastCompletedDateForHabit(Habit habit, {DateTime? beforeOrOn}) {
    final limit = beforeOrOn != null ? dateOnly(beforeOrOn) : null;
    final map = _logs[habit.id];
    if (map == null || map.isEmpty) return null;
    DateTime? latest;
    for (final entry in map.entries) {
      final isDone = habit.goalKind == HabitGoalKind.quit
          ? entry.value >= 1
          : entry.value >= habit.dailyTargetCount;
      if (!isDone) continue;
      final d = parseDateKey(entry.key);
      if (limit != null && d.isAfter(limit)) continue;
      if (latest == null || d.isAfter(latest)) latest = d;
    }
    return latest;
  }

  /// Next scheduled due date for an interval habit relative to `logicalToday()`.
  DateTime? nextDueDateForHabit(Habit habit, {DateTime? refDate}) {
    if (habit.scheduleType != HabitScheduleType.interval) return null;
    final today = dateOnly(refDate ?? logicalToday());
    final start = dateOnly(habit.createdAt);

    if (habit.intervalAnchor == IntervalAnchor.lastCompleted) {
      final last = lastCompletedDateForHabit(habit, beforeOrOn: today);
      if (last == null) return start;
      return addInterval(last, habit.intervalValue, habit.intervalUnit);
    }

    // Fixed anchor from createdAt: advance until >= today
    var cursor = start;
    var guard = 0;
    while (cursor.isBefore(today) && guard < 1000) {
      cursor = addInterval(cursor, habit.intervalValue, habit.intervalUnit);
      guard++;
    }
    return cursor;
  }

  /// Returns number of days an interval habit is overdue relative to [refDate].
  int overdueDaysForHabit(Habit habit, {DateTime? refDate}) {
    if (habit.scheduleType != HabitScheduleType.interval ||
        habit.archived ||
        habit.paused) {
      return 0;
    }
    final today = dateOnly(refDate ?? logicalToday());
    if (isCompletedOnDate(habit, today) ||
        isSkippedOnDate(habit, today) ||
        isOnVacationOnDate(today)) {
      return 0;
    }
    if (habit.intervalAnchor == IntervalAnchor.lastCompleted) {
      final due = nextDueDateForHabit(habit, refDate: today);
      if (due != null && today.isAfter(due)) {
        return today.difference(due).inDays;
      }
    }
    return 0;
  }

  bool isIntervalDueOn(Habit habit, DateTime date) {
    final d = dateOnly(date);
    final start = dateOnly(habit.createdAt);
    if (d.isBefore(start)) return false;
    if (habit.endDate != null && d.isAfter(dateOnly(habit.endDate!))) {
      return false;
    }
    if (habit.intervalAnchor == IntervalAnchor.startDate) {
      return habit.isFixedIntervalDueOn(d);
    }
    // Adaptive (lastCompleted) anchor:
    if (isCompletedOnDate(habit, d)) return true;
    final lastBefore = lastCompletedDateForHabit(
      habit,
      beforeOrOn: d.subtract(const Duration(days: 1)),
    );
    final nextDue = lastBefore == null
        ? start
        : addInterval(lastBefore, habit.intervalValue, habit.intervalUnit);
    final today = logicalToday();
    if (formatDateKey(d) == formatDateKey(today)) {
      // On today: show if due today OR overdue!
      return !d.isBefore(nextDue);
    }
    if (d.isBefore(today)) {
      return formatDateKey(d) == formatDateKey(nextDue);
    }
    return formatDateKey(d) == formatDateKey(nextDue);
  }

  bool isPeriodGoalMetOn(Habit habit, DateTime date) {
    final d = dateOnly(date);
    return switch (habit.scheduleType) {
      HabitScheduleType.weekly =>
        completionsInWeek(habit, d) >= math.max(1, habit.targetPerPeriod),
      HabitScheduleType.monthly =>
        completionsInMonth(habit, d) >= math.max(1, habit.targetPerPeriod),
      _ => false,
    };
  }

  DateTime? nextPeriodStartDate(Habit habit, DateTime date) {
    final d = dateOnly(date);
    return switch (habit.scheduleType) {
      HabitScheduleType.weekly =>
        startOfWeek(d, firstDayOfWeek: _firstDayOfWeek)
            .add(const Duration(days: 7)),
      HabitScheduleType.monthly => d.month == 12
          ? DateTime(d.year + 1, 1, 1)
          : DateTime(d.year, d.month + 1, 1),
      _ => null,
    };
  }

  bool _isPeriodHabitVisibleOn(Habit habit, DateTime date) {
    final d = dateOnly(date);
    // Keep it visible on the exact day(s) it was completed or skipped so the user can see or undo it.
    if (isCompletedOnDate(habit, d) || isSkippedOnDate(habit, d)) {
      return true;
    }
    return !isPeriodGoalMetOn(habit, d);
  }

  bool isHabitScheduledOnDate(Habit habit, DateTime date) {
    final d = dateOnly(date);
    final key = formatDateKey(d);
    if (d.isBefore(dateOnly(habit.createdAt))) return false;
    if (habit.endDate != null && d.isAfter(dateOnly(habit.endDate!))) {
      return false;
    }
    final handledOnDay =
        isCompletedOnDate(habit, d) || isSkippedOnDate(habit, d);
    if (habit.scheduleType == HabitScheduleType.weekly ||
        habit.scheduleType == HabitScheduleType.monthly) {
      if (!_isPeriodHabitVisibleOn(habit, d)) return false;
    }
    if (habit.snoozedToDates.contains(key)) return true;
    if (!handledOnDay && habit.snoozedDates.contains(key)) return false;
    return switch (habit.scheduleType) {
      HabitScheduleType.daily => habit.weekdays.contains(d.weekday),
      HabitScheduleType.weekly => true,
      HabitScheduleType.monthly => true,
      HabitScheduleType.interval => isIntervalDueOn(habit, d),
    };
  }

  // --- Logging, Skip/Freeze Quota, Slip Triggers & Daily Notes ---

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

  String? slipTriggerForDate(String habitId, DateTime date) {
    return _slipTriggers[habitId]?[formatDateKey(date)];
  }

  Future<void> setSlipTrigger(
    String habitId,
    DateTime date,
    String? triggerKey,
  ) async {
    final key = formatDateKey(date);
    if (triggerKey == null || triggerKey.isEmpty) {
      _slipTriggers[habitId]?.remove(key);
    } else {
      _slipTriggers.putIfAbsent(habitId, () => {})[key] = triggerKey;
    }
    notifyListeners();
    await _persist();
  }

  Map<String, int> slipTriggerCounts({String? habitId}) {
    final counts = <String, int>{};
    final sources = habitId != null
        ? [_slipTriggers[habitId] ?? const <String, String>{}]
        : _slipTriggers.values;
    for (final map in sources) {
      for (final trigger in map.values) {
        if (trigger.isNotEmpty) {
          counts[trigger] = (counts[trigger] ?? 0) + 1;
        }
      }
    }
    return counts;
  }

  Future<void> setRawLogValue(String habitId, DateTime date, int value) async {
    final key = formatDateKey(date);
    final habitLogs = _logs.putIfAbsent(habitId, () => {});
    if (value == 0) {
      habitLogs.remove(key);
    } else {
      habitLogs[key] = value;
    }
    final match = _habits.where((h) => h.id == habitId);
    if (match.isNotEmpty) {
      final habit = match.first;
      if (isCompletedOnDate(habit, logicalToday())) {
        await NotificationService.instance.cancelSmartNudge(habit.id);
        triggerSound();
      }
      if ((habit.scheduleType == HabitScheduleType.interval &&
              habit.intervalAnchor == IntervalAnchor.lastCompleted) ||
          habit.scheduleType == HabitScheduleType.weekly ||
          habit.scheduleType == HabitScheduleType.monthly) {
        await _rescheduleHabitReminder(habit);
      }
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
      HabitScheduleType.daily || HabitScheduleType.interval =>
        habit.dailyTargetCount <= 1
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

    if (isCompletedOnDate(habit, logicalToday())) {
      await NotificationService.instance.cancelSmartNudge(habit.id);
      triggerSound();
    }
    if ((habit.scheduleType == HabitScheduleType.interval &&
            habit.intervalAnchor == IntervalAnchor.lastCompleted) ||
        habit.scheduleType == HabitScheduleType.weekly ||
        habit.scheduleType == HabitScheduleType.monthly) {
      await _rescheduleHabitReminder(habit);
    }
    notifyListeners();
    await _persist();
    return prev;
  }

  Future<void> toggleSlipHabit(Habit habit, DateTime date, {String? trigger}) async {
    if (habit.goalKind != HabitGoalKind.quit) return;
    final key = formatDateKey(date);
    final habitLogs = _logs.putIfAbsent(habit.id, () => {});
    if (habitLogs[key] == kSlippedLogValue && trigger == null) {
      habitLogs.remove(key);
      _slipTriggers[habit.id]?.remove(key);
    } else {
      habitLogs[key] = kSlippedLogValue;
      if (trigger != null && trigger.isNotEmpty) {
        _slipTriggers.putIfAbsent(habit.id, () => {})[key] = trigger;
      }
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
    if ((habit.scheduleType == HabitScheduleType.interval &&
            habit.intervalAnchor == IntervalAnchor.lastCompleted) ||
        habit.scheduleType == HabitScheduleType.weekly ||
        habit.scheduleType == HabitScheduleType.monthly) {
      await _rescheduleHabitReminder(habit);
    }
    notifyListeners();
    await _persist();
  }

  List<Habit> habitsForDate(
    DateTime date, {
    TimeOfDayGroup? timeFilter,
    String? categoryFilter,
    bool respectHiddenCategories = true,
  }) {
    final d = dateOnly(date);
    final key = formatDateKey(d);
    return activeHabits.where((h) {
      if (timeFilter != null && h.timeOfDay != timeFilter) return false;
      if (categoryFilter != null && h.category != categoryFilter) return false;
      if (respectHiddenCategories &&
          categoryFilter == null &&
          h.category.isNotEmpty &&
          _hiddenCategories.contains(h.category)) {
        return false;
      }
      if (h.paused && !isCompletedOnDate(h, d)) return false;
      if (h.endDate != null && d.isAfter(dateOnly(h.endDate!))) return false;
      final handledOnDay = isCompletedOnDate(h, d) || isSkippedOnDate(h, d);
      // Once a weekly or monthly habit reaches its quota for the period,
      // hide it on all other days of that period until the next week/month starts.
      if (h.scheduleType == HabitScheduleType.weekly ||
          h.scheduleType == HabitScheduleType.monthly) {
        if (!_isPeriodHabitVisibleOn(h, d)) return false;
      }
      if (h.snoozedToDates.contains(key)) return true;
      if (!handledOnDay && h.snoozedDates.contains(key)) return false;
      return switch (h.scheduleType) {
        HabitScheduleType.daily => h.weekdays.contains(d.weekday),
        HabitScheduleType.weekly => true,
        HabitScheduleType.monthly => true,
        HabitScheduleType.interval => isIntervalDueOn(h, d),
      };
    }).toList();
  }

  List<Habit> get overdueIntervalHabits {
    final today = logicalToday();
    return activeHabits
        .where((h) => overdueDaysForHabit(h, refDate: today) > 0)
        .toList();
  }

  DayStatus dayStatus(DateTime date) {
    final d = dateOnly(date);
    final today = logicalToday();
    if (d.isAfter(today)) return DayStatus.none;
    if (isOnVacationOnDate(d)) return DayStatus.skipped;

    final scheduled = activeHabits.where((h) {
      if (h.paused) return false;
      if (d.isBefore(dateOnly(h.createdAt))) return false;
      if (h.endDate != null && d.isAfter(dateOnly(h.endDate!))) return false;
      if (h.scheduleType == HabitScheduleType.daily) {
        return h.weekdays.contains(d.weekday);
      }
      if (h.scheduleType == HabitScheduleType.interval) {
        return h.intervalAnchor == IntervalAnchor.startDate
            ? h.isFixedIntervalDueOn(d)
            : isCompletedOnDate(h, d);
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
    if (isOnVacationOnDate(d)) return 0.5;
    final scheduled = activeHabits.where((h) {
      if (h.paused) return false;
      if (d.isBefore(dateOnly(h.createdAt))) return false;
      if (h.endDate != null && d.isAfter(dateOnly(h.endDate!))) return false;
      if (h.scheduleType == HabitScheduleType.daily) {
        return h.weekdays.contains(d.weekday);
      }
      if (h.scheduleType == HabitScheduleType.interval) {
        return isIntervalDueOn(h, d);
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

  double get totalMoneySavedAllHabits => _habits
      .where((h) => h.goalKind == HabitGoalKind.quit)
      .fold(0.0, (acc, h) => acc + totalMoneySaved(h));

  int get totalMinutesSavedAllHabits => _habits
      .where((h) => h.goalKind == HabitGoalKind.quit)
      .fold(0, (acc, h) => acc + totalMinutesSaved(h));

  HabitStats statsForHabit(Habit habit) {
    final today = logicalToday();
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

    bool isProtectedDay(DateTime d) =>
        isSkippedOnDate(habit, d) || habit.paused || isOnVacationOnDate(d);

    bool isDueForStreak(DateTime d) {
      if (habit.scheduleType == HabitScheduleType.daily) {
        return habit.weekdays.contains(d.weekday);
      }
      if (habit.scheduleType == HabitScheduleType.interval) {
        if (habit.intervalAnchor == IntervalAnchor.startDate) {
          return habit.isFixedIntervalDueOn(d);
        }
        return isCompletedOnDate(habit, d) || isIntervalDueOn(habit, d);
      }
      return true;
    }

    if (habit.scheduleType == HabitScheduleType.daily ||
        habit.scheduleType == HabitScheduleType.interval) {
      var running = 0;
      for (var i = 0; i < daysSinceStarted; i++) {
        final d = start.add(Duration(days: i));
        if (!isDueForStreak(d)) continue;
        if (isProtectedDay(d)) continue;
        if (isCompletedOnDate(habit, d)) {
          running++;
          if (running > bestStreak) bestStreak = running;
        } else {
          running = 0;
        }
      }

      var cursor = today;
      if (isDueForStreak(cursor) &&
          !isCompletedOnDate(habit, cursor) &&
          !isProtectedDay(cursor)) {
        cursor = cursor.subtract(const Duration(days: 1));
      }
      while (!cursor.isBefore(start)) {
        if (!isDueForStreak(cursor) || isProtectedDay(cursor)) {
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
        if (isProtectedDay(d)) continue;
        if (isCompletedOnDate(habit, d)) {
          running++;
          if (running > bestStreak) bestStreak = running;
        } else {
          running = 0;
        }
      }
      var cursor = today;
      if (!isCompletedOnDate(habit, cursor) && !isProtectedDay(cursor)) {
        cursor = cursor.subtract(const Duration(days: 1));
      }
      while (!cursor.isBefore(start)) {
        if (isProtectedDay(cursor)) {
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
        if (habit.weekdays.contains(d.weekday) && !isProtectedDay(d)) {
          scheduledCount++;
        }
      }
      rate = scheduledCount == 0
          ? 0.0
          : (totalCompletions / scheduledCount).clamp(0.0, 1.0);
    } else if (habit.scheduleType == HabitScheduleType.interval) {
      var scheduledCount = 0;
      for (var i = 0; i < daysSinceStarted; i++) {
        final d = start.add(Duration(days: i));
        if (isIntervalDueOn(habit, d) && !isProtectedDay(d)) {
          scheduledCount++;
        }
      }
      rate = scheduledCount == 0
          ? (totalCompletions > 0 ? 1.0 : 0.0)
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

    // Exponentially weighted Habit Score (0..100%)
    final windowDays = math.min(daysSinceStarted, 120);
    final windowStart = today.subtract(Duration(days: windowDays - 1));
    final freqFactor = switch (habit.scheduleType) {
      HabitScheduleType.daily => habit.weekdays.length / 7.0,
      HabitScheduleType.weekly => (habit.targetPerPeriod / 7.0).clamp(0.1, 1.0),
      HabitScheduleType.monthly =>
        (habit.targetPerPeriod / 30.0).clamp(0.05, 1.0),
      HabitScheduleType.interval => () {
          final days = switch (habit.intervalUnit) {
            IntervalUnit.days => habit.intervalValue,
            IntervalUnit.weeks => habit.intervalValue * 7,
            IntervalUnit.months => habit.intervalValue * 30,
          };
          return (1.0 / math.max(1, days)).clamp(0.03, 1.0);
        }(),
    };
    final decay = math.pow(0.5, freqFactor / 13.0).toDouble();
    var score = 0.0;
    for (var i = 0; i < windowDays; i++) {
      final d = windowStart.add(Duration(days: i));
      if (d.isBefore(start) || isProtectedDay(d)) continue;
      final done = isCompletedOnDate(habit, d);
      if (habit.scheduleType == HabitScheduleType.daily &&
          !habit.weekdays.contains(d.weekday)) {
        continue;
      }
      if (habit.scheduleType == HabitScheduleType.interval &&
          !isIntervalDueOn(habit, d) &&
          !done) {
        continue;
      }
      score = score * decay + (done ? (1.0 - decay) : 0.0);
    }
    final habitScore = (score * 100).round().clamp(0, 100);

    // Best & weakest weekday for this habit
    final weekdayTotals = List<int>.filled(8, 0);
    final weekdayDone = List<int>.filled(8, 0);
    for (var i = 0; i < windowDays; i++) {
      final d = windowStart.add(Duration(days: i));
      if (d.isBefore(start) || isProtectedDay(d)) continue;
      if (habit.scheduleType == HabitScheduleType.daily &&
          !habit.weekdays.contains(d.weekday)) {
        continue;
      }
      weekdayTotals[d.weekday]++;
      if (isCompletedOnDate(habit, d)) weekdayDone[d.weekday]++;
    }
    int? bestDay;
    double bestRatio = -1;
    int? weakDay;
    double weakRatio = 2;
    for (var wd = 1; wd <= 7; wd++) {
      if (weekdayTotals[wd] == 0) continue;
      final r = weekdayDone[wd] / weekdayTotals[wd];
      if (r > bestRatio) {
        bestRatio = r;
        bestDay = wd;
      }
      if (r < weakRatio) {
        weakRatio = r;
        weakDay = wd;
      }
    }

    return HabitStats(
      daysSinceStarted: daysSinceStarted,
      currentStreak: currentStreak,
      bestStreak: bestStreak,
      totalCompletions: totalCompletions,
      skippedDays: skippedDays,
      completionRate: rate,
      habitScore: habitScore,
      bestWeekday: bestDay,
      weakestWeekday: weakDay == bestDay ? null : weakDay,
      nextDueDate: nextDueDateForHabit(habit, refDate: today) ??
          (isPeriodGoalMetOn(habit, today)
              ? nextPeriodStartDate(habit, today)
              : null),
      overdueDays: overdueDaysForHabit(habit, refDate: today),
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

  int get averageHabitScore {
    final active = activeHabits;
    if (active.isEmpty) return 0;
    final sum = active.fold<int>(
      0,
      (acc, h) => acc + statsForHabit(h).habitScore,
    );
    return (sum / active.length).round();
  }

  (int? bestWeekday, int? weakestWeekday) get overallWeekdayInsights {
    final active = activeHabits;
    if (active.isEmpty) return (null, null);
    final today = logicalToday();
    final totals = List<double>.filled(8, 0);
    final counts = List<int>.filled(8, 0);
    for (var i = 0; i < 60; i++) {
      final d = today.subtract(Duration(days: i));
      if (isOnVacationOnDate(d)) continue;
      final intensity = dayCompletionIntensity(d);
      totals[d.weekday] += intensity;
      counts[d.weekday]++;
    }
    int? best;
    double bestAvg = -1;
    int? weak;
    double weakAvg = 2;
    for (var wd = 1; wd <= 7; wd++) {
      if (counts[wd] == 0) continue;
      final avg = totals[wd] / counts[wd];
      if (avg > bestAvg) {
        bestAvg = avg;
        best = wd;
      }
      if (avg < weakAvg) {
        weakAvg = avg;
        weak = wd;
      }
    }
    return (best, weak == best ? null : weak);
  }

  double monthCompletionRate(DateTime monthDate) {
    final today = logicalToday();
    final days = DateUtils.getDaysInMonth(monthDate.year, monthDate.month);
    var total = 0.0;
    var count = 0;
    for (var day = 1; day <= days; day++) {
      final d = DateTime(monthDate.year, monthDate.month, day);
      if (d.isAfter(today)) break;
      total += dayCompletionIntensity(d);
      count++;
    }
    return count == 0 ? 0.0 : (total / count).clamp(0.0, 1.0);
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
    final today = logicalToday();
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
      _weekRate(startOfWeek(logicalToday(), firstDayOfWeek: _firstDayOfWeek));

  double get lastWeekCompletionRate => _weekRate(
        startOfWeek(logicalToday(), firstDayOfWeek: _firstDayOfWeek)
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

  // --- To-Do CRUD (with Recurrence, Subtasks, Reminders & Trash) ---

  Future<void> addTodo(TodoTask task) async {
    _todos.insert(0, task);
    notifyListeners();
    await _persist();
    await NotificationService.instance.scheduleTodoReminder(task, isAr: isAr);
  }

  Future<void> updateTodo(TodoTask updated) async {
    final idx = _todos.indexWhere((t) => t.id == updated.id);
    if (idx == -1) return;
    _todos[idx] = updated;
    notifyListeners();
    await _persist();
    await NotificationService.instance.scheduleTodoReminder(updated, isAr: isAr);
  }

  Future<void> toggleTodo(String id) async {
    final idx = _todos.indexWhere((t) => t.id == id);
    if (idx == -1) return;
    final current = _todos[idx];
    final nextCompleted = !current.completed;
    _todos[idx] = current.copyWith(completed: nextCompleted);
    if (nextCompleted) {
      await NotificationService.instance.cancelTodoReminder(current.id);
      triggerSound();
      // Spawn next occurrence automatically for recurring To-Do tasks!
      final nextDate = current.nextOccurrenceAfter(current.dueDate);
      if (nextDate != null) {
        final nextTask = TodoTask(
          id: 'todo_${DateTime.now().microsecondsSinceEpoch}',
          title: current.title,
          dueDate: nextDate,
          priority: current.priority,
          note: current.note,
          recurrence: current.recurrence,
          intervalValue: current.intervalValue,
          intervalUnit: current.intervalUnit,
          subtasks: List<String>.from(current.subtasks),
          reminderHour: current.reminderHour,
          reminderMinute: current.reminderMinute,
          category: current.category,
        );
        _todos.insert(0, nextTask);
        await NotificationService.instance
            .scheduleTodoReminder(nextTask, isAr: isAr);
      }
    } else {
      await NotificationService.instance
          .scheduleTodoReminder(_todos[idx], isAr: isAr);
    }
    notifyListeners();
    await _persist();
  }

  Future<void> toggleTodoSubtask(String todoId, int index) async {
    final idx = _todos.indexWhere((t) => t.id == todoId);
    if (idx == -1) return;
    final current = _todos[idx];
    final done = List<int>.from(current.completedSubtasks);
    if (done.contains(index)) {
      done.remove(index);
    } else {
      done.add(index);
    }
    _todos[idx] = current.copyWith(completedSubtasks: done);
    notifyListeners();
    await _persist();
  }

  Future<void> deleteTodo(String id) async {
    final idx = _todos.indexWhere((t) => t.id == id);
    if (idx == -1) return;
    final removed = _todos.removeAt(idx);
    _trash.insert(
      0,
      TrashItem(
        id: 'tr_t_${removed.id}_${DateTime.now().microsecondsSinceEpoch}',
        kind: 'todo',
        title: removed.title,
        deletedAt: DateTime.now(),
        payload: removed.toJson(),
      ),
    );
    await NotificationService.instance.cancelTodoReminder(id);
    notifyListeners();
    await _persist();
  }

  Future<void> restoreTodo(TodoTask task) async {
    _trash.removeWhere((t) => t.kind == 'todo' && t.payload['id'] == task.id);
    if (!_todos.any((t) => t.id == task.id)) {
      _todos.insert(0, task);
    }
    await NotificationService.instance.scheduleTodoReminder(task, isAr: isAr);
    notifyListeners();
    await _persist();
  }

  // --- Pomodoro Focus Sessions ---

  int get focusMinutesToday {
    final todayKey = formatDateKey(logicalToday());
    return _focusSessions
        .where((f) => formatDateKey(f.completedAt) == todayKey)
        .fold(0, (acc, f) => acc + f.durationMinutes);
  }

  int get focusMinutesThisWeek {
    final start = startOfWeek(logicalToday(), firstDayOfWeek: _firstDayOfWeek);
    return _focusSessions
        .where((f) => !dateOnly(f.completedAt).isBefore(start))
        .fold(0, (acc, f) => acc + f.durationMinutes);
  }

  int get focusMinutesThisMonth {
    final today = logicalToday();
    return _focusSessions
        .where((f) =>
            f.completedAt.year == today.year &&
            f.completedAt.month == today.month)
        .fold(0, (acc, f) => acc + f.durationMinutes);
  }

  String? get topFocusedHabitId {
    final map = <String, int>{};
    for (final f in _focusSessions) {
      if (f.linkedHabitId != null && f.linkedHabitId!.isNotEmpty) {
        map[f.linkedHabitId!] = (map[f.linkedHabitId!] ?? 0) + f.durationMinutes;
      }
    }
    if (map.isEmpty) return null;
    final sorted = map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.first.key;
  }

  int get focusMinutesTotal =>
      _focusSessions.fold(0, (acc, f) => acc + f.durationMinutes);

  /// Logs a focus session AND automatically credits progress/completion to its linked habit.
  Future<void> logFocusSession(FocusSession session) async {
    _focusSessions.add(session);
    if (session.linkedHabitId != null && session.linkedHabitId!.isNotEmpty) {
      final matches = _habits.where((h) => h.id == session.linkedHabitId);
      if (matches.isNotEmpty) {
        final habit = matches.first;
        final today = logicalToday();
        final unitLower = habit.targetUnit.toLowerCase();
        final isMinuteHabit = habit.isQuantified &&
            (unitLower.contains('min') ||
                unitLower.contains('دقيق') ||
                unitLower.contains('دقائق'));
        if (isMinuteHabit) {
          final prev = rawLogForDate(habit.id, today);
          final current = prev > 0 ? prev : 0;
          final next = (current + session.durationMinutes)
              .clamp(0, habit.dailyTargetCount);
          _logs.putIfAbsent(habit.id, () => {})[formatDateKey(today)] = next;
        } else {
          final target =
              habit.goalKind == HabitGoalKind.quit ? 1 : habit.dailyTargetCount;
          _logs.putIfAbsent(habit.id, () => {})[formatDateKey(today)] = target;
        }
        await NotificationService.instance.cancelSmartNudge(habit.id);
      }
    }
    triggerSound();
    notifyListeners();
    await _persist();
  }

  // --- Do7a Hub One-Way Summary Push ---

  Do7aSummary buildDo7aSummary({DateTime? now}) {
    final ts = now ?? DateTime.now();
    final today = logicalToday(ts);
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

  /// Optional companion file `habits360_extended.json` keeping `habits360_summary.json` strictly unchanged.
  String buildDo7aExtendedJson({DateTime? now}) {
    final today = logicalToday(now);
    final todayKey = formatDateKey(today);
    final todosDoneToday = _todos
        .where((t) => t.completed && formatDateKey(t.dueDate) == todayKey)
        .length;
    return const JsonEncoder.withIndent('  ').convert({
      'schemaVersion': 1,
      'app': Do7aSummary.appId,
      'updatedAt': (now ?? DateTime.now()).toUtc().toIso8601String(),
      'date': todayKey,
      'habitScoreAvg': averageHabitScore,
      'todosDoneToday': todosDoneToday,
      'overdueHabitsCount': overdueIntervalHabits.length,
      'overdueTodosCount': overdueTodos.length,
      'focusMinutesToday': focusMinutesToday,
      'vacationModeActive': isOnVacationOnDate(today),
    });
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

  Future<void> setDo7aIncludeExtended(bool value) async {
    _do7aIncludeExtended = value;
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
      if (localOk && _do7aIncludeExtended) {
        await Do7aSyncService.writeLocalSummary(
          buildDo7aExtendedJson(),
          fileName: 'habits360_extended.json',
        );
      }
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
