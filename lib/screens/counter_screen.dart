import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../data/device_controls.dart';
import '../l10n/app_strings.dart';
import '../l10n/app_strings_v2.dart';
import '../l10n/app_strings_v3.dart';
import '../models/habit.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

/// Interactive countdown tap counter (e.g. Tasbih / Adhkar / sequences / reps):
/// - Supports single dhikr OR multi-step `dhikrSteps` sequence (e.g. 33-33-34).
/// - Displays dhikr text with live `A-` / `A+` font-size controls persisted globally.
/// - Supports vibrating-phone mute toggle, volume-button counting, and Keep Screen On.
/// - Pops a celebratory completion dialog at 0 (always shown regardless of outer celebration toggle).
/// - Automatically saves partial progress if exited before completion.
class CounterScreen extends StatefulWidget {
  const CounterScreen({
    super.key,
    required this.state,
    required this.habit,
    required this.date,
    this.onCompleted,
  });

  final AppState state;
  final Habit habit;
  final DateTime date;
  final VoidCallback? onCompleted;

  @override
  State<CounterScreen> createState() => _CounterScreenState();
}

class _CounterScreenState extends State<CounterScreen> {
  late final List<DhikrStep> _steps;
  late final int _target;
  late final int _initialDone;
  late final bool _alreadyCompletedToday;
  late final int _startDoneThisRound;
  late int _doneTotal;
  bool _completionShown = false;
  bool _completedByConfirm = false;
  double _pressScale = 1.0;
  StreamSubscription<void>? _volumeSub;

  @override
  void initState() {
    super.initState();
    final h = widget.habit;
    if (h.dhikrSteps.isNotEmpty) {
      _steps = h.dhikrSteps;
      final sum = _steps.fold<int>(0, (acc, e) => acc + math.max(1, e.target));
      _target = math.max(1, sum);
    } else {
      _target = math.max(1, h.dailyTargetCount);
      _steps = [DhikrStep(text: h.dhikrText.trim(), target: _target)];
    }

    final rawCount = widget.state.countForDate(h.id, widget.date);
    _initialDone = rawCount.clamp(0, _target);
    _alreadyCompletedToday =
        widget.state.isCompletedOnDate(h, widget.date) || _initialDone >= _target;
    _startDoneThisRound = _alreadyCompletedToday ? 0 : _initialDone;
    _doneTotal = _startDoneThisRound;

    _syncNativeFlags();
    _volumeSub = DeviceControls.onVolumeButtonPressed.listen((_) {
      if (mounted && widget.state.volumeButtonCounting) {
        _handleTap();
      }
    });
  }

  Future<void> _syncNativeFlags() async {
    await DeviceControls.setKeepScreenOn(widget.state.keepScreenOn);
    await DeviceControls.setVolumeCountingEnabled(
      widget.state.volumeButtonCounting,
    );
  }

  @override
  void dispose() {
    _volumeSub?.cancel();
    DeviceControls.setKeepScreenOn(false);
    DeviceControls.setVolumeCountingEnabled(false);
    super.dispose();
  }

  int get _remainingTotal => (_target - _doneTotal).clamp(0, _target);
  int get _persistedDone => _alreadyCompletedToday ? _target : _doneTotal;
  int get _sessionTaps => (_doneTotal - _startDoneThisRound).clamp(0, _target);

  /// Returns `(stepIndex, stepText, stepRemaining, stepTarget)` for current `_doneTotal`.
  (int, String, int, int) get _currentStepInfo {
    var cursor = 0;
    for (var i = 0; i < _steps.length; i++) {
      final st = _steps[i];
      final stTarget = math.max(1, st.target);
      if (_doneTotal < cursor + stTarget) {
        final doneInStep = _doneTotal - cursor;
        return (i, st.text.trim(), stTarget - doneInStep, stTarget);
      }
      cursor += stTarget;
    }
    final last = _steps.last;
    return (_steps.length - 1, last.text.trim(), 0, math.max(1, last.target));
  }

