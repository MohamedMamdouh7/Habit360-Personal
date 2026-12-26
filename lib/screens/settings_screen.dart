import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../data/do7a_sync_service.dart';
import '../data/habit_icons.dart';
import '../l10n/app_strings.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'pin_lock_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);

    final lastBackupText = state.lastAutoBackupIso != null
        ? s.lastBackupLabel(state.lastAutoBackupIso!.split('T').first)
        : s.autoBackupNever;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
        children: [
          Center(
            child: Text(
              s.settings,
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 21,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 20),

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
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // --- Today Screen Customization & First Day of Week ---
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
                  const Divider(height: 12),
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

          // --- Language (Arabic RTL / English LTR) ---
          _SectionLabel(s.language),
          Container(
            padding: const EdgeInsets.all(14),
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
          const SizedBox(height: 18),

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
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // --- Offline Data, Auto Backup, CSV & JSON File Backup ---
          _SectionLabel(s.dataBackup),
          Material(
            color: palette.cardBg,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                // Auto Local Backup row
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
                    spacing: 4,
                    children: [
                      TextButton(
                        onPressed: () async {
                          await state.performAutoBackup();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(s.autoBackupDone)),
                            );
                          }
                        },
                        child: Text(s.backupNow),
                      ),
                    ],
                  ),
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
      ),
    );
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

  Future<void> _exportJsonFile(BuildContext context) async {
    final jsonText = state.exportBackupJson();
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
      final ok = await state.importBackupJson(raw);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ok ? s.importSuccess : s.importFailed)),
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
