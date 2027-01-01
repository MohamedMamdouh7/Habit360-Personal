import 'package:material_ui/material_ui.dart';
import '../data/habit_icons.dart';
import '../data/habit_presets.dart';
import '../data/prayer_times.dart';
import '../l10n/app_strings.dart';
import '../l10n/app_strings_v2.dart';
import '../l10n/app_strings_v3.dart';
import '../models/habit.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class HabitEditorScreen extends StatefulWidget {
  const HabitEditorScreen({
    super.key,
    required this.state,
    this.existingHabit,
    this.initialPreset,
  });

  final AppState state;
  final Habit? existingHabit;
  final HabitPreset? initialPreset;

  @override
  State<HabitEditorScreen> createState() => _HabitEditorScreenState();
}

class _HabitEditorScreenState extends State<HabitEditorScreen> {
  late final TextEditingController _nameController;
  late HabitGoalKind _goalKind;
  late HabitScheduleType _scheduleType;
  late Set<int> _weekdays;
  late int _targetPerPeriod;
  late int _dailyTargetCount;
  late int _intervalValue;
  late IntervalUnit _intervalUnit;
  late IntervalAnchor _intervalAnchor;
  late DateTime _startDate;
  DateTime? _endDate;
  late String _category;
  late List<String> _extraReminders;
  late bool _smartNudgeEnabled;
  late bool _cardGradient;
  late TimeOfDayGroup _timeOfDay;
  late int _colorValue;
  late String _iconKey;
  TimeOfDay? _reminder;
  PrayerReminderRule? _prayerReminder;
  late List<String> _subtasks;
  late List<DhikrStep> _dhikrSteps;
  late final TextEditingController _subtaskController;
  late final TextEditingController _stepTextController;
  late final TextEditingController _stepCountController;
  late final TextEditingController _savedMoneyController;
  late final TextEditingController _savedMinutesController;
  late final TextEditingController _dailyTargetController;
  late final TextEditingController _customUnitController;
  late final TextEditingController _quickStepsController;
  late final TextEditingController _dhikrController;
  late String _selectedUnitKey;

  static const List<String> _quickAdhkarTexts = [
    'أستغفر الله العظيم وأتوب إليه',
    'سبحان الله وبحمده، سبحان الله العظيم',
    'اللهم صلِّ وسلِّم وبارك على نبينا محمد ﷺ',
    'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير',
    'لا حول ولا قوة إلا بالله العلي العظيم',
    'سبحان الله',
    'الحمد لله',
    'الله أكبر',
    'ربِّ اغفر لي ولوالديّ',
    'اللهم إنك عفو تحب العفو فاعفُ عنّي',
  ];

  static const List<String> _knownUnitKeys = [
    'check',
    'times',
    'pages',
    'minutes',
    'glasses',
    'km',
    'custom',
  ];

  bool get _isEditing => widget.existingHabit != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingHabit;
    final preset = widget.initialPreset;

    _nameController = TextEditingController(
      text: existing?.title ??
          (preset != null ? preset.title(widget.state.isAr) : ''),
    );
    _goalKind = existing?.goalKind ?? preset?.goalKind ?? HabitGoalKind.build;
    _scheduleType = existing?.scheduleType ??
        preset?.scheduleType ??
        HabitScheduleType.daily;
    _weekdays = Set<int>.from(
      existing?.weekdays ?? const [1, 2, 3, 4, 5, 6, 7],
    );
    _targetPerPeriod =
        existing?.targetPerPeriod ?? preset?.targetPerPeriod ?? 4;
    _dailyTargetCount =
        existing?.dailyTargetCount ?? preset?.dailyTargetCount ?? 1;
    _intervalValue = existing?.intervalValue ?? 2;
    _intervalUnit = existing?.intervalUnit ?? IntervalUnit.days;
    _intervalAnchor = existing?.intervalAnchor ?? IntervalAnchor.lastCompleted;
    _startDate = existing?.createdAt ?? widget.state.logicalToday();
    _endDate = existing?.endDate;
    _category = existing?.category ?? preset?.category ?? '';
    _extraReminders = List<String>.from(existing?.extraReminders ?? const []);
    _smartNudgeEnabled = existing?.smartNudgeEnabled ?? false;
    _cardGradient = existing?.cardGradient ?? false;
    _timeOfDay =
        existing?.timeOfDay ?? preset?.timeOfDay ?? TimeOfDayGroup.morning;
    _colorValue = existing?.colorValue ??
        preset?.colorValue ??
        habitColorPalette.first.toARGB32();
    _iconKey = existing?.iconKey ?? preset?.iconKey ?? 'sun';
    _subtasks = List<String>.from(existing?.subtasks ?? const []);
    _dhikrSteps = List<DhikrStep>.from(
      existing?.dhikrSteps ?? preset?.dhikrSteps ?? const [],
    );
    _prayerReminder = existing?.prayerReminder;
    _subtaskController = TextEditingController();
    _stepTextController = TextEditingController();
    _stepCountController = TextEditingController(text: '33');
    _savedMoneyController = TextEditingController(
      text: (existing?.dailySavedMoney ?? 0) > 0
          ? existing!.dailySavedMoney.toStringAsFixed(0)
          : '',
    );
    _savedMinutesController = TextEditingController(
      text: (existing?.dailySavedMinutes ?? 0) > 0
          ? existing!.dailySavedMinutes.toString()
          : '',
    );
    _dailyTargetController = TextEditingController(
      text: _dailyTargetCount > 1 ? '$_dailyTargetCount' : '10',
    );
    _quickStepsController = TextEditingController(
      text: (existing?.quickIncrements.isNotEmpty ?? false)
          ? existing!.quickIncrements.join(', ')
          : '',
    );
    _dhikrController = TextEditingController(
      text: existing?.dhikrText ?? preset?.dhikrText ?? '',
    );
    final existingUnit =
        (existing?.targetUnit ?? preset?.targetUnit ?? '').trim();
    if (_dailyTargetCount <= 1 && _dhikrSteps.isEmpty) {
      _selectedUnitKey = 'check';
      _customUnitController = TextEditingController();
    } else if (_knownUnitKeys.contains(existingUnit) &&
        existingUnit != 'check' &&
        existingUnit != 'custom') {
      _selectedUnitKey = existingUnit;
      _customUnitController = TextEditingController();
    } else if (existingUnit.isEmpty) {
      _selectedUnitKey = 'times';
      _customUnitController = TextEditingController();
    } else {
      _selectedUnitKey = 'custom';
      _customUnitController = TextEditingController(text: existingUnit);
    }

