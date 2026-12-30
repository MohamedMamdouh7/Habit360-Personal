import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../l10n/app_strings.dart';
import '../l10n/app_strings_v2.dart';
import '../models/habit.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

/// Interactive countdown tap counter (e.g. Tasbih / Adhkar / reps):
/// - Displays the optional [Habit.dhikrText] prominently above the tap box.
/// - Counts down from the remaining target (e.g. 100 → 99 → ... → 0) on every tap.
/// - Pops a celebratory completion dialog at 0 so the user confirms to mark done.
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
  late final int _target;
  late final int _initialDone;
  late final bool _alreadyCompletedToday;
  late final int _startRemaining;
  late int _remaining;
  bool _completionShown = false;
  bool _completedByConfirm = false;
  double _pressScale = 1.0;

  @override
  void initState() {
    super.initState();
    _target = math.max(1, widget.habit.dailyTargetCount);
    final rawCount = widget.state.countForDate(widget.habit.id, widget.date);
    _initialDone = rawCount.clamp(0, _target);
    _alreadyCompletedToday =
        widget.state.isCompletedOnDate(widget.habit, widget.date) ||
            _initialDone >= _target;
    _startRemaining = _alreadyCompletedToday ? _target : (_target - _initialDone);
    _remaining = _startRemaining;
  }

  int get _currentDone =>
      _alreadyCompletedToday ? _target : (_target - _remaining).clamp(0, _target);

  int get _sessionTaps => (_startRemaining - _remaining).clamp(0, _target);

  double get _displayProgress {
    final doneNow = _alreadyCompletedToday
        ? (_target - _remaining).clamp(0, _target)
        : _currentDone;
    return (doneNow / _target).clamp(0.0, 1.0);
  }

  void _handleTap() {
    if (_remaining <= 0 || _completionShown) return;

    setState(() => _remaining -= 1);

    if (_remaining == 0) {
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

    if (_sessionTaps > 0 && _sessionTaps % 33 == 0) {
      widget.state.triggerHaptic(medium: true);
    } else {
      widget.state.triggerHaptic();
    }
  }

  void _undoTap() {
    if (_remaining >= _startRemaining) return;
    widget.state.triggerHaptic();
    setState(() {
      _remaining += 1;
      _completionShown = false;
    });
  }

  void _resetRound() {
    if (_remaining == _startRemaining && _sessionTaps == 0) return;
    widget.state.triggerHaptic();
    setState(() {
      _remaining = _alreadyCompletedToday ? _target : _startRemaining;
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
        await widget.state.setRawLogValue(habit.id, widget.date, _target);
      }
      widget.onCompleted?.call();
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } else if (mounted) {
      setState(() {
        _remaining = 1;
        _completionShown = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final habit = widget.habit;
    final accent = habit.color;
    final dhikr = habit.dhikrText.trim();
    final messenger = ScaffoldMessenger.of(context);

    final progressDone = _alreadyCompletedToday
        ? (_target - _remaining).clamp(0, _target)
        : _currentDone;

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop || _completedByConfirm || _alreadyCompletedToday) return;
        if (_currentDone != _initialDone) {
          final saved = _currentDone;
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
                    if (context.mounted) {
                      messenger
                        ..clearSnackBars()
                        ..showSnackBar(
                          SnackBar(
                            duration: const Duration(seconds: 2),
                            persist: false,
                            content: Text(
                              next ? s.hapticsTurnedOn : s.hapticsTurnedOff,
                            ),
                          ),
                        );
                    }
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
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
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
                            color: palette.tealAccent.withValues(alpha: 0.16),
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
                      const SizedBox(height: 12),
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
                              '$progressDone / $_target',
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
                          '${(_displayProgress * 100).round()}%',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            color: accent,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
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
                        tween: Tween<double>(end: _displayProgress),
                        builder: (_, val, _) => LinearProgressIndicator(
                          value: val,
                          minHeight: 8,
                          backgroundColor: palette.divider.withValues(alpha: 0.5),
                          valueColor: AlwaysStoppedAnimation(accent),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Dhikr / Supplication Display Box (above the tap counter square)
                    if (dhikr.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 22,
                        ),
                        decoration: BoxDecoration(
                          color: palette.cardBg,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.38),
                            width: 1.4,
                          ),
                        ),
                        child: Text(
                          dhikr,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 22,
                            height: 1.75,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // Big Tappable Countdown Box
                    Center(
                      child: AnimatedScale(
                        scale: _pressScale,
                        duration: const Duration(milliseconds: 90),
                        curve: Curves.easeOut,
                        child: Semantics(
                          button: true,
                          label: '${s.counterRemainingTitle} $_remaining',
                          child: GestureDetector(
                            onTapDown: (_) {
                              if (_remaining > 0 && !_completionShown) {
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
                                minHeight: 250,
                                maxWidth: 320,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 28,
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
                                    '$_remaining',
                                    textDirection: TextDirection.ltr,
                                    style: TextStyle(
                                      color: _remaining == 0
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
                                  if (habit.targetUnit.trim().isNotEmpty) ...[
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
                                  const SizedBox(height: 18),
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
                    const SizedBox(height: 24),

                    // Undo & Reset buttons
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _remaining < _startRemaining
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