  void _handleTap() {
    if (_remainingTotal <= 0 || _completionShown) return;

    final prevStep = _currentStepInfo.$1;
    setState(() => _doneTotal += 1);
    final newStep = _currentStepInfo.$1;

    if (_remainingTotal == 0) {
      widget.state.triggerHaptic(heavy: true);
      if (widget.state.soundEnabled) {
        SystemSound.play(SystemSoundType.click);
      }
      _completionShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showCompletionDialog();
      });
      return;
    }

    if (newStep != prevStep) {
      // Distinct feedback when advancing to the next dhikr in a sequence
      widget.state.triggerHaptic(heavy: true);
      if (widget.state.soundEnabled) {
        SystemSound.play(SystemSoundType.click);
      }
    } else if (_sessionTaps > 0 && _sessionTaps % 33 == 0) {
      widget.state.triggerHaptic(medium: true);
    } else {
      widget.state.triggerHaptic();
    }
  }

  void _undoTap() {
    if (_doneTotal <= _startDoneThisRound) return;
    widget.state.triggerHaptic();
    setState(() {
      _doneTotal -= 1;
      _completionShown = false;
    });
  }

  void _resetRound() {
    if (_sessionTaps == 0) return;
    widget.state.triggerHaptic();
    setState(() {
      _doneTotal = _startDoneThisRound;
      _completionShown = false;
    });
  }

  Future<void> _showCompletionDialog() async {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final habit = widget.habit;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: palette.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        icon: Icon(
          Icons.check_circle_rounded,
          color: palette.tealAccent,
          size: 56,
        ),
        title: Text(
          s.counterCompletedTitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: palette.textPrimary,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          s.counterCompletedBody(habit.title, _target, habit.targetUnit),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: palette.textSecondary,
            fontSize: 14.5,
            height: 1.5,
          ),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.counterUndoTapBtn),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: palette.tealAccent,
              foregroundColor: palette.isLight
                  ? Colors.white
                  : const Color(0xFF0A141E),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            icon: const Icon(Icons.check_rounded, size: 19),
            label: Text(
              _alreadyCompletedToday
                  ? s.counterDoneBackBtn
                  : s.counterDoneConfirmBtn,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      _completedByConfirm = true;
      if (!_alreadyCompletedToday) {
        final saveVal = math.max(widget.habit.dailyTargetCount, _target);
        await widget.state.setRawLogValue(habit.id, widget.date, saveVal);
      }
      widget.onCompleted?.call();
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } else if (mounted) {
      setState(() {
        _doneTotal = _target - 1;
        _completionShown = false;
      });
    }
  }

  void _toast(ScaffoldMessengerState messenger, String msg) {
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          persist: false,
          content: Text(msg),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final habit = widget.habit;
    final accent = habit.color;
    final messenger = ScaffoldMessenger.of(context);
    final isSequence = _steps.length > 1;
    final (stepIdx, stepText, stepRemaining, _) = _currentStepInfo;
    final displayNumber = isSequence ? stepRemaining : _remainingTotal;
    final progressRatio = (_doneTotal / _target).clamp(0.0, 1.0);

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop || _completedByConfirm || _alreadyCompletedToday) return;
        if (_persistedDone != _initialDone) {
          final saved = _persistedDone.clamp(0, widget.habit.dailyTargetCount);
          widget.state.setRawLogValue(habit.id, widget.date, saved);
          messenger
            ..clearSnackBars()
            ..showSnackBar(
              SnackBar(
                duration: const Duration(seconds: 3),
                persist: false,
                content: Text(s.counterSavedProgress(saved, _target)),
              ),
            );
        }
      },
      child: ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) {
          final hapticsOn = widget.state.hapticsEnabled;
          final volOn = widget.state.volumeButtonCounting;
          final awakeOn = widget.state.keepScreenOn;
          final fontSize = widget.state.dhikrFontSize;

          return Scaffold(
            appBar: AppBar(
              title: Text(
                habit.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              leading: IconButton(
                icon: const Icon(Icons.chevron_left_rounded, size: 28),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              actions: [
                IconButton(
                  key: const ValueKey('counter_vibration_toggle'),
                  tooltip: hapticsOn ? s.hapticsOnTooltip : s.hapticsOffTooltip,
                  icon: _VibrationToggleIcon(
                    enabled: hapticsOn,
                    color: hapticsOn ? palette.tealAccent : palette.textMuted,
                  ),
                  onPressed: () async {
                    final next = !widget.state.hapticsEnabled;
                    await widget.state.setHapticsEnabled(next);
                    if (next) widget.state.triggerHaptic();
                    _toast(
                      messenger,
                      next ? s.hapticsTurnedOn : s.hapticsTurnedOff,
                    );
                  },
                ),
                IconButton(
                  key: const ValueKey('counter_volume_toggle'),
                  tooltip: s.volumeCountingLabel,
                  icon: Icon(
                    volOn
                        ? Icons.volume_up_rounded
                        : Icons.volume_mute_rounded,
                    color: volOn ? palette.tealAccent : palette.textMuted,
                  ),
                  onPressed: () async {
                    final next = !widget.state.volumeButtonCounting;
                    await widget.state.setVolumeButtonCounting(next);
                    await DeviceControls.setVolumeCountingEnabled(next);
                    _toast(
                      messenger,
                      next ? s.volumeCountingOn : s.volumeCountingOff,
                    );
                  },
                ),
                IconButton(
                  key: const ValueKey('counter_awake_toggle'),
                  tooltip: s.keepScreenOnLabel,
                  icon: Icon(
                    awakeOn
                        ? Icons.light_mode_rounded
                        : Icons.bedtime_outlined,
                    color: awakeOn ? palette.warning : palette.textMuted,
                  ),
                  onPressed: () async {
                    final next = !widget.state.keepScreenOn;
                    await widget.state.setKeepScreenOn(next);
                    await DeviceControls.setKeepScreenOn(next);
                    _toast(
                      messenger,
                      next ? s.keepScreenOnEnabled : s.keepScreenOnDisabled,
                    );
                  },
                ),
                IconButton(
                  tooltip: s.counterResetBtn,
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: _resetRound,
                ),
              ],
            ),
            body: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_alreadyCompletedToday) ...[
                          Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    palette.tealAccent.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                s.counterExtraRoundBadge,
                                style: TextStyle(
                                  color: palette.tealAccent,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],

                        if (isSequence) ...[
                          Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                s.dhikrStepProgress(stepIdx + 1, _steps.length),
                                style: TextStyle(
                                  color: accent,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],

                        // Top Progress Summary
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  s.isAr ? 'المنجز: ' : 'Done: ',
                                  style: TextStyle(
                                    color: palette.textSecondary,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '$_doneTotal / $_target',
                                  textDirection: TextDirection.ltr,
                                  style: TextStyle(
                                    color: palette.textPrimary,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              '${(progressRatio * 100).round()}%',
                              textDirection: TextDirection.ltr,
                              style: TextStyle(
                                color: accent,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: TweenAnimationBuilder<double>(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            tween: Tween<double>(end: progressRatio),
                            builder: (_, val, _) => LinearProgressIndicator(
                              value: val,
                              minHeight: 8,
                              backgroundColor:
                                  palette.divider.withValues(alpha: 0.5),
                              valueColor: AlwaysStoppedAnimation(accent),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Dhikr / Supplication Display Box with A- / A+ controls
                        if (stepText.isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
                            decoration: BoxDecoration(
                              color: palette.cardBg,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: accent.withValues(alpha: 0.38),
                                width: 1.4,
                              ),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    IconButton(
                                      key: const ValueKey('dhikr_font_dec'),
                                      visualDensity: VisualDensity.compact,
                                      tooltip: 'A-',
                                      onPressed: fontSize > 16
                                          ? () => widget.state.setDhikrFontSize(
                                                fontSize - 2,
                                              )
                                          : null,
                                      icon: const Text(
                                        'A-',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      key: const ValueKey('dhikr_font_inc'),
                                      visualDensity: VisualDensity.compact,
                                      tooltip: 'A+',
                                      onPressed: fontSize < 36
                                          ? () => widget.state.setDhikrFontSize(
                                                fontSize + 2,
                                              )
                                          : null,
                                      icon: const Text(
                                        'A+',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  stepText,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: palette.textPrimary,
                                    fontSize: fontSize,
                                    height: 1.7,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],

                        // Big Tappable Countdown Box
                        Center(
                          child: AnimatedScale(
                            scale: _pressScale,
                            duration: const Duration(milliseconds: 90),
                            curve: Curves.easeOut,
                            child: Semantics(
                              button: true,
                              label:
                                  '${s.counterRemainingTitle} $displayNumber',
                              child: GestureDetector(
                                onTapDown: (_) {
                                  if (_remainingTotal > 0 &&
                                      !_completionShown) {
                                    setState(() => _pressScale = 0.96);
                                  }
                                },
                                onTapUp: (_) {
                                  setState(() => _pressScale = 1.0);
                                  _handleTap();
                                },
                                onTapCancel: () =>
                                    setState(() => _pressScale = 1.0),
                                child: Container(
                                  key: const ValueKey('counter_tap_box'),
                                  width: double.infinity,
                                  constraints: const BoxConstraints(
                                    minHeight: 240,
                                    maxWidth: 320,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 26,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        accent.withValues(
                                          alpha: palette.isLight ? 0.16 : 0.28,
                                        ),
                                        palette.cardBg,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(30),
                                    border: Border.all(
                                      color: accent.withValues(alpha: 0.65),
                                      width: 2.2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: accent.withValues(alpha: 0.22),
                                        blurRadius: 24,
                                        offset: const Offset(0, 10),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        s.counterRemainingTitle,
                                        style: TextStyle(
                                          color: palette.textSecondary,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        '$displayNumber',
                                        textDirection: TextDirection.ltr,
                                        style: TextStyle(
                                          color: _remainingTotal == 0
                                              ? palette.tealAccent
                                              : palette.textPrimary,
                                          fontSize: 84,
                                          height: 1.05,
                                          fontWeight: FontWeight.w900,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                      if (habit.targetUnit
                                          .trim()
                                          .isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Text(
                                          habit.targetUnit.trim(),
                                          style: TextStyle(
                                            color: accent,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 16),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.touch_app_rounded,
                                            size: 17,
                                            color: palette.textMuted,
                                          ),
                                          const SizedBox(width: 6),
                                          Flexible(
                                            child: Text(
                                              s.counterTapHint,
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                color: palette.textMuted,
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Undo & Reset buttons
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 12,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _doneTotal > _startDoneThisRound
                                  ? _undoTap
                                  : null,
                              icon: const Icon(Icons.undo_rounded, size: 18),
                              label: Text(s.counterUndoTapBtn),
                            ),
                            TextButton.icon(
                              onPressed: _sessionTaps > 0 ? _resetRound : null,
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: Text(s.counterResetBtn),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _VibrationToggleIcon extends StatelessWidget {
  const _VibrationToggleIcon({required this.enabled, required this.color});

  final bool enabled;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (enabled) {
      return Icon(Icons.vibration_rounded, color: color, size: 22);
    }
    return SizedBox(
      width: 24,
      height: 24,
      child: CustomPaint(
        foregroundPainter: _DiagonalSlashPainter(color: color),
        child: Center(
          child: Icon(
            Icons.vibration_rounded,
            color: color.withValues(alpha: 0.55),
            size: 22,
          ),
        ),
      ),
    );
  }
}

class _DiagonalSlashPainter extends CustomPainter {
  const _DiagonalSlashPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.1
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(size.width * 0.16, size.height * 0.16),
      Offset(size.width * 0.84, size.height * 0.84),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _DiagonalSlashPainter oldDelegate) =>
      oldDelegate.color != color;
}