    if (existing != null && existing.hasReminder) {
      _reminder = TimeOfDay(
        hour: existing.reminderHour!,
        minute: existing.reminderMinute!,
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _subtaskController.dispose();
    _stepTextController.dispose();
    _stepCountController.dispose();
    _savedMoneyController.dispose();
    _savedMinutesController.dispose();
    _dailyTargetController.dispose();
    _customUnitController.dispose();
    _quickStepsController.dispose();
    _dhikrController.dispose();
    super.dispose();
  }

  String _resolvedUnitLabel(AppStrings s) {
    return switch (_selectedUnitKey) {
      'times' => s.unitTimes,
      'pages' => s.unitPages,
      'minutes' => s.unitMinutes,
      'glasses' => s.unitGlasses,
      'km' => s.unitKm,
      'custom' => _customUnitController.text.trim(),
      _ => '',
    };
  }

  Future<void> _save() async {
    final s = AppStrings.of(context);
    final title = _nameController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 3),
            persist: false,
            content: Text(s.pleaseEnterName),
          ),
        );
      return;
    }

    final sortedWeekdays = _weekdays.isEmpty
        ? const [1, 2, 3, 4, 5, 6, 7]
        : (_weekdays.toList()..sort());

    final effectiveSchedule = _goalKind == HabitGoalKind.quit
        ? HabitScheduleType.daily
        : _scheduleType;

    final savedMoney =
        double.tryParse(_savedMoneyController.text.trim()) ?? 0.0;
    final savedMinutes =
        int.tryParse(_savedMinutesController.text.trim()) ?? 0;

    final hasSequence = _goalKind == HabitGoalKind.build &&
        _dhikrSteps.isNotEmpty;
    final sequenceSum = _dhikrSteps.fold<int>(0, (sum, st) => sum + st.target);
    final isQuantified = _goalKind == HabitGoalKind.build &&
        (effectiveSchedule == HabitScheduleType.daily ||
            effectiveSchedule == HabitScheduleType.interval) &&
        (_selectedUnitKey != 'check' || hasSequence);
    final parsedTarget =
        (int.tryParse(_dailyTargetController.text.trim()) ?? _dailyTargetCount)
            .clamp(1, 1000000);
    final effectiveTarget = hasSequence
        ? sequenceSum.clamp(1, 1000000)
        : (isQuantified ? parsedTarget : 1);
    final effectiveUnit = hasSequence
        ? (_selectedUnitKey == 'check' ? s.unitTimes : _resolvedUnitLabel(s))
        : (isQuantified ? _resolvedUnitLabel(s) : '');

    final quickSteps = _quickStepsController.text
        .split(RegExp(r'[,،\s]+'))
        .map((e) => int.tryParse(e.trim()))
        .whereType<int>()
        .where((n) => n > 0 && n <= effectiveTarget)
        .toSet()
        .toList()
      ..sort();

    if (_isEditing) {
      final updated = widget.existingHabit!.copyWith(
        title: title,
        iconKey: _iconKey,
        colorValue: _colorValue,
        goalKind: _goalKind,
        scheduleType: effectiveSchedule,
        weekdays: sortedWeekdays,
        targetPerPeriod: _targetPerPeriod,
        dailyTargetCount: effectiveTarget,
        targetUnit: effectiveUnit,
        intervalValue: _intervalValue,
        intervalUnit: _intervalUnit,
        intervalAnchor: _intervalAnchor,
        createdAt: _startDate,
        endDate: _endDate,
        clearEndDate: _endDate == null,
        category: _category,
        extraReminders: _extraReminders,
        smartNudgeEnabled: _smartNudgeEnabled,
        quickIncrements: isQuantified ? quickSteps : const [],
        cardGradient: _cardGradient,
        dhikrText:
            _goalKind == HabitGoalKind.build ? _dhikrController.text.trim() : '',
        dhikrSteps: hasSequence ? _dhikrSteps : const [],
        prayerReminder: _prayerReminder,
        clearPrayerReminder: _prayerReminder == null,
        timeOfDay: _timeOfDay,
        reminderHour: _reminder?.hour,
        reminderMinute: _reminder?.minute,
        clearReminder: _reminder == null,
        subtasks: _subtasks,
        dailySavedMoney: _goalKind == HabitGoalKind.quit ? savedMoney : 0.0,
        dailySavedMinutes: _goalKind == HabitGoalKind.quit ? savedMinutes : 0,
      );
      await widget.state.updateHabit(updated);
    } else {
      final habit = Habit(
        id: 'h_${DateTime.now().microsecondsSinceEpoch}',
        title: title,
        iconKey: _iconKey,
        colorValue: _colorValue,
        goalKind: _goalKind,
        scheduleType: effectiveSchedule,
        weekdays: sortedWeekdays,
        targetPerPeriod: _targetPerPeriod,
        dailyTargetCount: effectiveTarget,
        targetUnit: effectiveUnit,
        intervalValue: _intervalValue,
        intervalUnit: _intervalUnit,
        intervalAnchor: _intervalAnchor,
        createdAt: _startDate,
        endDate: _endDate,
        category: _category,
        extraReminders: _extraReminders,
        smartNudgeEnabled: _smartNudgeEnabled,
        quickIncrements: isQuantified ? quickSteps : const [],
        cardGradient: _cardGradient,
        dhikrText:
            _goalKind == HabitGoalKind.build ? _dhikrController.text.trim() : '',
        dhikrSteps: hasSequence ? _dhikrSteps : const [],
        prayerReminder: _prayerReminder,
        timeOfDay: _timeOfDay,
        reminderHour: _reminder?.hour,
        reminderMinute: _reminder?.minute,
        subtasks: _subtasks,
        dailySavedMoney: _goalKind == HabitGoalKind.quit ? savedMoney : 0.0,
        dailySavedMinutes: _goalKind == HabitGoalKind.quit ? savedMinutes : 0,
      );
      await widget.state.addHabit(habit);
    }

    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final accent = Color(_colorValue);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? s.editHabit : s.newHabit),
        leading: IconButton(
          icon: const Icon(Icons.chevron_left_rounded, size: 28),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          // Live Preview Card
          Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
            decoration: BoxDecoration(
              color: palette.cardBg,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        iconDataForKey(_iconKey),
                        color: accent,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ValueListenableBuilder<TextEditingValue>(
                            valueListenable: _nameController,
                            builder: (_, val, _) => Text(
                              val.text.trim().isEmpty
                                  ? s.habitName
                                  : val.text.trim(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: palette.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _goalKind == HabitGoalKind.quit
                                ? s.quitHabit
                                : switch (_scheduleType) {
                                    HabitScheduleType.daily =>
                                      _weekdays.length == 7
                                          ? s.repeatEveryDay
                                          : s.customWeekdays,
                                    HabitScheduleType.weekly =>
                                      s.weeklyGoalLabel(_targetPerPeriod),
                                    HabitScheduleType.monthly =>
                                      s.monthlyGoalLabel(_targetPerPeriod),
                                    HabitScheduleType.interval =>
                                      s.intervalSummary(
                                        _intervalValue,
                                        _intervalUnit,
                                      ),
                                  },
                            style: TextStyle(
                              color: palette.tealAccent,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: palette.tealAccent,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.check_rounded,
                        size: 18,
                        color: palette.isLight
                            ? Colors.white
                            : const Color(0xFF0A141E),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  height: 3.5,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Build vs Quit switcher
          _SectionTitle(s.habitDirection),
          Row(
            children: [
              Expanded(
                child: _ChoiceTile(
                  label: s.buildHabit,
                  icon: Icons.trending_up_rounded,
                  selected: _goalKind == HabitGoalKind.build,
                  activeColor: palette.tealAccent,
                  onTap: () => setState(() => _goalKind = HabitGoalKind.build),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ChoiceTile(
                  label: s.quitHabit,
                  icon: Icons.shield_outlined,
                  selected: _goalKind == HabitGoalKind.quit,
                  activeColor: palette.danger,
                  onTap: () => setState(() {
                    _goalKind = HabitGoalKind.quit;
                    _scheduleType = HabitScheduleType.daily;
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Habit name field
          _SectionTitle(s.habitName),
          TextField(
            controller: _nameController,
            textInputAction: TextInputAction.done,
            style: TextStyle(color: palette.textPrimary, fontSize: 15.5),
            decoration: InputDecoration(
              hintText: s.habitNameHint,
              hintStyle: TextStyle(color: palette.textMuted),
              filled: true,
              fillColor: palette.cardBg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: accent, width: 1.6),
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Category chips
          _SectionTitle(s.categoryLabel),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['', ...kHabitCategories].map((cat) {
              final selected = _category == cat;
              return ChoiceChip(
                label: Text(s.categoryName(cat)),
                selected: selected,
                selectedColor: accent.withValues(alpha: 0.25),
                onSelected: (_) => setState(() => _category = cat),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),

          // Schedule type (Daily / Weekly / Monthly / Interval)
          if (_goalKind == HabitGoalKind.build) ...[
            _SectionTitle(s.frequency),
            Row(
              children: [
                Expanded(
                  child: _ChoiceTile(
                    label: s.daily,
                    selected: _scheduleType == HabitScheduleType.daily,
                    activeColor: palette.primaryAccent,
                    onTap: () =>
                        setState(() => _scheduleType = HabitScheduleType.daily),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ChoiceTile(
                    label: s.weekly,
                    selected: _scheduleType == HabitScheduleType.weekly,
                    activeColor: palette.primaryAccent,
                    onTap: () => setState(() {
                      _scheduleType = HabitScheduleType.weekly;
                      _targetPerPeriod = _targetPerPeriod.clamp(1, 7);
                    }),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _ChoiceTile(
                    label: s.monthly,
                    selected: _scheduleType == HabitScheduleType.monthly,
                    activeColor: palette.primaryAccent,
                    onTap: () => setState(() {
                      _scheduleType = HabitScheduleType.monthly;
                      _targetPerPeriod = _targetPerPeriod.clamp(1, 28);
                    }),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ChoiceTile(
                    label: s.intervalLabel,
                    icon: Icons.event_repeat_rounded,
                    selected: _scheduleType == HabitScheduleType.interval,
                    activeColor: palette.tealAccent,
                    onTap: () => setState(
                      () => _scheduleType = HabitScheduleType.interval,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
          ],

          // Schedule details
          if (_scheduleType == HabitScheduleType.daily) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: palette.cardBg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.pickWeekdays,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(7, (i) {
                      final day = i + 1;
                      final active = _weekdays.contains(day);
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            if (active && _weekdays.length > 1) {
                              _weekdays.remove(day);
                            } else {
                              _weekdays.add(day);
                            }
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: 38,
                          height: 38,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: active
                                ? palette.tealAccent
                                : palette.scaffoldBg,
                          ),
                          child: Text(
                            s.weekdayMini(day),
                            style: TextStyle(
                              color: active
                                  ? (palette.isLight
                                      ? Colors.white
                                      : const Color(0xFF0A141E))
                                  : palette.textSecondary,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                  if (_goalKind == HabitGoalKind.build) ...[
                    const SizedBox(height: 16),
                    Text(
                      s.goalUnitLabel,
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ('check', s.unitCheck),
                        ('times', s.unitTimes),
                        ('pages', s.unitPages),
                        ('minutes', s.unitMinutes),
                        ('glasses', s.unitGlasses),
                        ('km', s.unitKm),
                        ('custom', s.unitCustom),
                      ].map((item) {
                        final (key, label) = item;
                        final selected = _selectedUnitKey == key;
                        return ChoiceChip(
                          label: Text(label),
                          selected: selected,
                          selectedColor:
                              palette.tealAccent.withValues(alpha: 0.25),
                          onSelected: (_) {
                            setState(() {
                              _selectedUnitKey = key;
                              if (key == 'check') {
                                _dailyTargetCount = 1;
                              } else {
                                final currentVal = int.tryParse(
                                      _dailyTargetController.text.trim(),
                                    ) ??
                                    10;
                                _dailyTargetCount =
                                    currentVal < 2 ? 10 : currentVal;
                                _dailyTargetController.text =
                                    '$_dailyTargetCount';
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    if (_selectedUnitKey == 'custom') ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: _customUnitController,
                        style: TextStyle(color: palette.textPrimary),
                        decoration: InputDecoration(
                          hintText: s.customUnitHint,
                          hintStyle: TextStyle(
                            color: palette.textMuted,
                            fontSize: 13,
                          ),
                          isDense: true,
                          filled: true,
                          fillColor: palette.scaffoldBg,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ],
                    if (_selectedUnitKey != 'check') ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              s.targetValueLabel,
                              style: TextStyle(
                                color: palette.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 130,
                            child: TextField(
                              controller: _dailyTargetController,
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: palette.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                              onChanged: (v) {
                                final n = int.tryParse(v.trim());
                                if (n != null && n > 0) {
                                  _dailyTargetCount = n;
                                }
                              },
                              decoration: InputDecoration(
                                hintText: s.targetValueHint,
                                isDense: true,
                                filled: true,
                                fillColor: palette.scaffoldBg,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _quickStepsController,
                        style: TextStyle(color: palette.textPrimary, fontSize: 13.5),
                        decoration: InputDecoration(
                          labelText: s.quickStepsLabel,
                          hintText: s.quickStepsHint,
                          labelStyle: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 12.5,
                          ),
                          hintStyle: TextStyle(
                            color: palette.textMuted,
                            fontSize: 12,
                          ),
                          isDense: true,
                          filled: true,
                          fillColor: palette.scaffoldBg,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ] else if (_scheduleType == HabitScheduleType.interval) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: palette.cardBg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.repeatEveryLabel,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Quick presets: every 2 days, 3 days, 2 weeks, 2 months
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      (2, IntervalUnit.days),
                      (3, IntervalUnit.days),
                      (2, IntervalUnit.weeks),
                      (2, IntervalUnit.months),
                      (3, IntervalUnit.months),
                    ].map((preset) {
                      final (val, unit) = preset;
                      final selected =
                          _intervalValue == val && _intervalUnit == unit;
                      return ChoiceChip(
                        label: Text(s.intervalSummary(val, unit)),
                        selected: selected,
                        selectedColor:
                            palette.tealAccent.withValues(alpha: 0.25),
                        onSelected: (_) => setState(() {
                          _intervalValue = val;
                          _intervalUnit = unit;
                        }),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _StepperControl(
                        value: _intervalValue,
                        min: 1,
                        max: 365,
                        onChanged: (v) => setState(() => _intervalValue = v),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Wrap(
                          spacing: 6,
                          children: [
                            (IntervalUnit.days, s.intervalDays),
                            (IntervalUnit.weeks, s.intervalWeeks),
                            (IntervalUnit.months, s.intervalMonths),
                          ].map((u) {
                            final (unit, label) = u;
                            final selected = _intervalUnit == unit;
                            return ChoiceChip(
                              label: Text(label),
                              selected: selected,
                              selectedColor:
                                  palette.primaryAccent.withValues(alpha: 0.25),
                              onSelected: (_) =>
                                  setState(() => _intervalUnit = unit),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 22),
                  Text(
                    s.anchorModeLabel,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _ChoiceTile(
                          label: s.anchorLastCompleted,
                          selected:
                              _intervalAnchor == IntervalAnchor.lastCompleted,
                          activeColor: palette.tealAccent,
                          onTap: () => setState(() =>
                              _intervalAnchor = IntervalAnchor.lastCompleted),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _ChoiceTile(
                          label: s.anchorStartDate,
                          selected: _intervalAnchor == IntervalAnchor.startDate,
                          activeColor: palette.primaryAccent,
                          onTap: () => setState(
                              () => _intervalAnchor = IntervalAnchor.startDate),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    s.anchorLastCompletedHint,
                    style: TextStyle(
                      color: palette.textMuted,
                      fontSize: 11.5,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(Icons.event_rounded,
                          size: 18, color: palette.tealAccent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${s.t("Start date", "تاريخ البداية")}: ${s.formatDateShort(_startDate)}',
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _startDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (picked != null) {
                            setState(() => _startDate = dateOnly(picked));
                          }
                        },
                        child: Text(s.t('Change', 'تغيير')),
                      ),
                    ],
                  ),
                  // Optional unit target on interval habits too!
                  const Divider(height: 18),
                  Text(
                    s.goalUnitLabel,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ('check', s.unitCheck),
                      ('times', s.unitTimes),
                      ('pages', s.unitPages),
                      ('minutes', s.unitMinutes),
                      ('glasses', s.unitGlasses),
                      ('km', s.unitKm),
                      ('custom', s.unitCustom),
                    ].map((item) {
                      final (key, label) = item;
                      final selected = _selectedUnitKey == key;
                      return ChoiceChip(
                        label: Text(label),
                        selected: selected,
                        selectedColor:
                            palette.tealAccent.withValues(alpha: 0.25),
                        onSelected: (_) {
                          setState(() {
                            _selectedUnitKey = key;
                            if (key == 'check') {
                              _dailyTargetCount = 1;
                            } else {
                              final currentVal = int.tryParse(
                                    _dailyTargetController.text.trim(),
                                  ) ??
                                  10;
                              _dailyTargetCount =
                                  currentVal < 2 ? 10 : currentVal;
                              _dailyTargetController.text =
                                  '$_dailyTargetCount';
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  if (_selectedUnitKey != 'check') ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            s.targetValueLabel,
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 120,
                          child: TextField(
                            controller: _dailyTargetController,
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                            decoration: InputDecoration(
                              isDense: true,
                              filled: true,
                              fillColor: palette.scaffoldBg,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ] else ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: palette.cardBg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _scheduleType == HabitScheduleType.weekly
                          ? s.timesPerWeek
                          : s.timesPerMonth,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  _StepperControl(
                    value: _targetPerPeriod,
                    min: 1,
                    max: _scheduleType == HabitScheduleType.weekly ? 7 : 28,
                    onChanged: (v) => setState(() => _targetPerPeriod = v),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),

          // Dhikr / Supplication text (shown for spiritual or counted habits)
          if (_goalKind == HabitGoalKind.build &&
              (_category == 'spiritual' ||
                  _selectedUnitKey != 'check' ||
                  _dhikrController.text.isNotEmpty)) ...[
            _SectionTitle(s.dhikrFieldLabel),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: palette.cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _category == 'spiritual'
                      ? palette.tealAccent.withValues(alpha: 0.35)
                      : Colors.transparent,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _dhikrController,
                    maxLines: 3,
                    minLines: 2,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 15,
                      height: 1.5,
                    ),
                    decoration: InputDecoration(
                      hintText: s.dhikrFieldHint,
                      hintStyle: TextStyle(
                        color: palette.textMuted,
                        fontSize: 13,
                      ),
                      helperText: s.dhikrFieldHelper,
                      helperStyle: TextStyle(
                        color: palette.textMuted,
                        fontSize: 11.5,
                      ),
                      helperMaxLines: 2,
                      filled: true,
                      fillColor: palette.scaffoldBg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: accent, width: 1.6),
                      ),
                    ),
                  ),
                  if (_category == 'spiritual' ||
                      _selectedUnitKey == 'times') ...[
                    const SizedBox(height: 12),
                    Text(
                      s.dhikrQuickPicksLabel,
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _quickAdhkarTexts.map((phrase) {
                        return ActionChip(
                          label: Text(
                            phrase,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                          onPressed: () {
                            setState(() {
                              _dhikrController.text = phrase;
                              if (_selectedUnitKey == 'check') {
                                _selectedUnitKey = 'times';
                                _dailyTargetCount = 100;
                                _dailyTargetController.text = '100';
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const Divider(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.dhikrSequenceLabel,
                                style: TextStyle(
                                  color: palette.textPrimary,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                s.dhikrSequenceHint,
                                style: TextStyle(
                                  color: palette.textMuted,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        ActionChip(
                          avatar: const Icon(Icons.bolt_rounded, size: 16),
                          label: Text(
                            s.presetTasbih33,
                            style: const TextStyle(fontSize: 12),
                          ),
                          onPressed: () {
                            setState(() {
                              _dhikrSteps = [
                                const DhikrStep(text: 'سبحان الله', target: 33),
                                const DhikrStep(text: 'الحمد لله', target: 33),
                                const DhikrStep(text: 'الله أكبر', target: 34),
                              ];
                              _selectedUnitKey = 'times';
                              _dailyTargetCount = 100;
                              _dailyTargetController.text = '100';
                            });
                          },
                        ),
                      ],
                    ),
                    if (_dhikrSteps.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      ...List.generate(_dhikrSteps.length, (idx) {
                        final st = _dhikrSteps[idx];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: palette.scaffoldBg,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    st.text,
                                    style: TextStyle(
                                      color: palette.textPrimary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Text(
                                  '×${st.target}',
                                  textDirection: TextDirection.ltr,
                                  style: TextStyle(
                                    color: palette.tealAccent,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: palette.textMuted,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _dhikrSteps.removeAt(idx);
                                      if (_dhikrSteps.isNotEmpty) {
                                        final sum = _dhikrSteps.fold<int>(
                                          0,
                                          (a, b) => a + b.target,
                                        );
                                        _dailyTargetCount = sum;
                                        _dailyTargetController.text = '$sum';
                                      }
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: _stepTextController,
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontSize: 13,
                            ),
                            decoration: InputDecoration(
                              hintText: s.dhikrStepTextHint,
                              hintStyle: TextStyle(
                                color: palette.textMuted,
                                fontSize: 12,
                              ),
                              isDense: true,
                              filled: true,
                              fillColor: palette.scaffoldBg,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 68,
                          child: TextField(
                            controller: _stepCountController,
                            keyboardType: TextInputType.number,
                            textDirection: TextDirection.ltr,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontSize: 13,
                            ),
                            decoration: InputDecoration(
                              hintText: s.dhikrStepCountHint,
                              hintTextDirection: TextDirection.ltr,
                              hintStyle: TextStyle(
                                color: palette.textMuted,
                                fontSize: 11.5,
                              ),
                              isDense: true,
                              filled: true,
                              fillColor: palette.scaffoldBg,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton.filledTonal(
                          tooltip: s.addDhikrStepBtn,
                          icon: const Icon(Icons.add_rounded),
                          onPressed: () {
                            final phrase = _stepTextController.text.trim();
                            final count =
                                int.tryParse(_stepCountController.text.trim()) ??
                                    33;
                            if (phrase.isEmpty || count <= 0) return;
                            setState(() {
                              _dhikrSteps.add(
                                DhikrStep(
                                  text: phrase,
                                  target: count.clamp(1, 100000),
                                ),
                              );
                              _stepTextController.clear();
                              final sum = _dhikrSteps.fold<int>(
                                0,
                                (a, b) => a + b.target,
                              );
                              _selectedUnitKey = 'times';
                              _dailyTargetCount = sum;
                              _dailyTargetController.text = '$sum';
                            });
                          },
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
          ],

          // End Date / Challenge Target
          _SectionTitle(s.endDateLabel),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: palette.cardBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.flag_outlined,
                      color: _endDate != null
                          ? palette.tealAccent
                          : palette.textMuted,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _endDate != null
                            ? s.formatDateShort(_endDate!)
                            : s.noEndDate,
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (_endDate != null)
                      IconButton(
                        icon: Icon(Icons.close_rounded, color: palette.textMuted),
                        onPressed: () => setState(() => _endDate = null),
                      ),
                    TextButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate:
                              _endDate ?? _startDate.add(const Duration(days: 30)),
                          firstDate: _startDate,
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) {
                          setState(() => _endDate = dateOnly(picked));
                        }
                      },
                      child: Text(s.t('Pick', 'اختيار')),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [21, 30, 60, 90].map((d) {
                    return ActionChip(
                      label: Text(s.t('${d}d', '$d يوم')),
                      onPressed: () => setState(
                        () => _endDate = _startDate.add(Duration(days: d)),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Time of day grouping
          _SectionTitle(s.timeOfDay),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              (TimeOfDayGroup.morning, s.morning, Icons.wb_twilight_rounded),
              (TimeOfDayGroup.afternoon, s.afternoon, Icons.wb_sunny_outlined),
              (TimeOfDayGroup.evening, s.evening, Icons.nights_stay_outlined),
              (TimeOfDayGroup.anytime, s.anytime, Icons.all_inclusive_rounded),
            ].map((item) {
              final (group, label, icon) = item;
              final selected = _timeOfDay == group;
              return GestureDetector(
                onTap: () => setState(() => _timeOfDay = group),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? palette.primaryAccent : palette.cardBg,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        icon,
                        size: 16,
                        color: selected ? Colors.white : palette.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        label,
                        style: TextStyle(
                          color: selected ? Colors.white : palette.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),

          // Reminder Picker + Extra Reminders + Smart Nudge
          _SectionTitle(s.reminder),
          Material(
            color: palette.cardBg,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.notifications_active_outlined,
                        color: _reminder != null
                            ? palette.warning
                            : palette.textMuted,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _reminder != null
                              ? s.formatTime(_reminder!.hour, _reminder!.minute)
                              : s.noReminder,
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (_reminder != null)
                        IconButton(
                          icon: Icon(Icons.close_rounded, color: palette.textMuted),
                          onPressed: () => setState(() => _reminder = null),
                        ),
                      FilledButton.tonal(
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime:
                                _reminder ?? const TimeOfDay(hour: 8, minute: 0),
                          );
                          if (picked != null) {
                            setState(() => _reminder = picked);
                          }
                        },
                        child: Text(
                          _reminder == null
                              ? s.t('Set time', 'تحديد وقت')
                              : s.t('Change', 'تغيير'),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.extraRemindersLabel,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton.icon(
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: const TimeOfDay(hour: 20, minute: 0),
                          );
                          if (picked != null) {
                            final formatted =
                                '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                            if (!_extraReminders.contains(formatted)) {
                              setState(() => _extraReminders.add(formatted));
                            }
                          }
                        },
                        icon: const Icon(Icons.add_alarm_rounded, size: 17),
                        label: Text(s.addReminderBtn),
                      ),
                    ],
                  ),
                  if (_extraReminders.isNotEmpty)
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: _extraReminders.map((t) {
                        final parts = t.split(':');
                        final h = int.tryParse(parts[0]) ?? 0;
                        final m = int.tryParse(parts[1]) ?? 0;
                        return InputChip(
                          label: Text(s.formatTime(h, m)),
                          onDeleted: () =>
                              setState(() => _extraReminders.remove(t)),
                        );
                      }).toList(),
                    ),
                  const Divider(height: 12),
                  // Prayer-time relative reminder (Egypt offline calculation)
                  Builder(builder: (context) {
                    final city = widget.state.currentCity;
                    final schedule = PrayerTimesCalculator.calculate(
                      date: DateTime.now(),
                      city: city,
                    );
                    final rule = _prayerReminder;
                    final previewTime = rule != null
                        ? schedule.shiftedTime(rule.prayer, rule.offsetMinutes)
                        : null;
                    final isBefore = (rule?.offsetMinutes ?? 0) < 0;
                    final isAfter = (rule?.offsetMinutes ?? 0) > 0;
                    final absOff = (rule?.offsetMinutes ?? 15).abs();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.mosque_outlined,
                              size: 18,
                              color: rule != null
                                  ? palette.tealAccent
                                  : palette.textMuted,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                s.prayerReminderTitle,
                                style: TextStyle(
                                  color: palette.textPrimary,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (rule != null)
                              TextButton(
                                onPressed: () =>
                                    setState(() => _prayerReminder = null),
                                child: Text(s.prayerClear),
                              ),
                          ],
                        ),
                        Text(
                          previewTime != null
                              ? '${rule!.label(widget.state.isAr)} · ${s.formatTime(previewTime.$1, previewTime.$2)} (${city.name(widget.state.isAr)})'
                              : s.prayerReminderDesc,
                          style: TextStyle(
                            color: previewTime != null
                                ? palette.tealAccent
                                : palette.textSecondary,
                            fontSize: 11.5,
                            fontWeight: previewTime != null
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: PrayerKey.values.map((pk) {
                            final selected = rule?.prayer == pk;
                            return ChoiceChip(
                              label: Text(pk.label(widget.state.isAr)),
                              selected: selected,
                              onSelected: (sel) {
                                setState(() {
                                  if (!sel) {
                                    _prayerReminder = null;
                                  } else {
                                    _prayerReminder = PrayerReminderRule(
                                      prayer: pk,
                                      offsetMinutes: rule?.offsetMinutes ?? 15,
                                    );
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),
                        if (rule != null) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            children: [
                              ChoiceChip(
                                label: Text(s.prayerBefore),
                                selected: isBefore,
                                onSelected: (_) => setState(
                                  () => _prayerReminder = PrayerReminderRule(
                                    prayer: rule.prayer,
                                    offsetMinutes: -(absOff == 0 ? 15 : absOff),
                                  ),
                                ),
                              ),
                              ChoiceChip(
                                label: Text(s.prayerAt),
                                selected: rule.offsetMinutes == 0,
                                onSelected: (_) => setState(
                                  () => _prayerReminder = PrayerReminderRule(
                                    prayer: rule.prayer,
                                    offsetMinutes: 0,
                                  ),
                                ),
                              ),
                              ChoiceChip(
                                label: Text(s.prayerAfter),
                                selected: isAfter,
                                onSelected: (_) => setState(
                                  () => _prayerReminder = PrayerReminderRule(
                                    prayer: rule.prayer,
                                    offsetMinutes: absOff == 0 ? 15 : absOff,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (rule.offsetMinutes != 0) ...[
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              children: const [5, 10, 15, 20, 30, 45, 60]
                                  .map((mins) {
                                final selected = absOff == mins;
                                return ChoiceChip(
                                  label: Text(
                                    widget.state.isAr ? '$mins د' : '${mins}m',
                                  ),
                                  selected: selected,
                                  onSelected: (_) => setState(
                                    () => _prayerReminder = PrayerReminderRule(
                                      prayer: rule.prayer,
                                      offsetMinutes: isBefore ? -mins : mins,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ],
                      ],
                    );
                  }),
                  const Divider(height: 16),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: _smartNudgeEnabled,
                    activeThumbColor: palette.tealAccent,
                    onChanged: (v) => setState(() => _smartNudgeEnabled = v),
                    title: Text(
                      s.smartNudgeLabel,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      s.smartNudgeDesc,
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: _cardGradient,
                    activeThumbColor: accent,
                    onChanged: (v) => setState(() => _cardGradient = v),
                    title: Text(
                      s.cardGradientLabel,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Color Swatches
          _SectionTitle(s.colorLabel),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: palette.cardBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: habitColorPalette.map((color) {
                final val = color.toARGB32();
                final selected = _colorValue == val;
                return GestureDetector(
                  onTap: () => setState(() => _colorValue = val),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: selected
                          ? Border.all(color: Colors.white, width: 3)
                          : null,
                      boxShadow: selected
                          ? [
                              BoxShadow(
                                color: color.withValues(alpha: 0.55),
                                blurRadius: 10,
                              ),
                            ]
                          : null,
                    ),
                    child: selected
                        ? const Icon(
                            Icons.check_rounded,
                            color: Color(0xFF0E1621),
                            size: 20,
                          )
                        : null,
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 18),

          // Icon Grid Picker
          _SectionTitle(s.iconLabel),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: palette.cardBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: habitIconOptions.map((opt) {
                final selected = _iconKey == opt.key;
                return GestureDetector(
                  onTap: () => setState(() => _iconKey = opt.key),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: selected
                          ? accent.withValues(alpha: 0.22)
                          : palette.scaffoldBg.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(12),
                      border: selected
                          ? Border.all(color: accent, width: 1.8)
                          : null,
                    ),
                    child: Icon(
                      opt.icon,
                      color: selected ? accent : palette.textSecondary,
                      size: 22,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 18),

          // Quit savings fields
          if (_goalKind == HabitGoalKind.quit) ...[
            _SectionTitle(s.quitSavingsTitle),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _savedMoneyController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: TextStyle(color: palette.textPrimary),
                    decoration: InputDecoration(
                      labelText: s.moneySavedPerDay,
                      labelStyle:
                          TextStyle(color: palette.textMuted, fontSize: 12.5),
                      filled: true,
                      fillColor: palette.cardBg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _savedMinutesController,
                    keyboardType: TextInputType.number,
                    style: TextStyle(color: palette.textPrimary),
                    decoration: InputDecoration(
                      labelText: s.minutesSavedPerDay,
                      labelStyle:
                          TextStyle(color: palette.textMuted, fontSize: 12.5),
                      filled: true,
                      fillColor: palette.cardBg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
          ],

          // Routine sub-steps editor
          _SectionTitle(s.subtasksTitle),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: palette.cardBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                ...List.generate(_subtasks.length, (i) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Icon(Icons.drag_indicator_rounded,
                            size: 16, color: palette.textMuted),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _subtasks[i],
                            style: TextStyle(color: palette.textPrimary),
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.close_rounded,
                              size: 18, color: palette.textMuted),
                          onPressed: () =>
                              setState(() => _subtasks.removeAt(i)),
                        ),
                      ],
                    ),
                  );
                }),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _subtaskController,
                        style: TextStyle(color: palette.textPrimary),
                        decoration: InputDecoration(
                          hintText: s.addSubtaskHint,
                          hintStyle: TextStyle(
                            color: palette.textMuted,
                            fontSize: 13.5,
                          ),
                          isDense: true,
                          filled: true,
                          fillColor: palette.scaffoldBg,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: () {
                        final text = _subtaskController.text.trim();
                        if (text.isEmpty) return;
                        setState(() {
                          _subtasks.add(text);
                          _subtaskController.clear();
                        });
                      },
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
          child: SizedBox(
            height: 54,
            child: ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: palette.primaryAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                _isEditing ? s.updateHabit : s.saveHabit,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          color: palette.textSecondary,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? activeColor.withValues(alpha: 0.18) : palette.cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? activeColor : Colors.transparent,
            width: 1.6,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 16,
                color: selected ? activeColor : palette.textSecondary,
              ),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? activeColor : palette.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepperControl extends StatelessWidget {
  const _StepperControl({
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filledTonal(
          onPressed: value > min ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove_rounded, size: 18),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            '$value',
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        IconButton.filledTonal(
          onPressed: value < max ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add_rounded, size: 18),
        ),
      ],
    );
  }
}
