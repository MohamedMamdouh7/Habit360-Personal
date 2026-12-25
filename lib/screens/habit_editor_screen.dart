import 'package:material_ui/material_ui.dart';
import '../data/habit_icons.dart';
import '../data/habit_presets.dart';
import '../l10n/app_strings.dart';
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
  late TimeOfDayGroup _timeOfDay;
  late int _colorValue;
  late String _iconKey;
  TimeOfDay? _reminder;
  late List<String> _subtasks;
  late final TextEditingController _subtaskController;
  late final TextEditingController _savedMoneyController;
  late final TextEditingController _savedMinutesController;
  late final TextEditingController _dailyTargetController;
  late final TextEditingController _customUnitController;
  late String _selectedUnitKey;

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
    _timeOfDay =
        existing?.timeOfDay ?? preset?.timeOfDay ?? TimeOfDayGroup.morning;
    _colorValue = existing?.colorValue ??
        preset?.colorValue ??
        habitColorPalette.first.toARGB32();
    _iconKey = existing?.iconKey ?? preset?.iconKey ?? 'sun';
    _subtasks = List<String>.from(existing?.subtasks ?? const []);
    _subtaskController = TextEditingController();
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
    final existingUnit = existing?.targetUnit.trim() ?? '';
    if (_dailyTargetCount <= 1) {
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
    _savedMoneyController.dispose();
    _savedMinutesController.dispose();
    _dailyTargetController.dispose();
    _customUnitController.dispose();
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

    final isQuantified = _goalKind == HabitGoalKind.build &&
        effectiveSchedule == HabitScheduleType.daily &&
        _selectedUnitKey != 'check';
    final parsedTarget =
        (int.tryParse(_dailyTargetController.text.trim()) ?? _dailyTargetCount)
            .clamp(1, 1000000);
    final effectiveTarget = isQuantified ? parsedTarget : 1;
    final effectiveUnit = isQuantified ? _resolvedUnitLabel(s) : '';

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
        timeOfDay: _timeOfDay,
        createdAt: dateOnly(DateTime.now()),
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

          // Schedule type (Daily / Weekly / Monthly)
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
                const SizedBox(width: 8),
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
                    ],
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

          // Reminder Picker
          _SectionTitle(s.reminder),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: palette.cardBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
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
