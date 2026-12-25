import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

/// Lightweight celebratory confetti burst shown when all daily habits are completed.
class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({super.key, required this.triggerKey});

  final int triggerKey;

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    if (widget.triggerKey > 0) {
      _controller.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(covariant ConfettiBurst oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.triggerKey != oldWidget.triggerKey && widget.triggerKey > 0) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          if (!_controller.isAnimating && _controller.value == 0) {
            return const SizedBox.shrink();
          }
          if (_controller.value >= 1.0) {
            return const SizedBox.shrink();
          }
          return CustomPaint(
            size: Size.infinite,
            painter: _ConfettiPainter(progress: _controller.value),
          );
        },
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter({required this.progress});

  final double progress;

  static const _colors = [
    Color(0xFF00BFA5),
    Color(0xFF6C72FF),
    Color(0xFFF6C36B),
    Color(0xFFFF7A59),
    Color(0xFFF28AB2),
    Color(0xFF4ADEDE),
    Color(0xFF4CD97B),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(101);
    final paint = Paint()..style = PaintingStyle.fill;
    final fade = (1.0 - Curves.easeIn.transform(progress)).clamp(0.0, 1.0);

    for (var i = 0; i < 42; i++) {
      final startX = size.width * (0.1 + rng.nextDouble() * 0.8);
      final driftX = (rng.nextDouble() - 0.5) * 140 * progress;
      final speed = 0.6 + rng.nextDouble() * 0.7;
      final y = -20 + size.height * 0.75 * (progress * speed);
      final x = startX + driftX + math.sin(progress * 8 + i) * 14;
      final rot = progress * (3 + rng.nextDouble() * 5) + i;
      final w = 6 + rng.nextDouble() * 5;
      final h = 4 + rng.nextDouble() * 4;

      paint.color = _colors[i % _colors.length].withValues(alpha: fade * 0.9);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(rot);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: w, height: h),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
