import 'package:material_ui/material_ui.dart';
import '../l10n/app_strings.dart';
import '../l10n/app_strings_v2.dart';
import '../l10n/app_strings_v3.dart';
import '../models/habit.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/starry_night_bg.dart';
import '../widgets/confetti_overlay.dart';
import '../widgets/habit_card.dart';
import '../widgets/quote_card.dart';
import '../widgets/tab_header_bar.dart';
import '../widgets/week_strip.dart';
import 'focus_screen.dart';
import 'habit_detail_screen.dart';
import 'routine_runner_screen.dart';
import 'todos_screen.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key, required this.state});

  final AppState state;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  bool _completedExpanded = true;
  int _confettiKey = 0;

  String _headerTitle(AppStrings s, DateTime selected) {
    final today = widget.state.logicalToday();
    final diff = selected.difference(today).inDays;
    if (diff == 0) return s.today;
    if (diff == -1) return s.yesterday;
    if (diff == 1) return s.tomorrow;
    return '${s.monthShort(selected.month)} ${selected.day}';
  }

  void _checkCelebration(DateTime selected) {
    if (!widget.state.celebrationEnabled) return;
    setState(() => _confettiKey++);
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final palette = context.palette;
    final s = AppStrings.of(context);
    final selected = state.selectedDate;
    final today = state.logicalToday();
    final isToday = formatDateKey(selected) == formatDateKey(today);
    final onLightSky =
        (state.starryNightEnabled || state.liveWeatherBgEnabled) &&
            palette.isLight;
    final headerTextColor = onLightSky ? Colors.white : palette.textPrimary;
    final isWide = MediaQuery.sizeOf(context).width >= 720;

    final allForDay = state.habitsForDate(
      selected,
      timeFilter: state.selectedTimeFilter,
      categoryFilter: state.selectedCategoryFilter,
    );
    final overdueHabits = isToday ? state.overdueIntervalHabits : const <Habit>[];
    final overdueTodos = isToday ? state.overdueTodos : const <TodoTask>[];
    final pending = allForDay
        .where((h) =>
            !state.isCompletedOnDate(h, selected) &&
            !state.isSkippedOnDate(h, selected))
        .toList();
    final handled = allForDay
        .where((h) =>
            state.isCompletedOnDate(h, selected) ||
            state.isSkippedOnDate(h, selected))
        .toList();
    final completedCount =
        allForDay.where((h) => state.isCompletedOnDate(h, selected)).length;

    final pendingTodosCount = state.pendingTodos.length;
    final topPadding = MediaQuery.paddingOf(context).top;
    final headerHeight = topPadding + TabHeaderBar.barHeight + 116;
    final onVacation = state.isOnVacationOnDate(selected);
    final weather = state.cachedWeather;
    final headerPillBg =
        (onLightSky ? Colors.white : palette.tealAccent).withValues(alpha: 0.16);
    final headerPillFg = onLightSky ? Colors.white : palette.tealAccent;

    return Stack(
      children: [
        Column(
          children: [
            // Top Header + Interactive Weather / Starry Night (controlled ONLY from Settings) + 7-day Week Strip
            SizedBox(
              height: headerHeight,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: StarryNightBackground(
                      height: headerHeight,
                      enabled: state.starryNightEnabled,
                      liveWeatherEnabled: state.liveWeatherBgEnabled,
                      weather: weather,
                    ),
                  ),
                  Positioned.fill(
                    child: SafeArea(
                      bottom: false,
                      child: Column(
                        children: [
                          TabHeaderBar(
                            title: _headerTitle(s, selected),
                            titleColor: headerTextColor,
                            onTapTitle:
                                !isToday ? () => state.selectDate(today) : null,
                            leading: !isToday
                                ? GestureDetector(
                                    onTap: () => state.selectDate(today),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: headerPillBg,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        s.today,
                                        style: TextStyle(
                                          color: headerPillFg,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  )
                                : (state.weatherEnabled
                                    ? GestureDetector(
                                        onTap: () =>
                                            state.refreshWeather(force: true),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: headerPillBg,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                weather?.icon ??
                                                    Icons.cloud_outlined,
                                                size: 15,
                                                color: headerPillFg,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                weather != null
                                                    ? '${weather.temperatureC.round()}°'
                                                    : (state.weatherLoading
                                                        ? '…'
                                                        : '--°'),
                                                textDirection:
                                                    TextDirection.ltr,
                                                style: TextStyle(
                                                  color: headerPillFg,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      )
                                    : null),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: headerPillBg,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '$completedCount/${allForDay.length}',
                                textDirection: TextDirection.ltr,
                                style: TextStyle(
                                  color: headerPillFg,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          WeekStrip(state: state, onLightSky: onLightSky),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Scrollable Body
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 108),
                children: [
                  if (onVacation) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: HabitCard.freezeColor.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: HabitCard.freezeColor.withValues(alpha: 0.40),
                        ),
                      ),
                      child: Text(
                        s.vacationBanner,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: HabitCard.freezeColor,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],

                  // Habit360 Quick Companion Cards (Focus Session & To-Dos)
                  if (state.showFocusCard || state.showTodosCard) ...[
                    Row(
                      children: [
                        if (state.showFocusCard)
                          Expanded(
                            child: _QuickModuleCard(
                              icon: Icons.timer_outlined,
                              iconColor: const Color(0xFF38A5FF),
                              title: s.focusTitle,
                              subtitle: s.minutesShort(state.focusMinutesToday),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => FocusScreen(state: state),
                                  ),
                                );
                              },
                            ),
                          ),
                        if (state.showFocusCard && state.showTodosCard)
                          const SizedBox(width: 10),
                        if (state.showTodosCard)
                          Expanded(
                            child: _QuickModuleCard(
                              icon: Icons.checklist_rounded,
                              iconColor: palette.tealAccent,
                              title: s.todosTitle,
                              subtitle: s.todosTodayCount(pendingTodosCount),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => TodosScreen(state: state),
                                  ),
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Time-of-day filter chips
                  _TimeFilterBar(state: state),
                  const SizedBox(height: 8),
                  // Category filter chips
                  _CategoryFilterBar(state: state),
                  const SizedBox(height: 12),

                  // Overdue banner (interval habits + overdue todos)
                  if (overdueHabits.isNotEmpty || overdueTodos.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: palette.danger.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: palette.danger.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            color: palette.danger,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${s.overdueSectionTitle}: ${overdueHabits.length} ${s.navHabits} · ${overdueTodos.length} ${s.todosTitle}',
                              style: TextStyle(
                                color: palette.danger,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (overdueTodos.isNotEmpty)
                            TextButton(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => TodosScreen(state: state),
                                ),
                              ),
                              child: Text(s.todosTitle),
                            ),
                        ],
                      ),
                    ),
                  ],

                  // Daily motivational quote card (Habit360 signature)
                  if (state.showDailyQuote) ...[
                    QuoteCard(date: selected),
                    const SizedBox(height: 16),
                  ],

                  if (allForDay.isEmpty)
                    _EmptyDayCard(message: s.noHabitsForDay)
                  else ...[
                    // Celebration banner if all habits done/skipped
                    if (pending.isEmpty && handled.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.all(14),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: palette.tealAccent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: palette.tealAccent.withValues(alpha: 0.32),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.celebration_rounded,
                              color: palette.tealAccent,
                              size: 26,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.allDoneTitle,
                                    style: TextStyle(
                                      color: palette.textPrimary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    s.allDoneSubtitle,
                                    style: TextStyle(
                                      color: palette.textSecondary,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    // Pending habits grouped by time of day (responsive 2-col on tablet)
                    if (pending.isNotEmpty) ...[
                      if (state.selectedTimeFilter == null)
                        ..._buildGroupedPending(context, pending, selected, isWide)
                      else if (isWide)
                        Wrap(
                          spacing: 12,
                          children: pending
                              .map((h) => SizedBox(
                                    width:
                                        (MediaQuery.sizeOf(context).width - 44) / 2,
                                    child: HabitCard(
                                      habit: h,
                                      date: selected,
                                      state: state,
                                      onCompleted: () => _checkCelebration(selected),
                                      onTapCard: () => _openDetail(context, h),
                                    ),
                                  ))
                              .toList(),
                        )
                      else ...[
                        ...pending.map(
                          (h) => HabitCard(
                            habit: h,
                            date: selected,
                            state: state,
                            onCompleted: () => _checkCelebration(selected),
                            onTapCard: () => _openDetail(context, h),
                          ),
                        ),
                      ],
                    ],

                    // Completed / Skipped habits collapsible section
                    if (handled.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      InkWell(
                        onTap: () => setState(
                          () => _completedExpanded = !_completedExpanded,
                        ),
                        borderRadius: BorderRadius.circular(10),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              Text(
                                '${s.completedHabits} (${handled.length})',
                                style: TextStyle(
                                  color: palette.textSecondary,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Spacer(),
                              Icon(
                                _completedExpanded
                                    ? Icons.keyboard_arrow_up_rounded
                                    : Icons.keyboard_arrow_down_rounded,
                                color: palette.textMuted,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_completedExpanded)
                        ...handled.map(
                          (h) => HabitCard(
                            habit: h,
                            date: selected,
                            state: state,
                            onCompleted: () => _checkCelebration(selected),
                            onTapCard: () => _openDetail(context, h),
                          ),
                        ),
                    ],
                  ],
                ],
              ),
            ),
          ],
        ),
        // Confetti Celebration Overlay
        Positioned.fill(
          child: ConfettiBurst(triggerKey: _confettiKey),
        ),
      ],
    );
  }

  List<Widget> _buildGroupedPending(
    BuildContext context,
    List<Habit> pending,
    DateTime selected,
    bool isWide,
  ) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    const groups = [
      (TimeOfDayGroup.morning, Icons.wb_twilight_rounded),
      (TimeOfDayGroup.afternoon, Icons.wb_sunny_outlined),
      (TimeOfDayGroup.evening, Icons.nights_stay_outlined),
      (TimeOfDayGroup.anytime, Icons.all_inclusive_rounded),
    ];

    final widgets = <Widget>[];
    for (final (group, icon) in groups) {
      final items = pending.where((h) => h.timeOfDay == group).toList();
      if (items.isEmpty) continue;
      final label = switch (group) {
        TimeOfDayGroup.morning => s.morning,
        TimeOfDayGroup.afternoon => s.afternoon,
        TimeOfDayGroup.evening => s.evening,
        TimeOfDayGroup.anytime => s.anytime,
      };
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 8),
          child: Row(
            children: [
              Icon(icon, size: 15, color: palette.textMuted),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: palette.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              if (items.length >= 2)
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => RoutineRunnerScreen(
                          state: widget.state,
                          title: label,
                          habits: items,
                          date: selected,
                        ),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: palette.tealAccent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.play_arrow_rounded,
                          size: 14,
                          color: palette.tealAccent,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          s.startRoutineBtn,
                          style: TextStyle(
                            color: palette.tealAccent,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
      if (isWide) {
        final cardW = (MediaQuery.sizeOf(context).width - 44) / 2;
        widgets.add(
          Wrap(
            spacing: 12,
            children: items
                .map(
                  (h) => SizedBox(
                    width: cardW,
                    child: HabitCard(
                      habit: h,
                      date: selected,
                      state: widget.state,
                      onCompleted: () => _checkCelebration(selected),
                      onTapCard: () => _openDetail(context, h),
                    ),
                  ),
                )
                .toList(),
          ),
        );
      } else {
        for (final h in items) {
          widgets.add(
            HabitCard(
              habit: h,
              date: selected,
              state: widget.state,
              onCompleted: () => _checkCelebration(selected),
              onTapCard: () => _openDetail(context, h),
            ),
          );
        }
      }
    }
    return widgets;
  }

  void _openDetail(BuildContext context, Habit habit) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            HabitDetailScreen(state: widget.state, habitId: habit.id),
      ),
    );
  }
}

class _QuickModuleCard extends StatelessWidget {
  const _QuickModuleCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: palette.cardBg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimeFilterBar extends StatelessWidget {
  const _TimeFilterBar({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final chips = <(TimeOfDayGroup?, String, IconData)>[
      (null, s.allTimes, Icons.apps_rounded),
      (TimeOfDayGroup.morning, s.morning, Icons.wb_twilight_rounded),
      (TimeOfDayGroup.afternoon, s.afternoon, Icons.wb_sunny_outlined),
      (TimeOfDayGroup.evening, s.evening, Icons.nights_stay_outlined),
      (TimeOfDayGroup.anytime, s.anytime, Icons.all_inclusive_rounded),
    ];

    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: chips.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final (group, label, icon) = chips[i];
          final selected = state.selectedTimeFilter == group;
          return GestureDetector(
            onTap: () => state.setTimeFilter(group),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: selected ? palette.primaryAccent : palette.cardBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: selected
                      ? palette.primaryAccent
                      : (palette.isLight
                          ? palette.divider
                          : Colors.white.withValues(alpha: 0.05)),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 14,
                    color: selected ? Colors.white : palette.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: TextStyle(
                      color: selected ? Colors.white : palette.textSecondary,
                      fontSize: 12.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _EmptyDayCard extends StatelessWidget {
  const _EmptyDayCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Icon(
            Icons.auto_awesome_outlined,
            size: 42,
            color: palette.tealAccent.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 14),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 14.5,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryFilterBar extends StatelessWidget {
  const _CategoryFilterBar({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final categories = <String?>[null, ...state.allUsedCategories];

    return SizedBox(
      height: 32,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, i) {
          final cat = categories[i];
          final selected = state.selectedCategoryFilter == cat;
          final label = cat == null ? s.allCategories : s.categoryName(cat);
          return GestureDetector(
            onTap: () => state.setCategoryFilter(cat),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected
                    ? palette.tealAccent.withValues(alpha: 0.22)
                    : palette.cardBg.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: selected
                      ? palette.tealAccent
                      : palette.divider.withValues(alpha: 0.5),
                ),
              ),
              child: Text(
                label,
                style: TextStyle(
                  color: selected ? palette.tealAccent : palette.textSecondary,
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

