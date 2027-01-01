import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'screens/home_shell.dart';
import 'screens/pin_lock_screen.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';
import 'models/habit.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  try {
    await state.load();
  } catch (_) {}
  runApp(HabitTrackerApp(state: state));
}

class HabitTrackerApp extends StatefulWidget {
  const HabitTrackerApp({super.key, required this.state});

  final AppState state;

  @override
  State<HabitTrackerApp> createState() => _HabitTrackerAppState();
}

class _HabitTrackerAppState extends State<HabitTrackerApp>
    with WidgetsBindingObserver {
  late bool _unlocked;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _unlocked = !widget.state.hasPinLock;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
    if (lifecycleState == AppLifecycleState.resumed) {
      // Apply any quick-complete taps made on the Android home widget while backgrounded
      widget.state.applyPendingWidgetCompletions();
    } else if (lifecycleState == AppLifecycleState.paused) {
      // Hash-gated one-way summary push (0 KB if unchanged, WorkManager queues Drive if online)
      widget.state.syncToDo7aHub();
      if (widget.state.hasPinLock && widget.state.autoLockOnBackground) {
        if (mounted && _unlocked) {
          setState(() => _unlocked = false);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final palette = AppPalette.ofMode(state.themeMode);
        final isDarkStatusBar =
            !palette.isLight || state.starryNightEnabled || state.liveWeatherBgEnabled;

        SystemChrome.setSystemUIOverlayStyle(
          SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness:
                isDarkStatusBar ? Brightness.light : Brightness.dark,
            systemNavigationBarColor: palette.navBarBg,
            systemNavigationBarIconBrightness:
                palette.isLight ? Brightness.dark : Brightness.light,
          ),
        );

        final showLock = state.hasPinLock && !_unlocked;

        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: state.isAr ? 'عاداتي' : 'Habit360 Personal',
          theme: buildAppTheme(
            state.themeMode,
            customAccentValue: state.customAccentValue,
          ),
          locale: state.locale,
          supportedLocales: const [
            Locale('ar'),
            Locale('en'),
          ],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            return MediaQuery(
              data: mq.copyWith(
                textScaler: TextScaler.linear(state.fontScale.factor),
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: showLock
              ? PinLockScreen(
                  mode: PinLockMode.unlock,
                  expectedPin: state.pinCode,
                  biometricsEnabled: state.biometricsEnabled,
                  onUnlocked: () => setState(() => _unlocked = true),
                )
              : HomeShell(state: state),
        );
      },
    );
  }
}
