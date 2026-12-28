import 'package:material_ui/material_ui.dart';
import '../data/habit_icons.dart';
import '../data/habit_presets.dart';
import '../data/routine_bundles.dart';
import '../l10n/app_strings.dart';
import '../models/habit.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'habit_editor_screen.dart';

/// Exact Habit360 "New Habit" screen:
/// - "+ Create new habit >" top card
/// - Quick search across all 105 presets
/// - Curated illustrated category cards (Start simple, Islamic, Personal development, etc.)
class NewHabitHubScreen extends StatefulWidget {
  const NewHabitHubScreen({super.key, required this.state});

  final AppState state;

  @override
  State<NewHabitHubScreen> createState() => _NewHabitHubScreenState();
}

class _NewHabitHubScreenState extends State<NewHabitHubScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final q = _query.trim().toLowerCase();

    final matchingPresets = q.isEmpty
        ? const <HabitPreset>[]
        : habitPresetCategories
            .expand((c) => c.presets)
            .where((p) =>
                p.titleEn.toLowerCase().contains(q) ||
                p.titleAr.toLowerCase().contains(q))
            .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(s.newHabit),
        leading: IconButton(
          icon: const Icon(Icons.chevron_left_rounded, size: 28),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // "+ Create new habit >" signature Habit360 card
          InkWell(
            onTap: () async {
              final created = await Navigator.of(context).push<bool>(
                MaterialPageRoute<bool>(
                  builder: (_) => HabitEditorScreen(state: widget.state),
                ),
              );
              if (created == true && context.mounted) {
                Navigator.of(context).pop();
              }
            },
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
              decoration: BoxDecoration(
                color: palette.cardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: palette.isLight
                      ? palette.divider
                      : Colors.white.withValues(alpha: 0.05),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: palette.primaryAccent,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      s.createNewHabit,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: palette.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Quick search field across 105+ presets
          TextField(
            onChanged: (v) => setState(() => _query = v),
            style: TextStyle(color: palette.textPrimary),
            decoration: InputDecoration(
              hintText: s.searchPresets,
              hintStyle: TextStyle(color: palette.textMuted, fontSize: 14),
              prefixIcon: Icon(Icons.search_rounded, color: palette.textMuted),
              filled: true,
              fillColor: palette.cardBg,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 18),

          if (q.isNotEmpty) ...[
            if (matchingPresets.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: Text(
                    s.t('No matching habits found.', 'لا توجد نتائج مطابقة.'),
                    style: TextStyle(color: palette.textSecondary),
                  ),
                ),
              )
            else
              ...matchingPresets.map(
                (preset) => _PresetTile(
                  preset: preset,
                  state: widget.state,
                  onAdded: () => Navigator.of(context).pop(),
                ),
              ),
          ] else ...[
            Text(
              s.routineBundlesTitle,
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 118,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: routineBundles.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, idx) {
                  final bundle = routineBundles[idx];
                  return InkWell(
                    onTap: () async {
                      for (final p in bundle.presets) {
                        await widget.state.addHabit(
                          Habit(
                            id: 'h_${DateTime.now().microsecondsSinceEpoch}_${p.iconKey}',
                            title: p.title(s.isAr),
                            iconKey: p.iconKey,
                            colorValue: p.colorValue,
                            goalKind: p.goalKind,
                            scheduleType: p.scheduleType,
                            weekdays: const [1, 2, 3, 4, 5, 6, 7],
                            targetPerPeriod: p.targetPerPeriod,
                            dailyTargetCount: p.dailyTargetCount,
                            timeOfDay: p.timeOfDay,
                            createdAt: dateOnly(DateTime.now()),
                          ),
                        );
                      }
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(s.bundleAdded(bundle.title(s.isAr))),
                          ),
                        );
                        Navigator.of(context).pop();
                      }
                    },
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      width: 190,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: palette.cardBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: bundle.color.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(bundle.icon, color: bundle.color, size: 22),
                              const Spacer(),
                              Icon(
                                Icons.add_circle_outline_rounded,
                                color: bundle.color,
                                size: 20,
                              ),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            bundle.title(s.isAr),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            bundle.subtitle(s.isAr),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.textSecondary,
                              fontSize: 11,
                              height: 1.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 18),
            Text(
              s.recommendCategories,
              style: TextStyle(
                color: palette.textSecondary,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            ...habitPresetCategories.map(
              (category) => _CategoryCard(
                category: category,
                isAr: s.isAr,
                onTap: () async {
                  final added = await Navigator.of(context).push<bool>(
                    MaterialPageRoute<bool>(
                      builder: (_) => _CategoryPresetsScreen(
                        category: category,
                        state: widget.state,
                      ),
                    ),
                  );
                  if (added == true && context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.isAr,
    required this.onTap,
  });

  final HabitPresetCategory category;
  final bool isAr;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: palette.cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: palette.isLight
                  ? palette.divider
                  : Colors.white.withValues(alpha: 0.04),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.title(isAr),
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      category.subtitle(isAr),
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: category.accentColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isAr
                            ? '${category.presets.length} عادة جاهزة'
                            : '${category.presets.length} presets',
                        style: TextStyle(
                          color: category.accentColor,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              // Layered decorative illustration badge matching Habit360 cards
              SizedBox(
                width: 78,
                height: 78,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            category.accentColor.withValues(alpha: 0.30),
                            category.secondaryColor.withValues(alpha: 0.22),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 6,
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: category.secondaryColor.withValues(alpha: 0.55),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 8,
                      left: 4,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: category.accentColor.withValues(alpha: 0.7),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: category.accentColor.withValues(alpha: 0.20),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        category.icon,
                        size: 30,
                        color: category.accentColor,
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

class _CategoryPresetsScreen extends StatelessWidget {
  const _CategoryPresetsScreen({
    required this.category,
    required this.state,
  });

  final HabitPresetCategory category;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(category.title(s.isAr)),
        leading: IconButton(
          icon: const Icon(Icons.chevron_left_rounded, size: 28),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
        itemCount: category.presets.length,
        itemBuilder: (context, index) {
          final preset = category.presets[index];
          return _PresetTile(
            preset: preset,
            state: state,
            onAdded: () => Navigator.of(context).pop(true),
          );
        },
      ),
    );
  }
}

class _PresetTile extends StatelessWidget {
  const _PresetTile({
    required this.preset,
    required this.state,
    required this.onAdded,
  });

  final HabitPreset preset;
  final AppState state;
  final VoidCallback onAdded;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final color = Color(preset.colorValue);

    final scheduleSubtitle = switch (preset.scheduleType) {
      HabitScheduleType.daily => preset.dailyTargetCount > 1
          ? '${s.daily} · ${preset.dailyTargetCount}×'
          : s.repeatEveryDay,
      HabitScheduleType.weekly => s.weeklyGoalLabel(preset.targetPerPeriod),
      HabitScheduleType.monthly => s.monthlyGoalLabel(preset.targetPerPeriod),
      HabitScheduleType.interval => s.t('Interval', 'كل فترة'),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () async {
          final created = await Navigator.of(context).push<bool>(
            MaterialPageRoute<bool>(
              builder: (_) => HabitEditorScreen(
                state: state,
                initialPreset: preset,
              ),
            ),
          );
          if (created == true) {
            onAdded();
          }
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: palette.cardBg,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  iconDataForKey(preset.iconKey),
                  color: color,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      preset.title(s.isAr),
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      scheduleSubtitle,
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: s.saveHabit,
                onPressed: () async {
                  final newHabit = Habit(
                    id: 'h_${DateTime.now().microsecondsSinceEpoch}',
                    title: preset.title(s.isAr),
                    iconKey: preset.iconKey,
                    colorValue: preset.colorValue,
                    goalKind: preset.goalKind,
                    scheduleType: preset.scheduleType,
                    weekdays: const [1, 2, 3, 4, 5, 6, 7],
                    targetPerPeriod: preset.targetPerPeriod,
                    dailyTargetCount: preset.dailyTargetCount,
                    timeOfDay: preset.timeOfDay,
                    createdAt: dateOnly(DateTime.now()),
                  );
                  await state.addHabit(newHabit);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(s.presetAdded)),
                    );
                    onAdded();
                  }
                },
                icon: Icon(
                  Icons.add_circle_rounded,
                  color: palette.tealAccent,
                  size: 26,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
