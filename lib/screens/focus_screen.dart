import 'dart:async';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../data/device_controls.dart';
import '../l10n/app_strings.dart';
import '../l10n/app_strings_v2.dart';
import '../l10n/app_strings_v3.dart';
import '../models/habit.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

enum _FocusPhase { focus, shortBreak, longBreak }

/// Habit360-inspired Pomodoro Focus Timer with glowing circular ring,
/// session naming, optional linked habit (auto-adds minutes for minute-habits
/// or auto-completes check-off habits), zen mode, Keep Screen On, and stats.
class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key, required this.state});

  final AppState state;

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen> {
  _FocusPhase _phase = _FocusPhase.focus;
  int _focusMinutes = 25;
  final int _shortBreakMinutes = 5;
  final int _longBreakMinutes = 15;

  late int _remainingSeconds;
  Timer? _timer;
  bool _running = false;
  bool _zenMode = false;
  String _sessionName = '';
  String? _linkedHabitId;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = _focusMinutes * 60;
    DeviceControls.setKeepScreenOn(widget.state.keepScreenOn);
  }

  @override
  void dispose() {
    _timer?.cancel();
    DeviceControls.setKeepScreenOn(false);
    super.dispose();
  }

  int get _phaseTotalSeconds => switch (_phase) {
        _FocusPhase.focus => _focusMinutes * 60,
        _FocusPhase.shortBreak => _shortBreakMinutes * 60,
        _FocusPhase.longBreak => _longBreakMinutes * 60,
      };

  void _selectPhase(_FocusPhase phase) {
    _timer?.cancel();
    setState(() {
      _phase = phase;
      _running = false;
      _remainingSeconds = _phaseTotalSeconds;
    });
  }

  void _toggleStartPause() {
    widget.state.triggerHaptic();
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
      return;
    }

    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) async {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        t.cancel();
        setState(() {
          _remainingSeconds = 0;
          _running = false;
        });
        await _onTimerComplete();
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _running = false;
      _remainingSeconds = _phaseTotalSeconds;
    });
  }

  Future<void> _onTimerComplete() async {
    widget.state.triggerHaptic(heavy: true);
    if (widget.state.soundEnabled) {
      try {
        SystemSound.play(SystemSoundType.alert);
      } catch (_) {}
    }
    final s = AppStrings.of(context);
    if (_phase == _FocusPhase.focus) {
      final session = FocusSession(
        id: 'f_${DateTime.now().microsecondsSinceEpoch}',
        label: _sessionName.trim().isEmpty ? s.focusMode : _sessionName.trim(),
        durationMinutes: _focusMinutes,
        completedAt: DateTime.now(),
        linkedHabitId: _linkedHabitId,
      );
      // Automatically adds minutes to minute-quantified habits or marks check-off habits done!
      await widget.state.logFocusSession(session);
    }
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 3),
            persist: false,
            content: Text(s.focusComplete),
          ),
        );
      setState(() => _remainingSeconds = _phaseTotalSeconds);
    }
  }

  Future<void> _editSessionName() async {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final controller = TextEditingController(text: _sessionName);
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: palette.cardBg,
        title: Text(
          s.sessionNameHint,
          style: TextStyle(color: palette.textPrimary, fontSize: 16),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: TextStyle(color: palette.textPrimary),
          decoration: InputDecoration(
            hintText: s.focusMode,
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
      setState(() => _sessionName = controller.text.trim());
    }
    controller.dispose();
  }

  String _formatClock(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m : $s';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final total = math.max(1, _phaseTotalSeconds);
    final progress = (1.0 - (_remainingSeconds / total)).clamp(0.0, 1.0);
    final ringColor = switch (_phase) {
      _FocusPhase.focus => const Color(0xFF38A5FF),
      _FocusPhase.shortBreak => palette.tealAccent,
      _FocusPhase.longBreak => palette.primaryAccent,
    };

    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final activeHabits = widget.state.activeHabits;
        final recent = widget.state.focusSessions.take(6).toList();

        return Scaffold(
          appBar: _zenMode
              ? null
              : AppBar(
                  title: Text(s.focusTitle),
                  leading: IconButton(
                    icon: const Icon(Icons.chevron_left_rounded, size: 28),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  actions: [
                    IconButton(
                      tooltip: s.keepScreenOnLabel,
                      icon: Icon(
                        widget.state.keepScreenOn
                            ? Icons.light_mode_rounded
                            : Icons.bedtime_outlined,
                        color: widget.state.keepScreenOn
                            ? palette.warning
                            : palette.textMuted,
                      ),
                      onPressed: () async {
                        final next = !widget.state.keepScreenOn;
                        await widget.state.setKeepScreenOn(next);
                        await DeviceControls.setKeepScreenOn(next);
                      },
                    ),
                    IconButton(
                      tooltip: s.zenMode,
                      icon: const Icon(Icons.fullscreen_rounded),
                      onPressed: () => setState(() => _zenMode = true),
                    ),
                  ],
                ),
          body: _zenMode
              ? SafeArea(
                  child: Stack(
                    children: [
                      Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_sessionName.isNotEmpty) ...[
                              Text(
                                _sessionName,
                                style: TextStyle(
                                  color: palette.textSecondary,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 24),
                            ],
                            SizedBox(
                              width: 280,
                              height: 280,
                              child: CustomPaint(
                                painter: _PomodoroRingPainter(
                                  progress: progress,
                                  trackColor:
                                      palette.divider.withValues(alpha: 0.4),
                                  primaryColor: ringColor,
                                  secondaryColor: palette.tealAccent,
                                ),
                                child: Center(
                                  child: Text(
                                    _formatClock(_remainingSeconds),
                                    textDirection: TextDirection.ltr,
                                    style: TextStyle(
                                      color: palette.textPrimary,
                                      fontSize: 48,
                                      fontWeight: FontWeight.w800,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 36),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: ringColor,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 36,
                                  vertical: 14,
                                ),
                              ),
                              onPressed: _toggleStartPause,
                              icon: Icon(
                                _running
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                              ),
                              label: Text(_running ? s.pause : s.start),
                            ),
                          ],
                        ),
                      ),
                      PositionedDirectional(
                        top: 12,
                        end: 12,
                        child: IconButton(
                          tooltip: s.exitZenMode,
                          icon: Icon(
                            Icons.fullscreen_exit_rounded,
                            color: palette.textSecondary,
                            size: 28,
                          ),
                          onPressed: () => setState(() => _zenMode = false),
                        ),
                      ),
                    ],
                  ),
                )
              : ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
            children: [
              // Phase switcher
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: palette.cardBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    _PhaseChip(
                      label: s.focusMode,
                      selected: _phase == _FocusPhase.focus,
                      color: const Color(0xFF38A5FF),
                      onTap: () => _selectPhase(_FocusPhase.focus),
                    ),
                    _PhaseChip(
                      label: s.shortBreak,
                      selected: _phase == _FocusPhase.shortBreak,
                      color: palette.tealAccent,
                      onTap: () => _selectPhase(_FocusPhase.shortBreak),
                    ),
                    _PhaseChip(
                      label: s.longBreak,
                      selected: _phase == _FocusPhase.longBreak,
                      color: palette.primaryAccent,
                      onTap: () => _selectPhase(_FocusPhase.longBreak),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Session Name tap target
              Center(
                child: InkWell(
                  onTap: _editSessionName,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Text(
                      _sessionName.isEmpty ? s.sessionNameHint : _sessionName,
                      style: TextStyle(
                        color: _sessionName.isEmpty
                            ? palette.textSecondary
                            : palette.textPrimary,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Concentric Circular Pomodoro Ring (Habit360 signature)
              Center(
                child: SizedBox(
                  width: 248,
                  height: 248,
                  child: CustomPaint(
                    painter: _PomodoroRingPainter(
                      progress: progress,
                      trackColor: palette.divider.withValues(alpha: 0.45),
                      primaryColor: ringColor,
                      secondaryColor: palette.tealAccent,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _formatClock(_remainingSeconds),
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontSize: 40,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.5,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            switch (_phase) {
                              _FocusPhase.focus => s.focusMode,
                              _FocusPhase.shortBreak => s.shortBreak,
                              _FocusPhase.longBreak => s.longBreak,
                            },
                            style: TextStyle(
                              color: ringColor,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Quick duration chips for Focus
              if (_phase == _FocusPhase.focus && !_running)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [15, 25, 45, 60].map((m) {
                    final selected = _focusMinutes == m;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: ChoiceChip(
                        label: Text(s.minutesShort(m)),
                        selected: selected,
                        onSelected: (_) {
                          setState(() {
                            _focusMinutes = m;
                            _remainingSeconds = m * 60;
                          });
                        },
                      ),
                    );
                  }).toList(),
                ),
              const SizedBox(height: 18),

              // Controls
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: _reset,
                    icon: const Icon(Icons.replay_rounded, size: 19),
                    label: Text(s.reset),
                  ),
                  const SizedBox(width: 14),
                  SizedBox(
                    height: 48,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: ringColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: _toggleStartPause,
                      icon: Icon(
                        _running
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        size: 24,
                      ),
                      label: Text(
                        _running ? s.pause : s.start,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // Link to habit dropdown
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: palette.cardBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(Icons.link_rounded, color: palette.tealAccent),
                    const SizedBox(width: 10),
                    Text(
                      s.linkHabit,
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    DropdownButton<String?>(
                      value: activeHabits.any((h) => h.id == _linkedHabitId)
                          ? _linkedHabitId
                          : null,
                      dropdownColor: palette.cardElevated,
                      underline: const SizedBox.shrink(),
                      hint: Text(
                        s.noLinkedHabit,
                        style: TextStyle(color: palette.textMuted),
                      ),
                      items: [
                        DropdownMenuItem<String?>(
                          value: null,
                          child: Text(
                            s.noLinkedHabit,
                            style: TextStyle(color: palette.textSecondary),
                          ),
                        ),
                        ...activeHabits.map(
                          (h) => DropdownMenuItem<String?>(
                            value: h.id,
                            child: Text(
                              h.title,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: palette.textPrimary),
                            ),
                          ),
                        ),
                      ],
                      onChanged: (v) => setState(() => _linkedHabitId = v),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  s.focusAutoCreditNote,
                  style: TextStyle(
                    color: palette.tealAccent,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Focus totals (Today / Week / Month / All)
              Row(
                children: [
                  Expanded(
                    child: _FocusStatCard(
                      label: s.totalFocusToday,
                      value: s.minutesShort(widget.state.focusMinutesToday),
                      color: const Color(0xFF38A5FF),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _FocusStatCard(
                      label: s.focusWeekLabel,
                      value: s.minutesShort(widget.state.focusMinutesThisWeek),
                      color: palette.primaryAccent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _FocusStatCard(
                      label: s.focusMonthLabel,
                      value: s.minutesShort(widget.state.focusMinutesThisMonth),
                      color: palette.warning,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _FocusStatCard(
                      label: s.totalFocusAll,
                      value: s.minutesShort(widget.state.focusMinutesTotal),
                      color: palette.tealAccent,
                    ),
                  ),
                ],
              ),
              if (widget.state.topFocusedHabitId != null) ...[
                Builder(builder: (context) {
                  final match = widget.state.habits.where(
                    (h) => h.id == widget.state.topFocusedHabitId,
                  );
                  if (match.isEmpty) return const SizedBox.shrink();
                  return Container(
                    margin: const EdgeInsets.only(top: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: palette.cardBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.emoji_events_rounded,
                          color: palette.warning,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${s.focusTopHabitLabel}: ${match.first.title}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],

              if (recent.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text(
                  s.recentSessions,
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                ...recent.map(
                  (f) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: palette.cardBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          color: palette.tealAccent,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            f.label,
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          s.minutesShort(f.durationMinutes),
                          style: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _PhaseChip extends StatelessWidget {
  const _PhaseChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.22) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: selected ? color : palette.textSecondary,
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _FocusStatCard extends StatelessWidget {
  const _FocusStatCard({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _PomodoroRingPainter extends CustomPainter {
  const _PomodoroRingPainter({
    required this.progress,
    required this.trackColor,
    required this.primaryColor,
    required this.secondaryColor,
  });

  final double progress;
  final Color trackColor;
  final Color primaryColor;
  final Color secondaryColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.width / 2 - 12;
    final innerRadius = outerRadius - 22;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, outerRadius, trackPaint);
    canvas.drawCircle(
      center,
      innerRadius,
      trackPaint..strokeWidth = 4.5,
    );

    final sweep = (math.pi * 2 * progress).clamp(0.08, math.pi * 2);
    final outerArc = Paint()
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: math.pi * 1.5,
        colors: [primaryColor, secondaryColor, primaryColor],
      ).createShader(Rect.fromCircle(center: center, radius: outerRadius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: outerRadius),
      -math.pi / 2,
      sweep,
      false,
      outerArc,
    );

    final innerArc = Paint()
      ..color = primaryColor.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: innerRadius),
      -math.pi / 2,
      sweep * 0.85,
      false,
      innerArc,
    );
  }

  @override
  bool shouldRepaint(covariant _PomodoroRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.primaryColor != primaryColor;
}
