import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../data/do7a_sync_service.dart';
import '../data/egypt_cities.dart';
import '../data/habit_icons.dart';
import '../data/prayer_times.dart';
import '../l10n/app_strings.dart';
import '../l10n/app_strings_v2.dart';
import '../l10n/app_strings_v3.dart';
import '../models/habit.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/tab_header_bar.dart';
import 'pin_lock_screen.dart';
import 'trash_screen.dart';

enum SettingsSection {
  appearance,
  todayCounter,
  weatherPrayer,
  notifications,
  security,
  dataBackup,
  do7aSync,
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.state,
    this.section,
  });

  final AppState state;
  final SettingsSection? section;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _searchQuery = '';

  AppState get state => widget.state;

  String _sectionTitle(AppStrings s, SettingsSection section) => switch (section) {
        SettingsSection.appearance => s.isAr ? 'المظهر والخلفية' : s.appearance,
        SettingsSection.todayCounter =>
          s.isAr ? 'شاشة اليوم والعداد' : s.customizeToday,
        SettingsSection.weatherPrayer => s.isAr
            ? 'المدينة والطقس ومواقيت الصلاة'
            : 'Weather & Prayer Times',
        SettingsSection.notifications =>
          s.isAr ? 'الإشعارات والهدوء' : s.notifications,
        SettingsSection.security => s.isAr ? 'الخصوصية والأمان' : s.security,
        SettingsSection.dataBackup =>
          s.isAr ? 'البيانات والنسخ السحابي' : s.dataBackup,
        SettingsSection.do7aSync => s.do7aSectionTitle,
      };

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final section = widget.section;

    if (section != null) {
      return ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          return Scaffold(
            appBar: AppBar(
              title: Text(_sectionTitle(s, section)),
              centerTitle: true,
              leading: IconButton(
                icon: const Icon(Icons.chevron_left_rounded, size: 28),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 48),
              children: _buildSectionWidgets(context, section),
            ),
          );
        },
      );
    }

    return _buildHub(context);
  }

  Widget _buildHub(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final q = _searchQuery.trim().toLowerCase();

    final lastBackupLabel = state.driveBackupLastIso != null
        ? (s.isAr
            ? 'آخر نسخ سحابي: ${state.driveBackupLastIso!.split('T').first}'
            : 'Last Drive backup: ${state.driveBackupLastIso!.split('T').first}')
        : (state.lastAutoBackupIso != null
            ? s.lastBackupLabel(state.lastAutoBackupIso!.split('T').first)
            : s.autoBackupNever);

    final bgSummary = state.liveWeatherBgEnabled
        ? (s.isAr ? 'طقس تفاعلي' : 'Live weather')
        : state.starryNightEnabled
            ? (s.isAr ? 'سماء النجوم' : 'Starry night')
            : (s.isAr ? 'سادة' : 'Solid');

    final categories = <_SettingsCategory>[
      _SettingsCategory(
        section: SettingsSection.appearance,
        icon: Icons.palette_outlined,
        color: palette.primaryAccent,
        title: _sectionTitle(s, SettingsSection.appearance),
        subtitle: '${s.themeName(state.themeMode)} · $bgSummary',
        keywords:
            'theme appearance color accent starry night weather background sky quote compact font tabs المظهر الثيم اللون الخط النجوم الطقس الخلفية مضغوط التابات',
      ),
      _SettingsCategory(
        section: SettingsSection.todayCounter,
        icon: Icons.tune_rounded,
        color: palette.tealAccent,
        title: _sectionTitle(s, SettingsSection.todayCounter),
        subtitle: s.isAr
            ? 'الاهتزاز (${_hapticLabel(state.hapticStrength, true)}) · صوت (${_tickLabel(state.tickSoundStyle, true)})'
            : 'Haptics (${_hapticLabel(state.hapticStrength, false)}) · Tick (${_tickLabel(state.tickSoundStyle, false)})',
        keywords:
            'today counter week reset vacation haptics vibration strength sound tick bead tasbih celebration volume screen awake freeze اليوم العداد الأسبوع إجازة اهتزاز شدة صوت تكه سبحة احتفال أزرار شاشة تجميد',
      ),
      _SettingsCategory(
        section: SettingsSection.weatherPrayer,
        icon: Icons.wb_sunny_outlined,
        color: palette.warning,
        title: _sectionTitle(s, SettingsSection.weatherPrayer),
        subtitle:
            '${state.currentCity.name(state.isAr)}${state.cachedWeather != null ? ' · ${state.cachedWeather!.temperatureC.round()}°C' : ''}',
        keywords:
            'city egypt weather temperature prayer times fajr maghrib المدينة مصر المحافظة الطقس الحرارة مواقيت الصلاة فجر ظهر عصر مغرب عشاء',
      ),
      _SettingsCategory(
        section: SettingsSection.notifications,
        icon: Icons.notifications_active_outlined,
        color: const Color(0xFF38A5FF),
        title: _sectionTitle(s, SettingsSection.notifications),
        subtitle: s.isAr
            ? '${state.morningSummaryEnabled || state.eveningSummaryEnabled ? 'مفعّلة' : 'مقفولة'} · ${state.quietHoursEnabled ? 'ساعات هدوء مفعّلة' : 'بدون ساعات هدوء'}'
            : '${state.morningSummaryEnabled || state.eveningSummaryEnabled ? 'Active' : 'Off'} · ${state.quietHoursEnabled ? 'Quiet hours on' : 'No quiet hours'}',
        keywords:
            'notifications morning evening summary quiet hours reminders الإشعارات التنبيهات ملخص صباح مساء ساعات الهدوء',
      ),
      _SettingsCategory(
        section: SettingsSection.security,
        icon: Icons.lock_outline_rounded,
        color: const Color(0xFFF28AB2),
        title: _sectionTitle(s, SettingsSection.security),
        subtitle: state.hasPinLock
            ? (s.isAr ? 'القفل مفعّل' : 'PIN enabled')
            : (s.isAr ? 'غير مفعّل' : 'Disabled'),
        keywords:
            'security lock pin biometrics fingerprint auto lock الخصوصية الأمان القفل بصمة رقم سري',
      ),
      _SettingsCategory(
        section: SettingsSection.dataBackup,
        icon: Icons.cloud_upload_outlined,
        color: const Color(0xFF00C9A7),
        title: _sectionTitle(s, SettingsSection.dataBackup),
        subtitle: lastBackupLabel,
        keywords:
            'data backup google drive restore cloud json csv export import trash البيانات النسخ الاحتياطي جوجل درايف استرجاع سحابي تصدير استيراد محذوفات',
      ),
      _SettingsCategory(
        section: SettingsSection.do7aSync,
        icon: Icons.sync_rounded,
        color: const Color(0xFF9C7AFF),
        title: _sectionTitle(s, SettingsSection.do7aSync),
        subtitle: state.do7aLastSyncIso != null
            ? s.do7aLastSyncAt(state.do7aLastSyncIso!)
            : s.do7aLastSyncNever,
        keywords:
            'do7a hub sync summary json saf folder الربط دوحة مزامنة ملخص مجلد',
      ),
    ];

    final filtered = q.isEmpty
        ? categories
        : categories.where((c) {
            return c.title.toLowerCase().contains(q) ||
                c.subtitle.toLowerCase().contains(q) ||
                c.keywords.toLowerCase().contains(q);
          }).toList();

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          TabHeaderBar(title: s.settings),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 110),
              children: [
                // Search bar inside Settings Hub
                TextField(
                  onChanged: (v) => setState(() => _searchQuery = v),
                  style: TextStyle(color: palette.textPrimary, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: s.isAr ? 'ابحث في الإعدادات...' : 'Search settings...',
                    hintStyle: TextStyle(color: palette.textMuted, fontSize: 13.5),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: palette.textMuted,
                      size: 20,
                    ),
                    filled: true,
                    fillColor: palette.cardBg,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Quick Backup Status Card
                if (q.isEmpty)
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          palette.tealAccent.withValues(alpha: 0.16),
                          palette.cardBg,
                        ],
                      ),
                      border: Border.all(
                        color: palette.tealAccent.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.cloud_done_outlined,
                          color: palette.tealAccent,
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.isAr ? 'حالة النسخ الاحتياطي' : 'Backup Status',
                                style: TextStyle(
                                  color: palette.textPrimary,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                lastBackupLabel,
                                style: TextStyle(
                                  color: palette.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.tonal(
                          onPressed: () async {
                            await state.performAutoBackup();
                            if (state.driveBackupToken.isNotEmpty ||
                                (state.driveAccountEmail?.isNotEmpty ?? false)) {
                              await state.backupAllToDriveNow();
                            }
                            if (context.mounted) {
                              ScaffoldMessenger.of(context)
                                ..clearSnackBars()
                                ..showSnackBar(
                                  SnackBar(
                                    duration: const Duration(seconds: 3),
                                    persist: false,
                                    content: Text(s.autoBackupDone),
                                  ),
                                );
                            }
                          },
                          child: Text(s.isAr ? 'حفظ الآن' : 'Backup'),
                        ),
                      ],
                    ),
                  ),

                // Categorized Hub Cards
                Material(
                  color: palette.cardBg,
                  borderRadius: BorderRadius.circular(18),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (var i = 0; i < filtered.length; i++) ...[
                        if (i > 0)
                          const Divider(height: 1, indent: 64, endIndent: 16),
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 4,
                          ),
                          leading: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: filtered[i].color.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Icon(
                              filtered[i].icon,
                              color: filtered[i].color,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            filtered[i].title,
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            filtered[i].subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: palette.textMuted,
                          ),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => SettingsScreen(
                                state: state,
                                section: filtered[i].section,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 16),
                // Quick Language Switcher at bottom
                _SectionLabel(s.language),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: palette.cardBg,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _LangOption(
                          label: s.arabic,
                          selected: state.isAr,
                          onTap: () => state.setLocale(const Locale('ar')),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _LangOption(
                          label: s.english,
                          selected: !state.isAr,
                          onTap: () => state.setLocale(const Locale('en')),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Center(
                  child: Text(
                    'Habit360 Personal · v3.3.1',
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      color: palette.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _hapticLabel(HapticStrength st, bool isAr) => switch (st) {
        HapticStrength.light => isAr ? 'خفيف' : 'Light',
        HapticStrength.medium => isAr ? 'متوسط' : 'Medium',
        HapticStrength.heavy => isAr ? 'قوي' : 'Heavy',
      };

  String _tickLabel(TickSoundStyle st, bool isAr) => switch (st) {
        TickSoundStyle.off => isAr ? 'بدون' : 'Off',
        TickSoundStyle.softBead => isAr ? 'سبحة ناعمة' : 'Soft bead',
        TickSoundStyle.system => isAr ? 'النظام' : 'System',
      };

  List<Widget> _buildSectionWidgets(
    BuildContext context,
    SettingsSection section,
  ) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final lastBackupText = state.lastAutoBackupIso != null
        ? s.lastBackupLabel(state.lastAutoBackupIso!.split('T').first)
        : s.autoBackupNever;

    return [
      if (section == SettingsSection.appearance) ...[
          // --- Appearance, 5 Themes, Custom Accent & Starry Night ---
          _SectionLabel(s.appearance),
          Material(
            color: palette.cardBg,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.themes,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 92,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: AppThemeMode.values.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (context, index) {
                        final mode = AppThemeMode.values[index];
                        final preview = AppPalette.ofMode(mode);
                        final selected = state.themeMode == mode;
                        return GestureDetector(
                          onTap: () => state.setThemeMode(mode),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 96,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: preview.scaffoldBg,
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(
                                color: selected
                                    ? palette.tealAccent
                                    : preview.divider,
                                width: selected ? 2.4 : 1.2,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    _Dot(preview.cardBg),
                                    const SizedBox(width: 4),
                                    _Dot(preview.tealAccent),
                                    const SizedBox(width: 4),
                                    _Dot(preview.primaryAccent),
                                    const Spacer(),
                                    if (selected)
                                      Icon(
                                        Icons.check_circle_rounded,
                                        size: 16,
                                        color: preview.tealAccent,
                                      ),
                                  ],
                                ),
                                const Spacer(),
                                Text(
                                  s.themeName(mode),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: preview.textPrimary,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const Divider(height: 22),
                  // Custom Accent Color row
                  Row(
                    children: [
                      Text(
                        s.customAccent,
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      if (state.customAccentValue != null)
                        TextButton(
                          onPressed: () => state.setCustomAccentValue(null),
                          child: Text(s.resetDefault),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: habitColorPalette.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, idx) {
                        final color = habitColorPalette[idx];
                        final val = color.toARGB32();
                        final selected = state.customAccentValue == val;
                        return GestureDetector(
                          onTap: () => state.setCustomAccentValue(val),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: selected
                                  ? Border.all(color: Colors.white, width: 2.5)
                                  : null,
                            ),
                            child: selected
                                ? const Icon(Icons.check_rounded,
                                    size: 17, color: Color(0xFF0E1621))
                                : null,
                          ),
                        );
                      },
                    ),
                  ),
                  const Divider(height: 22),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: state.starryNightEnabled,
                    activeThumbColor: palette.tealAccent,
                    onChanged: state.setStarryNightEnabled,
                    secondary: Icon(
                      Icons.nights_stay_rounded,
                      color: palette.warning,
                    ),
                    title: Text(
                      s.starryNight,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    subtitle: Text(
                      s.starryNightDesc,
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  const Divider(height: 12),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: state.liveWeatherBgEnabled,
                    activeThumbColor: palette.tealAccent,
                    onChanged: state.setLiveWeatherBgEnabled,
                    secondary: Icon(
                      Icons.thunderstorm_outlined,
                      color: palette.tealAccent,
                    ),
                    title: Text(
                      s.liveWeatherBgLabel,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    subtitle: Text(
                      s.liveWeatherBgDesc,
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  const Divider(height: 12),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: state.showDailyQuote,
                    activeThumbColor: palette.tealAccent,
                    onChanged: state.setShowDailyQuote,
                    secondary: Icon(
                      Icons.format_quote_rounded,
                      color: palette.primaryAccent,
                    ),
                    title: Text(
                      s.showDailyQuote,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  const Divider(height: 12),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: state.compactView,
                    activeThumbColor: palette.tealAccent,
                    onChanged: state.setCompactView,
                    secondary: Icon(
                      Icons.view_agenda_outlined,
                      color: palette.tealAccent,
                    ),
                    title: Text(
                      s.compactViewLabel,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  const Divider(height: 12),
                  Text(
                    s.fontScaleLabel,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      (AppFontScale.small, s.fontSmall),
                      (AppFontScale.medium, s.fontMedium),
                      (AppFontScale.large, s.fontLarge),
                    ].map((item) {
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: _LangOption(
                            label: item.$2,
                            selected: state.fontScale == item.$1,
                            onTap: () => state.setFontScale(item.$1),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const Divider(height: 18),
                  Text(
                    s.navTabsLabel,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ('habits', s.navHabits),
                      ('stats', s.navStats),
                    ].map((item) {
                      final (id, label) = item;
                      final visible = state.visibleNavTabs.contains(id);
                      return FilterChip(
                        label: Text(label),
                        selected: visible,
                        onSelected: (sel) {
                          final next = List<String>.from(state.visibleNavTabs);
                          if (sel && !next.contains(id)) {
                            final settingsIdx = next.indexOf('settings');
                            if (settingsIdx != -1) {
                              next.insert(settingsIdx, id);
                            } else {
                              next.add(id);
                            }
                          } else if (!sel) {
                            next.remove(id);
                          }
                          state.setVisibleNavTabs(next);
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

      ],
      if (section == SettingsSection.todayCounter) ...[
          // --- Today Screen Customization, Day Reset Hour, Vacation Mode & First Day of Week ---
          _SectionLabel(s.customizeToday),
          Material(
            color: palette.cardBg,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.firstDayOfWeek,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _LangOption(
                          label: s.saturday,
                          selected: state.firstDayOfWeek == DateTime.saturday,
                          onTap: () =>
                              state.setFirstDayOfWeek(DateTime.saturday),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _LangOption(
                          label: s.sunday,
                          selected: state.firstDayOfWeek == DateTime.sunday,
                          onTap: () => state.setFirstDayOfWeek(DateTime.sunday),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _LangOption(
                          label: s.monday,
                          selected: state.firstDayOfWeek == DateTime.monday,
                          onTap: () => state.setFirstDayOfWeek(DateTime.monday),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.dayResetHourLabel,
                              style: TextStyle(
                                color: palette.textPrimary,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              s.dayResetHourDesc,
                              style: TextStyle(
                                color: palette.textSecondary,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      DropdownButton<int>(
                        value: state.dayResetHour,
                        dropdownColor: palette.cardElevated,
                        underline: const SizedBox.shrink(),
                        items: List.generate(7, (h) {
                          return DropdownMenuItem(
                            value: h,
                            child: Text(s.formatTime(h, 0)),
                          );
                        }),
                        onChanged: (v) {
                          if (v != null) state.setDayResetHour(v);
                        },
                      ),
                    ],
                  ),
                  const Divider(height: 16),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: state.vacationModeEnabled,
                    activeThumbColor: const Color(0xFF56CCF2),
                    onChanged: (v) => state.setVacationMode(v),
                    secondary: const Icon(
                      Icons.beach_access_outlined,
                      color: Color(0xFF56CCF2),
                    ),
                    title: Text(
                      s.vacationModeTitle,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      s.vacationModeDesc,
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                  const Divider(height: 12),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: state.showFocusCard,
                    activeThumbColor: palette.tealAccent,
                    onChanged: state.setShowFocusCard,
                    title: Text(
                      s.showFocusCard,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: state.showTodosCard,
                    activeThumbColor: palette.tealAccent,
                    onChanged: state.setShowTodosCard,
                    title: Text(
                      s.showTodosCard,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(
                      Icons.vibration_rounded,
                      color: state.hapticsEnabled
                          ? palette.tealAccent
                          : palette.textMuted,
                    ),
                    value: state.hapticsEnabled,
                    activeThumbColor: palette.tealAccent,
                    onChanged: state.setHapticsEnabled,
                    title: Text(
                      s.hapticsLabel,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      s.hapticsDesc,
                      style: TextStyle(
                        color: palette.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  if (state.hapticsEnabled)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Wrap(
                        spacing: 6,
                        children: HapticStrength.values.map((st) {
                          return ChoiceChip(
                            label: Text(_hapticLabel(st, state.isAr)),
                            selected: state.hapticStrength == st,
                            onSelected: (_) => state.setHapticStrength(st),
                          );
                        }).toList(),
                      ),
                    ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(
                      state.soundEnabled
                          ? Icons.volume_up_rounded
                          : Icons.volume_off_rounded,
                      color: state.soundEnabled
                          ? palette.tealAccent
                          : palette.textMuted,
                    ),
                    value: state.soundEnabled,
                    activeThumbColor: palette.tealAccent,
                    onChanged: state.setSoundEnabled,
                    title: Text(
                      s.soundLabel,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (state.soundEnabled)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Wrap(
                        spacing: 6,
                        children: TickSoundStyle.values.map((st) {
                          return ChoiceChip(
                            label: Text(_tickLabel(st, state.isAr)),
                            selected: state.tickSoundStyle == st,
                            onSelected: (_) => state.setTickSoundStyle(st),
                          );
                        }).toList(),
                      ),
                    ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(
                      Icons.celebration_rounded,
                      color: state.celebrationEnabled
                          ? palette.warning
                          : palette.textMuted,
                    ),
                    value: state.celebrationEnabled,
                    activeThumbColor: palette.tealAccent,
                    onChanged: state.setCelebrationEnabled,
                    title: Text(
                      s.celebrationLabel,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      s.celebrationDesc,
                      style: TextStyle(
                        color: palette.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(
                      Icons.volume_down_rounded,
                      color: state.volumeButtonCounting
                          ? palette.tealAccent
                          : palette.textMuted,
                    ),
                    value: state.volumeButtonCounting,
                    activeThumbColor: palette.tealAccent,
                    onChanged: state.setVolumeButtonCounting,
                    title: Text(
                      s.volumeCountingLabel,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      state.volumeButtonCounting
                          ? s.volumeCountingOn
                          : s.volumeCountingOff,
                      style: TextStyle(
                        color: palette.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(
                      Icons.brightness_high_rounded,
                      color: state.keepScreenOn
                          ? palette.tealAccent
                          : palette.textMuted,
                    ),
                    value: state.keepScreenOn,
                    activeThumbColor: palette.tealAccent,
                    onChanged: state.setKeepScreenOn,
                    title: Text(
                      s.keepScreenOnLabel,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      state.keepScreenOn
                          ? s.keepScreenOnEnabled
                          : s.keepScreenOnDisabled,
                      style: TextStyle(
                        color: palette.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const Divider(height: 12),
                  Text(
                    s.hiddenCategoriesLabel,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: state.allUsedCategories.map((cat) {
                      final isHidden = state.hiddenCategories.contains(cat);
                      return FilterChip(
                        label: Text(s.categoryName(cat)),
                        selected: isHidden,
                        selectedColor: palette.danger.withValues(alpha: 0.20),
                        onSelected: (_) => state.toggleHiddenCategory(cat),
                      );
                    }).toList(),
                  ),
                  const Divider(height: 16),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: state.freezeQuotaEnabled,
                    activeThumbColor: const Color(0xFF56CCF2),
                    onChanged: state.setFreezeQuotaEnabled,
                    secondary: const Icon(
                      Icons.ac_unit_rounded,
                      color: Color(0xFF56CCF2),
                    ),
                    title: Text(
                      s.freezeQuota,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      state.freezeQuotaEnabled
                          ? s.freezeRemaining(
                              state.freezesLeftInMonth(DateTime.now()),
                              state.monthlyFreezeLimit,
                            )
                          : s.freezeQuotaDesc,
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  if (state.freezeQuotaEnabled)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        IconButton.filledTonal(
                          onPressed: state.monthlyFreezeLimit > 1
                              ? () => state.setMonthlyFreezeLimit(
                                    state.monthlyFreezeLimit - 1,
                                  )
                              : null,
                          icon: const Icon(Icons.remove_rounded, size: 18),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Text(
                            '${state.monthlyFreezeLimit}',
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        IconButton.filledTonal(
                          onPressed: state.monthlyFreezeLimit < 15
                              ? () => state.setMonthlyFreezeLimit(
                                    state.monthlyFreezeLimit + 1,
                                  )
                              : null,
                          icon: const Icon(Icons.add_rounded, size: 18),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

      ],
      if (section == SettingsSection.security) ...[
          // --- Security & PIN Lock + Biometrics + Auto-Lock ---
          _SectionLabel(s.security),
          Material(
            color: palette.cardBg,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  value: state.hasPinLock,
                  activeThumbColor: palette.tealAccent,
                  secondary: Icon(
                    Icons.lock_outline_rounded,
                    color: state.hasPinLock
                        ? palette.tealAccent
                        : palette.textMuted,
                  ),
                  title: Text(
                    s.appLock,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  subtitle: Text(
                    s.appLockDesc,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                  onChanged: (enable) async {
                    if (enable) {
                      await Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (ctx) => PinLockScreen(
                            mode: PinLockMode.create,
                            onPinCreated: (pin) async {
                              await state.setPinCode(pin);
                              if (ctx.mounted) {
                                Navigator.of(ctx).pop();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(s.pinEnabled)),
                                );
                              }
                            },
                          ),
                        ),
                      );
                    } else {
                      await state.setPinCode(null);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(s.pinDisabled)),
                        );
                      }
                    }
                  },
                ),
                if (state.hasPinLock) ...[
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  SwitchListTile.adaptive(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14),
                    value: state.biometricsEnabled,
                    activeThumbColor: palette.tealAccent,
                    onChanged: state.setBiometricsEnabled,
                    secondary: Icon(
                      Icons.fingerprint_rounded,
                      color: palette.tealAccent,
                    ),
                    title: Text(
                      s.biometrics,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      s.biometricsDesc,
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  SwitchListTile.adaptive(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14),
                    value: state.autoLockOnBackground,
                    activeThumbColor: palette.tealAccent,
                    onChanged: state.setAutoLockOnBackground,
                    secondary: Icon(
                      Icons.phonelink_lock_rounded,
                      color: palette.primaryAccent,
                    ),
                    title: Text(
                      s.autoLock,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      s.autoLockDesc,
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    leading: Icon(
                      Icons.password_rounded,
                      color: palette.primaryAccent,
                    ),
                    title: Text(
                      s.changePin,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: palette.textMuted,
                    ),
                    onTap: () async {
                      await Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (ctx) => PinLockScreen(
                            mode: PinLockMode.create,
                            onPinCreated: (pin) async {
                              await state.setPinCode(pin);
                              if (ctx.mounted) {
                                Navigator.of(ctx).pop();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(s.pinEnabled)),
                                );
                              }
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),

      ],
      if (section == SettingsSection.notifications) ...[
          // --- Daily Summary Notifications (Customizable times) ---
          _SectionLabel(s.notifications),
          Material(
            color: palette.cardBg,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Column(
                children: [
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: state.morningSummaryEnabled,
                    activeThumbColor: palette.tealAccent,
                    onChanged: state.setMorningSummary,
                    secondary: Icon(
                      Icons.wb_twilight_rounded,
                      color: palette.warning,
                    ),
                    title: Text(
                      s.morningSummary,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    subtitle: GestureDetector(
                      onTap: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay(
                            hour: state.morningHour,
                            minute: state.morningMinute,
                          ),
                        );
                        if (picked != null) {
                          await state.setMorningTime(picked.hour, picked.minute);
                        }
                      },
                      child: Text(
                        '${s.formatTime(state.morningHour, state.morningMinute)} · ${s.changeTime}',
                        style: TextStyle(
                          color: palette.tealAccent,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const Divider(height: 6),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: state.eveningSummaryEnabled,
                    activeThumbColor: palette.tealAccent,
                    onChanged: state.setEveningSummary,
                    secondary: Icon(
                      Icons.notifications_active_outlined,
                      color: palette.tealAccent,
                    ),
                    title: Text(
                      s.eveningSummary,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    subtitle: GestureDetector(
                      onTap: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay(
                            hour: state.eveningHour,
                            minute: state.eveningMinute,
                          ),
                        );
                        if (picked != null) {
                          await state.setEveningTime(picked.hour, picked.minute);
                        }
                      },
                      child: Text(
                        '${s.formatTime(state.eveningHour, state.eveningMinute)} · ${s.changeTime}',
                        style: TextStyle(
                          color: palette.tealAccent,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const Divider(height: 10),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: state.quietHoursEnabled,
                    activeThumbColor: palette.primaryAccent,
                    onChanged: (v) => state.setQuietHours(enabled: v),
                    secondary: Icon(
                      Icons.bedtime_outlined,
                      color: palette.primaryAccent,
                    ),
                    title: Text(
                      s.quietHoursLabel,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    subtitle: Text(
                      state.quietHoursEnabled
                          ? '${s.formatTime(state.quietStartHour, 0)} → ${s.formatTime(state.quietEndHour, 0)}'
                          : s.quietHoursDesc,
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  if (state.quietHoursEnabled)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime:
                                  TimeOfDay(hour: state.quietStartHour, minute: 0),
                            );
                            if (picked != null) {
                              await state.setQuietHours(startHour: picked.hour);
                            }
                          },
                          child: Text(s.formatTime(state.quietStartHour, 0)),
                        ),
                        const Text('→'),
                        TextButton(
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime:
                                  TimeOfDay(hour: state.quietEndHour, minute: 0),
                            );
                            if (picked != null) {
                              await state.setQuietHours(endHour: picked.hour);
                            }
                          },
                          child: Text(s.formatTime(state.quietEndHour, 0)),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

      ],
      if (section == SettingsSection.dataBackup) ...[
          // --- Offline Data, Trash, Auto Backup, CSV & Encrypted JSON Backup ---
          _SectionLabel(s.dataBackup),
          Material(
            color: palette.cardBg,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                // Recently Deleted Trash row
                ListTile(
                  leading: Icon(
                    Icons.delete_sweep_outlined,
                    color: palette.danger,
                  ),
                  title: Text(
                    s.trashTitle,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    '${state.trashItems.length}',
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: palette.textMuted,
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => TrashScreen(state: state),
                    ),
                  ),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                // Auto Local Backup row with preview & restore
                ListTile(
                  leading: Icon(
                    Icons.backup_outlined,
                    color: palette.tealAccent,
                  ),
                  title: Text(
                    s.autoBackupTitle,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    lastBackupText,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  trailing: Wrap(
                    spacing: 2,
                    children: [
                      TextButton(
                        onPressed: () async {
                          await state.performAutoBackup();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context)
                              ..clearSnackBars()
                              ..showSnackBar(
                                SnackBar(
                                  duration: const Duration(seconds: 3),
                                  persist: false,
                                  content: Text(s.autoBackupDone),
                                ),
                              );
                          }
                        },
                        child: Text(s.backupNow),
                      ),
                    ],
                  ),
                  onTap: () => _previewAndRestoreAutoBackup(context),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: Icon(
                    Icons.table_chart_outlined,
                    color: palette.warning,
                  ),
                  title: Text(
                    s.exportCsv,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    s.exportCsvDesc,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: palette.textMuted,
                  ),
                  onTap: () => _exportCsvFile(context),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: Icon(
                    Icons.ios_share_rounded,
                    color: palette.tealAccent,
                  ),
                  title: Text(
                    s.exportFile,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    s.exportJsonDesc,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: palette.textMuted,
                  ),
                  onTap: () => _exportJsonFile(context),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: Icon(
                    Icons.folder_open_rounded,
                    color: palette.primaryAccent,
                  ),
                  title: Text(
                    s.importFile,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    s.importJsonDesc,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: palette.textMuted,
                  ),
                  onTap: () => _importJsonFile(context),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: Icon(
                    Icons.copy_all_rounded,
                    color: palette.textSecondary,
                  ),
                  title: Text(
                    s.copyPasteBackup,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: palette.textMuted,
                  ),
                  onTap: () => _showCopyPasteChoice(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          const SizedBox(height: 18),
          // --- Google Drive Full Cloud Backup (appDataFolder) ---
          _SectionLabel(
            s.isAr ? 'النسخ السحابي الكامل (Google Drive)' : 'Google Drive Cloud Backup',
          ),
          Material(
            color: palette.cardBg,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                  value: state.driveBackupEnabled,
                  activeThumbColor: palette.tealAccent,
                  onChanged: state.setDriveBackupEnabled,
                  secondary: Icon(
                    Icons.cloud_sync_outlined,
                    color: palette.tealAccent,
                  ),
                  title: Text(
                    s.isAr
                        ? 'نسخ تلقائي إلى Google Drive'
                        : 'Auto-backup to Google Drive',
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    state.driveBackupLastStatus.isNotEmpty
                        ? state.driveBackupLastStatus
                        : (s.isAr
                            ? 'يحفظ كل البيانات في مجلد التطبيق المخفي (appDataFolder) مع توفير الباقة'
                            : 'Saves full backup inside hidden appDataFolder with hash dedup'),
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                if (state.driveAccountEmail != null &&
                    state.driveAccountEmail!.isNotEmpty)
                  ListTile(
                    leading: Icon(
                      Icons.verified_user_rounded,
                      color: palette.tealAccent,
                    ),
                    title: Text(
                      state.driveAccountEmail!,
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    subtitle: Text(
                      s.isAr
                          ? 'متصل بحساب Google · تجديد التوكن تلقائي'
                          : 'Connected · auto-refreshing token',
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    trailing: TextButton(
                      onPressed: () async {
                        await state.signOutDrive();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context)
                            ..clearSnackBars()
                            ..showSnackBar(
                              SnackBar(
                                duration: const Duration(seconds: 3),
                                persist: false,
                                content: Text(
                                  s.isAr
                                      ? 'تم تسجيل الخروج من Google Drive'
                                      : 'Signed out of Google Drive',
                                ),
                              ),
                            );
                        }
                      },
                      child: Text(s.isAr ? 'خروج' : 'Sign out'),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () async {
                          final res = await state.signInDriveWithGoogle();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context)
                              ..clearSnackBars()
                              ..showSnackBar(
                                SnackBar(
                                  duration: const Duration(seconds: 3),
                                  persist: false,
                                  content: Text(res.message),
                                ),
                              );
                          }
                        },
                        icon: const Icon(Icons.login_rounded, size: 20),
                        label: Text(
                          s.isAr
                              ? 'تسجيل الدخول بـ Google (ضغطة واحدة)'
                              : 'Sign in with Google (One-Tap)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  dense: true,
                  leading: Icon(
                    Icons.key_rounded,
                    size: 18,
                    color: state.driveBackupToken.isNotEmpty
                        ? palette.tealAccent
                        : palette.textMuted,
                  ),
                  title: Text(
                    s.isAr
                        ? 'خيار متقدم: رمز يدوي (Token)'
                        : 'Advanced: Manual OAuth Token',
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                    ),
                  ),
                  subtitle: state.driveBackupToken.isNotEmpty
                      ? Text(
                          '••••••••${state.driveBackupToken.length >= 4 ? state.driveBackupToken.substring(state.driveBackupToken.length - 4) : ""}',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            color: palette.textMuted,
                            fontSize: 11.5,
                          ),
                        )
                      : null,
                  onTap: () => _showFullDriveTokenDialog(context),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () async {
                            final ok = await state.backupAllToDriveNow(force: true);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context)
                                ..clearSnackBars()
                                ..showSnackBar(
                                  SnackBar(
                                    duration: const Duration(seconds: 3),
                                    persist: false,
                                    content: Text(
                                      state.driveBackupLastStatus.isNotEmpty
                                          ? state.driveBackupLastStatus
                                          : (ok ? s.autoBackupDone : s.importFailed),
                                    ),
                                  ),
                                );
                            }
                          },
                          icon: const Icon(Icons.cloud_upload_rounded, size: 18),
                          label: Text(
                            s.isAr ? 'نسخ الآن' : 'Backup Now',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final ok = await state.restoreAllFromDrive();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context)
                                ..clearSnackBars()
                                ..showSnackBar(
                                  SnackBar(
                                    duration: const Duration(seconds: 3),
                                    persist: false,
                                    content: Text(
                                      ok
                                          ? s.importSuccess
                                          : (s.isAr
                                              ? 'لم يتم العثور على نسخة على Drive أو الرمز غير صالح'
                                              : 'No backup found on Drive or invalid token'),
                                    ),
                                  ),
                                );
                            }
                          },
                          icon: const Icon(Icons.cloud_download_rounded, size: 18),
                          label: Text(
                            s.isAr ? 'استرجاع الكل' : 'Restore All',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
      if (section == SettingsSection.weatherPrayer) ...[
          // --- Weather & Prayer Times (Egypt) ---
          _SectionLabel(s.cityLabel),
          Builder(builder: (context) {
            final city = state.currentCity;
            final weather = state.cachedWeather;
            final schedule = PrayerTimesCalculator.calculate(
              date: DateTime.now(),
              city: city,
            );
            String fmt((int, int) t) => s.formatTime(t.$1, t.$2);
            return Material(
              color: palette.cardBg,
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          color: palette.tealAccent,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: city.id,
                              isExpanded: true,
                              dropdownColor: palette.cardElevated,
                              items: kEgyptCities
                                  .map(
                                    (c) => DropdownMenuItem<String>(
                                      value: c.id,
                                      child: Text(
                                        c.name(state.isAr),
                                        style: TextStyle(
                                          color: palette.textPrimary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (id) {
                                if (id != null) state.setCityId(id);
                              },
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: s.weatherRefreshTooltip,
                          onPressed: state.weatherLoading
                              ? null
                              : () => state.refreshWeather(force: true),
                          icon: state.weatherLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Icon(
                                  Icons.refresh_rounded,
                                  color: palette.tealAccent,
                                ),
                        ),
                      ],
                    ),
                    const Divider(height: 12),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      value: state.weatherEnabled,
                      activeThumbColor: palette.tealAccent,
                      onChanged: state.setWeatherEnabled,
                      secondary: Icon(
                        weather?.icon ?? Icons.wb_sunny_outlined,
                        color: palette.warning,
                      ),
                      title: Text(
                        s.weatherEnabledLabel,
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 14.5,
                        ),
                      ),
                      subtitle: Text(
                        weather != null
                            ? '${weather.temperatureC.round()}°C · ${weather.label(state.isAr)}'
                            : s.weatherOffline,
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const Divider(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final key in PrayerKey.values)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: palette.scaffoldBg,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${key.label(state.isAr)} ${fmt(schedule.timeFor(key))}',
                              style: TextStyle(
                                color: palette.textSecondary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 18),

      ],
      if (section == SettingsSection.do7aSync) ...[
          // --- Do7a Hub One-Way Summary Push ---
          _SectionLabel(s.do7aSectionTitle),
          Material(
            color: palette.cardBg,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                // Status summary header
                ListTile(
                  leading: Icon(
                    Icons.sync_rounded,
                    color: state.do7aLastHash != null
                        ? palette.tealAccent
                        : palette.textMuted,
                  ),
                  title: Text(
                    state.do7aLastSyncIso != null
                        ? s.do7aLastSyncAt(state.do7aLastSyncIso!)
                        : s.do7aLastSyncNever,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    [
                      if (state.do7aLastStatus.isNotEmpty) state.do7aLastStatus,
                      if (state.do7aLastHash != null &&
                          state.do7aLastHash!.length >= 8)
                        'SHA-256: ${state.do7aLastHash!.substring(0, 8)}…',
                    ].join(' · '),
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  trailing: FilledButton.tonal(
                    onPressed: () async {
                      final res = await state.syncToDo7aHub();
                      if (context.mounted) {
                        final msg = switch (res.status) {
                          Do7aSyncStatus.skippedUnchanged =>
                            state.do7aLastStatus,
                          Do7aSyncStatus.synced => state.do7aLastStatus,
                          Do7aSyncStatus.missingFolder => state.do7aLastStatus,
                          Do7aSyncStatus.missingDriveToken =>
                            state.do7aLastStatus,
                          _ => state.do7aLastStatus,
                        };
                        ScaffoldMessenger.of(context)
                          ..clearSnackBars()
                          ..showSnackBar(
                            SnackBar(
                              duration: const Duration(seconds: 3),
                              persist: false,
                              content: Text(msg),
                            ),
                          );
                      }
                    },
                    child: Text(s.do7aSyncNow),
                  ),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                // Local SAF folder picker
                ListTile(
                  leading: Icon(
                    Icons.create_new_folder_outlined,
                    color: palette.tealAccent,
                  ),
                  title: Text(
                    s.do7aLocalFolder,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    state.do7aSafFolderName ?? s.do7aNoFolder,
                    style: TextStyle(
                      color: state.do7aSafFolderName != null
                          ? palette.tealAccent
                          : palette.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                  trailing: TextButton(
                    onPressed: () async {
                      await state.pickDo7aSafFolder();
                    },
                    child: Text(
                      state.do7aSafFolderName == null
                          ? s.do7aPickFolder
                          : s.do7aChangeFolder,
                    ),
                  ),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                // Google Drive WorkManager auto-sync
                SwitchListTile.adaptive(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                  value: state.do7aCloudEnabled,
                  activeThumbColor: palette.primaryAccent,
                  onChanged: state.setDo7aCloudEnabled,
                  secondary: Icon(
                    Icons.cloud_upload_outlined,
                    color: palette.primaryAccent,
                  ),
                  title: Text(
                    s.do7aCloudSync,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    s.do7aCloudSyncDesc,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
                if (state.do7aCloudEnabled) ...[
                  SwitchListTile.adaptive(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14),
                    value: state.do7aUseAppDataFolder,
                    activeThumbColor: palette.tealAccent,
                    onChanged: state.setDo7aUseAppDataFolder,
                    title: Text(
                      s.do7aUseAppData,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  ListTile(
                    leading: Icon(
                      Icons.key_outlined,
                      color: state.do7aDriveToken.isNotEmpty
                          ? palette.tealAccent
                          : palette.textMuted,
                    ),
                    title: Text(
                      s.do7aTokenLabel,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      state.do7aDriveToken.isNotEmpty
                          ? '••••••••${state.do7aDriveToken.length >= 4 ? state.do7aDriveToken.substring(state.do7aDriveToken.length - 4) : ""}'
                          : s.do7aTokenHint,
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    onTap: () => _showDriveTokenDialog(context),
                  ),
                ],
                const Divider(height: 1, indent: 16, endIndent: 16),
                SwitchListTile.adaptive(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                  value: state.do7aIncludeExtended,
                  activeThumbColor: palette.tealAccent,
                  onChanged: state.setDo7aIncludeExtended,
                  title: Text(
                    s.do7aExtendedToggle,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    s.do7aExtendedDesc,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 11.5,
                    ),
                  ),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                // Share / Copy habits360_summary.json
                ListTile(
                  leading: Icon(
                    Icons.share_outlined,
                    color: palette.warning,
                  ),
                  title: Text(
                    s.do7aShareSummary,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: IconButton(
                    tooltip: s.do7aCopySummary,
                    icon: Icon(Icons.copy_rounded, color: palette.textSecondary),
                    onPressed: () async {
                      final json = state.buildDo7aSummary().toPrettyJson();
                      await Clipboard.setData(ClipboardData(text: json));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context)
                          ..clearSnackBars()
                          ..showSnackBar(
                            SnackBar(
                              duration: const Duration(seconds: 3),
                              persist: false,
                              content: Text(s.do7aSummaryCopied),
                            ),
                          );
                      }
                    },
                  ),
                  onTap: () => _shareDo7aSummaryFile(context),
                ),
              ],
            ),
          ),
      ],
    ];
  }

  Future<void> _showDriveTokenDialog(BuildContext context) async {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final controller = TextEditingController(text: state.do7aDriveToken);
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: palette.cardBg,
        title: Text(
          s.do7aTokenLabel,
          style: TextStyle(color: palette.textPrimary, fontSize: 16),
        ),
        content: TextField(
          controller: controller,
          maxLines: 3,
          style: TextStyle(
            color: palette.textPrimary,
            fontFamily: 'monospace',
            fontSize: 12,
          ),
          decoration: InputDecoration(
            hintText: s.do7aTokenHint,
            hintStyle: TextStyle(color: palette.textMuted),
            filled: true,
            fillColor: palette.scaffoldBg,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.save),
          ),
        ],
      ),
    );
    if (saved == true) {
      await state.setDo7aDriveToken(controller.text);
    }
    controller.dispose();
  }

  Future<void> _showFullDriveTokenDialog(BuildContext context) async {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final controller = TextEditingController(text: state.driveBackupToken);
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: palette.cardBg,
        title: Text(
          s.isAr ? 'رمز حساب Google Drive' : 'Google Drive Access Token',
          style: TextStyle(color: palette.textPrimary, fontSize: 16),
        ),
        content: TextField(
          controller: controller,
          maxLines: 3,
          style: TextStyle(
            color: palette.textPrimary,
            fontFamily: 'monospace',
            fontSize: 12,
          ),
          decoration: InputDecoration(
            hintText: s.isAr
                ? 'ألصق OAuth token بصلاحية drive.appdata'
                : 'Paste OAuth token with drive.appdata scope',
            hintStyle: TextStyle(color: palette.textMuted),
            filled: true,
            fillColor: palette.scaffoldBg,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.save),
          ),
        ],
      ),
    );
    if (saved == true) {
      await state.setDriveBackupToken(controller.text);
    }
    controller.dispose();
  }

  Future<void> _shareDo7aSummaryFile(BuildContext context) async {
    final s = AppStrings.of(context);
    final jsonText = state.buildDo7aSummary().toPrettyJson();
    if (kIsWeb) {
      await Clipboard.setData(ClipboardData(text: jsonText));
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              duration: const Duration(seconds: 3),
              persist: false,
              content: Text(s.do7aSummaryCopied),
            ),
          );
      }
      return;
    }
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/${Do7aSummary.fileName}');
      await file.writeAsString(jsonText);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/json')],
          subject: Do7aSummary.fileName,
        ),
      );
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: jsonText));
    }
  }

  Future<void> _exportCsvFile(BuildContext context) async {
    final csv = state.exportCsvReport(DateTime.now());
    if (kIsWeb) {
      await Clipboard.setData(ClipboardData(text: csv));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.of(context).copiedToClipboard)),
        );
      }
      return;
    }
    try {
      final dir = await getTemporaryDirectory();
      final stamp = DateTime.now().toIso8601String().split('T').first;
      final file = File('${dir.path}/habits_report_$stamp.csv');
      await file.writeAsString(csv);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'text/csv')],
          subject: 'Habit360 Monthly Report',
        ),
      );
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: csv));
    }
  }

  Future<void> _previewAndRestoreAutoBackup(BuildContext context) async {
    final s = AppStrings.of(context);
    final palette = context.palette;
    final preview = await state.previewAutoBackup();
    if (!context.mounted) return;
    if (preview == null) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 3),
            persist: false,
            content: Text(s.autoBackupNever),
          ),
        );
      return;
    }
    final dateStr = preview.exportedAt?.split('T').first ?? '—';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: palette.cardBg,
        title: Text(s.autoBackupTitle, style: TextStyle(color: palette.textPrimary)),
        content: Text(
          '${s.lastBackupLabel(dateStr)}\n${s.navHabits}: ${preview.habitCount} · ${s.todosTitle}: ${preview.todoCount}',
          style: TextStyle(color: palette.textSecondary, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.restoreAutoBackupBtn),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      final ok = await state.restoreAutoBackup();
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              duration: const Duration(seconds: 3),
              persist: false,
              content: Text(ok ? s.importSuccess : s.importFailed),
            ),
          );
      }
    }
  }

  Future<String?> _askPasswordDialog(
    BuildContext context, {
    required String title,
    required String hint,
  }) async {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: palette.cardBg,
        title: Text(title, style: TextStyle(color: palette.textPrimary, fontSize: 16)),
        content: TextField(
          controller: controller,
          obscureText: true,
          style: TextStyle(color: palette.textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: palette.textMuted),
            filled: true,
            fillColor: palette.scaffoldBg,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(''),
            child: Text(s.t('Skip', 'بدون')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: Text(s.save),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _exportJsonFile(BuildContext context) async {
    final s = AppStrings.of(context);
    final password = await _askPasswordDialog(
      context,
      title: s.encryptBackupTitle,
      hint: s.passwordHint,
    );
    if (password == null || !context.mounted) return;
    final jsonText = state.exportBackupJson(
      password: password.isEmpty ? null : password,
    );
    if (kIsWeb) {
      await _showExportDialog(context);
      return;
    }
    try {
      final dir = await getTemporaryDirectory();
      final stamp = DateTime.now().toIso8601String().split('T').first;
      final file = File('${dir.path}/habits_backup_$stamp.json');
      await file.writeAsString(jsonText);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/json')],
          subject: 'Habit360 Personal Backup',
        ),
      );
    } catch (_) {
      if (context.mounted) {
        await _showExportDialog(context);
      }
    }
  }

  Future<void> _importJsonFile(BuildContext context) async {
    final s = AppStrings.of(context);
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (files.isEmpty) return;
      final raw = await files.first.xFile.readAsString();
      final preview = state.previewBackupJson(raw);
      String? password;
      if (preview?.isEncrypted == true && context.mounted) {
        password = await _askPasswordDialog(
          context,
          title: s.enterPasswordTitle,
          hint: s.passwordHint,
        );
        if (password == null || password.isEmpty) return;
      }
      final ok = await state.importBackupJson(raw, password: password);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              duration: const Duration(seconds: 3),
              persist: false,
              content: Text(ok ? s.importSuccess : s.importFailed),
            ),
          );
      }
    } catch (_) {
      if (context.mounted) {
        await _showImportDialog(context);
      }
    }
  }

  Future<void> _showCopyPasteChoice(BuildContext context) async {
    final s = AppStrings.of(context);
    final palette = context.palette;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.upload_file_rounded, color: palette.tealAccent),
              title: Text(s.exportJson,
                  style: TextStyle(color: palette.textPrimary)),
              onTap: () {
                Navigator.of(ctx).pop();
                _showExportDialog(context);
              },
            ),
            ListTile(
              leading: Icon(Icons.download_for_offline_outlined,
                  color: palette.primaryAccent),
              title: Text(s.importJson,
                  style: TextStyle(color: palette.textPrimary)),
              onTap: () {
                Navigator.of(ctx).pop();
                _showImportDialog(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showExportDialog(BuildContext context) async {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final jsonText = state.exportBackupJson();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: palette.cardBg,
        title: Text(
          s.exportJson,
          style: TextStyle(color: palette.textPrimary),
        ),
        content: SizedBox(
          width: double.maxFinite,
          height: 260,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: palette.scaffoldBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: SingleChildScrollView(
              child: SelectableText(
                jsonText,
                style: TextStyle(
                  color: palette.textSecondary,
                  fontFamily: 'monospace',
                  fontSize: 11.5,
                ),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(s.close),
          ),
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: jsonText));
              if (ctx.mounted) {
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(s.copiedToClipboard)),
                );
              }
            },
            icon: const Icon(Icons.copy_rounded, size: 17),
            label: Text(s.copy),
          ),
        ],
      ),
    );
  }

  Future<void> _showImportDialog(BuildContext context) async {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final controller = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: palette.cardBg,
        title: Text(
          s.importJson,
          style: TextStyle(color: palette.textPrimary),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: TextField(
            controller: controller,
            maxLines: 8,
            style: TextStyle(
              color: palette.textPrimary,
              fontFamily: 'monospace',
              fontSize: 12,
            ),
            decoration: InputDecoration(
              hintText: s.pasteJsonHint,
              hintStyle: TextStyle(color: palette.textMuted),
              filled: true,
              fillColor: palette.scaffoldBg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () async {
              final ok = await state.importBackupJson(controller.text.trim());
              if (ctx.mounted) {
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(ok ? s.importSuccess : s.importFailed),
                  ),
                );
              }
            },
            child: Text(s.restore),
          ),
        ],
      ),
    );
    controller.dispose();
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4, right: 4),
      child: Text(
        label,
        style: TextStyle(
          color: palette.textSecondary,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }
}

class _LangOption extends StatelessWidget {
  const _LangOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 11),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? palette.primaryAccent : palette.scaffoldBg,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: selected ? Colors.white : palette.textPrimary,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _SettingsCategory {
  const _SettingsCategory({
    required this.section,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.keywords,
  });

  final SettingsSection section;
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String keywords;
}
