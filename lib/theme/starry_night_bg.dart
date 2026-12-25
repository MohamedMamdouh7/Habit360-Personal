import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'app_theme.dart';

/// Animated Starry Night living backdrop inspired by Habit360's Starry Night mode.
/// Renders twinkling stars, a glowing crescent moon, drifting soft clouds,
/// and layered mountain silhouettes behind the Today header.
class StarryNightBackground extends StatefulWidget {
  const StarryNightBackground({
    super.key,
    required this.height,
    required this.enabled,
  });

  final double height;
  final bool enabled;

  @override
  State<StarryNightBackground> createState() => _StarryNightBackgroundState();
}

class _StarryNightBackgroundState extends State<StarryNightBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    if (!widget.enabled) {
      return SizedBox(
        height: widget.height,
        width: double.infinity,
        child: CustomPaint(
          painter: _SubtleWaveHeaderPainter(
            headerBg: palette.headerBg,
            scaffoldBg: palette.scaffoldBg,
            waveTint: palette.cardElevated.withValues(alpha: 0.45),
          ),
        ),
      );
    }

    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _StarryNightPainter(
              progress: _controller.value,
              palette: palette,
            ),
          );
        },
      ),
    );
  }
}

class _SubtleWaveHeaderPainter extends CustomPainter {
  const _SubtleWaveHeaderPainter({
    required this.headerBg,
    required this.scaffoldBg,
    required this.waveTint,
  });

  final Color headerBg;
  final Color scaffoldBg;
  final Color waveTint;

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = headerBg;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    // Signature soft dark wave divider from Habit360 Today header
    final wavePath = Path()
      ..moveTo(0, size.height - 18)
      ..quadraticBezierTo(
        size.width * 0.25,
        size.height - 28,
        size.width * 0.52,
        size.height - 16,
      )
      ..quadraticBezierTo(
        size.width * 0.78,
        size.height - 5,
        size.width,
        size.height - 18,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(wavePath, Paint()..color = waveTint);

    final bottomWave = Path()
      ..moveTo(0, size.height - 10)
      ..quadraticBezierTo(
        size.width * 0.3,
        size.height - 20,
        size.width * 0.62,
        size.height - 9,
      )
      ..quadraticBezierTo(
        size.width * 0.85,
        size.height - 2,
        size.width,
        size.height - 11,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(bottomWave, Paint()..color = scaffoldBg);
  }

  @override
  bool shouldRepaint(covariant _SubtleWaveHeaderPainter oldDelegate) {
    return oldDelegate.headerBg != headerBg ||
        oldDelegate.scaffoldBg != scaffoldBg ||
        oldDelegate.waveTint != waveTint;
  }
}

class _StarryNightPainter extends CustomPainter {
  const _StarryNightPainter({
    required this.progress,
    required this.palette,
  });

  final double progress;
  final AppPalette palette;

  static final List<_StarSeed> _stars = List.generate(42, (i) {
    final rng = math.Random(i * 7919 + 42);
    return _StarSeed(
      x: rng.nextDouble(),
      y: rng.nextDouble() * 0.72,
      radius: 0.8 + rng.nextDouble() * 1.5,
      phase: rng.nextDouble() * math.pi * 2,
      speed: 1.0 + rng.nextDouble() * 2.0,
    );
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [palette.skyTop, palette.skyBottom],
      ).createShader(rect);
    canvas.drawRect(rect, skyPaint);

    // Subtle aurora glow
    final glowCenter = Offset(size.width * 0.75, size.height * 0.25);
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          palette.primaryAccent.withValues(alpha: 0.20),
          palette.tealAccent.withValues(alpha: 0.08),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: glowCenter, radius: size.width * 0.45));
    canvas.drawCircle(glowCenter, size.width * 0.45, glowPaint);

    // Twinkling stars
    final starPaint = Paint()..style = PaintingStyle.fill;
    for (final s in _stars) {
      final twinkle =
          0.35 + 0.65 * (0.5 + 0.5 * math.sin(progress * math.pi * 2 * s.speed + s.phase));
      starPaint.color = Colors.white.withValues(alpha: twinkle);
      canvas.drawCircle(
        Offset(s.x * size.width, s.y * size.height),
        s.radius,
        starPaint,
      );
    }

    // Crescent moon (top right area)
    final moonPos = Offset(size.width * 0.84, size.height * 0.24);
    final moonGlow = Paint()
      ..color = const Color(0xFFFFF3C4).withValues(alpha: 0.16)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawCircle(moonPos, 17, moonGlow);

    final moonPath = Path()
      ..addOval(Rect.fromCircle(center: moonPos, radius: 10.5));
    final cutPath = Path()
      ..addOval(Rect.fromCircle(
        center: Offset(moonPos.dx + 4.5, moonPos.dy - 2.5),
        radius: 9.2,
      ));
    final crescent = Path.combine(PathOperation.difference, moonPath, cutPath);
    canvas.drawPath(
      crescent,
      Paint()..color = const Color(0xFFFFF4CC).withValues(alpha: 0.92),
    );

    // Drifting soft translucent clouds
    _drawCloud(
      canvas,
      Offset(((progress * 1.1 + 0.15) % 1.3 - 0.15) * size.width, size.height * 0.44),
      44,
      Colors.white.withValues(alpha: 0.06),
    );
    _drawCloud(
      canvas,
      Offset(((progress * 0.7 + 0.65) % 1.3 - 0.15) * size.width, size.height * 0.30),
      32,
      Colors.white.withValues(alpha: 0.05),
    );

    // Far mountain silhouette
    final farMountain = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.76)
      ..quadraticBezierTo(
        size.width * 0.18,
        size.height * 0.60,
        size.width * 0.38,
        size.height * 0.74,
      )
      ..quadraticBezierTo(
        size.width * 0.60,
        size.height * 0.55,
        size.width * 0.82,
        size.height * 0.72,
      )
      ..quadraticBezierTo(
        size.width * 0.92,
        size.height * 0.64,
        size.width,
        size.height * 0.74,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(farMountain, Paint()..color = palette.mountainFar.withValues(alpha: 0.88));

    // Near mountain silhouette blending into scaffold background
    final nearMountain = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.86)
      ..quadraticBezierTo(
        size.width * 0.24,
        size.height * 0.75,
        size.width * 0.50,
        size.height * 0.88,
      )
      ..quadraticBezierTo(
        size.width * 0.76,
        size.height * 0.76,
        size.width,
        size.height * 0.86,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(nearMountain, Paint()..color = palette.mountainNear);
  }

  void _drawCloud(Canvas canvas, Offset center, double radius, Color color) {
    final paint = Paint()
      ..color = color
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawOval(
      Rect.fromCenter(center: center, width: radius * 2.5, height: radius * 0.65),
      paint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx - radius * 0.4, center.dy - radius * 0.12),
        width: radius * 1.4,
        height: radius * 0.55,
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _StarryNightPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.palette != palette;
  }
}

class _StarSeed {
  const _StarSeed({
    required this.x,
    required this.y,
    required this.radius,
    required this.phase,
    required this.speed,
  });

  final double x;
  final double y;
  final double radius;
  final double phase;
  final double speed;
}
