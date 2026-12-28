import 'package:material_ui/material_ui.dart';
import '../data/home_widget_service.dart';
import '../l10n/app_strings.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'focus_screen.dart';
import 'habits_screen.dart';
import 'new_habit_hub_screen.dart';
import 'settings_screen.dart';
import 'statistics_screen.dart';
import 'today_screen.dart';
import 'todos_screen.dart';

/// Main shell with customizable bottom navigation bar, centered periwinkle '+'
/// button, tablet NavigationRail (>= 800dp), and App Shortcut launch routing.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.state});

  final AppState state;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  String _activeTabId = 'today';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleLaunchShortcut());
  }

  Future<void> _handleLaunchShortcut() async {
    final route = await HomeWidgetService.consumeLaunchRoute();
    if (!mounted || route == null) return;
    switch (route) {
      case 'new_habit':
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => NewHabitHubScreen(state: widget.state),
          ),
        );
      case 'focus':
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => FocusScreen(state: widget.state),
          ),
        );
      case 'todos':
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => TodosScreen(state: widget.state),
          ),
        );
    }
  }

  Widget _pageForId(String id) => switch (id) {
        'habits' => HabitsScreen(state: widget.state),
        'stats' => StatisticsScreen(state: widget.state),
        'settings' => SettingsScreen(state: widget.state),
        _ => TodayScreen(state: widget.state),
      };

  (IconData, IconData, String) _metaForId(AppStrings s, String id) =>
      switch (id) {
        'habits' => (
            Icons.grid_view_outlined,
            Icons.grid_view_rounded,
            s.navHabits,
          ),
        'stats' => (
            Icons.bar_chart_outlined,
            Icons.bar_chart_rounded,
            s.navStats,
          ),
        'settings' => (
            Icons.settings_outlined,
            Icons.settings_rounded,
            s.navSettings,
          ),
        _ => (
            Icons.check_circle_outline_rounded,
            Icons.check_circle_rounded,
            s.navToday,
          ),
      };

  void _openNewHabitHub() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NewHabitHubScreen(state: widget.state),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final tabs = widget.state.visibleNavTabs;
    final activeId = tabs.contains(_activeTabId) ? _activeTabId : tabs.first;
    final activeIndex = tabs.indexOf(activeId);
    final isTablet = MediaQuery.sizeOf(context).width >= 800;

    final stack = IndexedStack(
      index: activeIndex,
      children: tabs.map(_pageForId).toList(),
    );

    if (isTablet) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              backgroundColor: palette.navBarBg,
              selectedIndex: activeIndex,
              labelType: NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: FloatingActionButton.small(
                  backgroundColor: palette.primaryAccent,
                  foregroundColor: Colors.white,
                  onPressed: _openNewHabitHub,
                  child: const Icon(Icons.add_rounded),
                ),
              ),
              destinations: tabs.map((id) {
                final (icon, activeIcon, label) = _metaForId(s, id);
                return NavigationRailDestination(
                  icon: Icon(icon),
                  selectedIcon: Icon(activeIcon, color: palette.tealAccent),
                  label: Text(label),
                );
              }).toList(),
              onDestinationSelected: (idx) =>
                  setState(() => _activeTabId = tabs[idx]),
            ),
            const VerticalDivider(width: 1),
            Expanded(child: stack),
          ],
        ),
      );
    }

    final splitIdx = (tabs.length / 2).floor();
    final leftTabs = tabs.take(splitIdx).toList();
    final rightTabs = tabs.skip(splitIdx).toList();

    return Scaffold(
      extendBody: true,
      body: stack,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: palette.navBarBg,
          border: Border(
            top: BorderSide(
              color: palette.divider.withValues(alpha: 0.7),
              width: 0.8,
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 68,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                ...leftTabs.map((id) {
                  final (icon, activeIcon, label) = _metaForId(s, id);
                  return _NavItem(
                    icon: icon,
                    activeIcon: activeIcon,
                    label: label,
                    selected: activeId == id,
                    onTap: () => setState(() => _activeTabId = id),
                  );
                }),
                // Signature centered Habit360 '+' circular button
                GestureDetector(
                  onTap: _openNewHabitHub,
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: palette.primaryAccent,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: palette.primaryAccent.withValues(alpha: 0.42),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                ),
                ...rightTabs.map((id) {
                  final (icon, activeIcon, label) = _metaForId(s, id);
                  return _NavItem(
                    icon: icon,
                    activeIcon: activeIcon,
                    label: label,
                    selected: activeId == id,
                    onTap: () => setState(() => _activeTabId = id),
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = selected ? palette.tealAccent : palette.textMuted;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              selected ? activeIcon : icon,
              color: color,
              size: 24,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
