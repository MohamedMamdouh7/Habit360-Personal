import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../data/weather_service.dart';
import 'app_theme.dart';

/// Animated living backdrop behind the Today header.
/// Modes:
/// - `enabled == false` -> subtle static wave matching the theme
/// - `enabled == true, liveWeatherEnabled == false` -> classic Starry Night
/// - `liveWeatherEnabled == true` -> interactive day/night weather sky
///   (sun, rays, moon phase, stars, drifting clouds, fog, falling rain, lightning)
class StarryNightBackground extends StatefulWidget {
  const StarryNightBackground({
    super.key,
    required this.height,
    required this.enabled,
    this.liveWeatherEnabled = false,
    this.weather,
    this.nowOverride,
  });

  final double height;
  final bool enabled;
  final bool liveWeatherEnabled;
  final WeatherSnapshot? weather;
  final DateTime? nowOverride;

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
    final showLive = widget.liveWeatherEnabled;
    if (!widget.enabled && !showLive) {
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

    final now = widget.nowOverride ?? DateTime.now();

    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: showLive
                ? _LiveWeatherSkyPainter(
                    progress: _controller.value,
                    palette: palette,
                    weather: widget.weather,
                    now: now,
                  )
                : _StarryNightPainter(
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

class _LiveWeatherSkyPainter extends CustomPainter {
  const _LiveWeatherSkyPainter({
    required this.progress,
    required this.palette,
    required this.weather,
    required this.now,
  });

  final double progress;
  final AppPalette palette;
  final WeatherSnapshot? weather;
  final DateTime now;

  static final List<_StarSeed> _stars = List.generate(44, (i) {
    final rng = math.Random(i * 7919 + 42);
    return _StarSeed(
      x: rng.nextDouble(),
      y: rng.nextDouble() * 0.68,
      radius: 0.8 + rng.nextDouble() * 1.4,
      phase: rng.nextDouble() * math.pi * 2,
      speed: 1.0 + rng.nextDouble() * 2.0,
    );
  });

  static final List<_RainDropSeed> _drops = List.generate(38, (i) {
    final rng = math.Random(i * 3571 + 17);
    return _RainDropSeed(
      x: rng.nextDouble(),
      yOffset: rng.nextDouble(),
      speed: 2.2 + rng.nextDouble() * 1.6,
      length: 9 + rng.nextDouble() * 10,
      opacity: 0.25 + rng.nextDouble() * 0.40,
    );
  });

  /// Returns moon illumination phase in [0..1): 0=new, 0.25=first quarter, 0.5=full, 0.75=last quarter.
  double _lunarPhase(DateTime date) {
    final ref = DateTime.utc(2000, 1, 6, 18, 14); // Known new moon
    final days = date.toUtc().difference(ref).inSeconds / 86400.0;
    const synodic = 29.530588853;
    final p = (days % synodic) / synodic;
    return p < 0 ? p + 1.0 : p;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final code = weather?.weatherCode ?? 0;
    final isDay = weather?.isDay ?? (now.hour >= 6 && now.hour < 18);
    final isDawnDusk = (now.hour == 5 || now.hour == 6 || now.hour == 17 || now.hour == 18);
    final isRain = (code >= 51 && code <= 67) || (code >= 80 && code <= 82);
    final isStorm = code >= 95;
    final isFog = code == 45 || code == 48;
    final isOvercast = code == 3;
    final isPartlyCloudy = code == 1 || code == 2;
    final isClear = code == 0;

    // 1. Sky gradient tuned for time of day & live weather condition
    final List<Color> skyColors;
    if (isStorm) {
      skyColors = isDay
          ? const [Color(0xFF1F2D3D), Color(0xFF3E5366)]
          : const [Color(0xFF0D1420), Color(0xFF1E2A3A)];
    } else if (isRain) {
      skyColors = isDay
          ? const [Color(0xFF2E4D6B), Color(0xFF567A9A)]
          : const [Color(0xFF101929), Color(0xFF243449)];
    } else if (isFog) {
      skyColors = isDay
          ? const [Color(0xFF607D8B), Color(0xFF9FB4C0)]
          : const [Color(0xFF1D2834), Color(0xFF3A4A5A)];
    } else if (isOvercast) {
      skyColors = isDay
          ? const [Color(0xFF456990), Color(0xFF7D9CB8)]
          : const [Color(0xFF141E2F), Color(0xFF29384D)];
    } else if (isDay) {
      skyColors = isDawnDusk
          ? const [Color(0xFF2C5F92), Color(0xFFE09F67)]
          : const [Color(0xFF196FB8), Color(0xFF52B0F0)];
    } else {
      skyColors = [palette.skyTop, palette.skyBottom];
    }

    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: skyColors,
        ).createShader(rect),
    );

    // 2. Subtle lightning flash during thunderstorm
    if (isStorm) {
      final flashWave = math.sin(progress * math.pi * 6);
      if (flashWave > 0.96) {
        canvas.drawRect(
          rect,
          Paint()..color = Colors.white.withValues(alpha: 0.16),
        );
      }
    }

    // 3. Stars & Moon (Night) OR Sun & Rays (Day)
    if (!isDay && !isStorm && !isRain && !isFog) {
      final starAlphaScale = isOvercast ? 0.25 : (isPartlyCloudy ? 0.65 : 1.0);
      final starPaint = Paint()..style = PaintingStyle.fill;
      for (final s in _stars) {
        final twinkle = 0.35 +
            0.65 *
                (0.5 +
                    0.5 * math.sin(progress * math.pi * 2 * s.speed + s.phase));
        starPaint.color =
            Colors.white.withValues(alpha: twinkle * starAlphaScale);
        canvas.drawCircle(
          Offset(s.x * size.width, s.y * size.height),
          s.radius,
          starPaint,
        );
      }

      if (isClear || isPartlyCloudy) {
        _drawMoon(
          canvas,
          Offset(size.width * 0.84, size.height * 0.25),
          _lunarPhase(now),
          opacity: isPartlyCloudy ? 0.82 : 0.96,
        );
      }
    } else if (isDay && (isClear || isPartlyCloudy)) {
      _drawSun(
        canvas,
        Offset(size.width * 0.83, size.height * 0.25),
        opacity: isPartlyCloudy ? 0.78 : 1.0,
      );
    }

    // 4. Drifting clouds / mist layers
    if (isFog) {
      for (var i = 0; i < 4; i++) {
        final y = size.height * (0.28 + i * 0.15);
        final shift = ((progress * (0.5 + i * 0.15) + i * 0.27) % 1.4 - 0.2) *
            size.width;
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(shift, y),
            width: size.width * 0.95,
            height: 28,
          ),
          Paint()
            ..color = Colors.white.withValues(alpha: isDay ? 0.20 : 0.11)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
        );
      }
    } else if (isPartlyCloudy || isOvercast || isRain || isStorm) {
      final cloudColor = isStorm
          ? const Color(0xFF8FA3B8).withValues(alpha: 0.22)
          : isRain
              ? Colors.white.withValues(alpha: isDay ? 0.26 : 0.14)
              : isOvercast
                  ? Colors.white.withValues(alpha: isDay ? 0.34 : 0.14)
                  : Colors.white.withValues(alpha: isDay ? 0.42 : 0.11);

      final cloudCount = isOvercast || isRain || isStorm ? 4 : 2;
      for (var i = 0; i < cloudCount; i++) {
        final speed = 0.55 + (i * 0.22);
        final cx =
            ((progress * speed + i * 0.33) % 1.4 - 0.2) * size.width;
        final cy = size.height * (0.22 + (i % 3) * 0.14);
        final rad = 32.0 + (i % 2) * 18.0;
        _drawCloud(canvas, Offset(cx, cy), rad, cloudColor);
      }
    } else if (!isDay && isClear) {
      _drawCloud(
        canvas,
        Offset(((progress * 0.65 + 0.2) % 1.3 - 0.15) * size.width, size.height * 0.45),
        38,
        Colors.white.withValues(alpha: 0.05),
      );
    }

    // 5. Diagonal falling rain streaks
    if (isRain || isStorm) {
      final rainPaint = Paint()
        ..strokeCap = StrokeCap.round
        ..strokeWidth = isStorm ? 1.5 : 1.15;
      final slant = isStorm ? -6.5 : -3.5;
      final speedScale = isStorm ? 1.4 : 1.0;

      for (final d in _drops) {
        final t = (progress * d.speed * speedScale + d.yOffset) % 1.0;
        final startX = ((d.x - t * 0.12) % 1.0) * size.width;
        final startY = t * (size.height + 24) - 20;
        rainPaint.color = const Color(0xFFD6EEFF).withValues(alpha: d.opacity);
        canvas.drawLine(
          Offset(startX, startY),
          Offset(startX + slant, startY + d.length),
          rainPaint,
        );
      }
    }

    // 6. Mountain silhouettes blending into the page scaffold
    final farColor = isDay && !isRain && !isStorm && !isFog
        ? const Color(0xFF1F537D).withValues(alpha: 0.38)
        : palette.mountainFar.withValues(alpha: 0.88);
    final farMountain = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.78)
      ..quadraticBezierTo(
        size.width * 0.18,
        size.height * 0.62,
        size.width * 0.38,
        size.height * 0.76,
      )
      ..quadraticBezierTo(
        size.width * 0.60,
        size.height * 0.58,
        size.width * 0.82,
        size.height * 0.74,
      )
      ..quadraticBezierTo(
        size.width * 0.92,
        size.height * 0.66,
        size.width,
        size.height * 0.76,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(farMountain, Paint()..color = farColor);

    final nearMountain = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.87)
      ..quadraticBezierTo(
        size.width * 0.24,
        size.height * 0.76,
        size.width * 0.50,
        size.height * 0.89,
      )
      ..quadraticBezierTo(
        size.width * 0.76,
        size.height * 0.78,
        size.width,
        size.height * 0.87,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(nearMountain, Paint()..color = palette.mountainNear);
  }

  void _drawSun(Canvas canvas, Offset center, {double opacity = 1.0}) {
    final haloPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFFE57F).withValues(alpha: 0.42 * opacity),
          const Color(0xFFFFB74D).withValues(alpha: 0.16 * opacity),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: 52));
    canvas.drawCircle(center, 52, haloPaint);

    // Subtle slowly rotating sun rays
    final rayPaint = Paint()
      ..color = const Color(0xFFFFF3B0).withValues(alpha: 0.26 * opacity)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 8; i++) {
      final angle = progress * math.pi * 2 * 0.5 + (i * math.pi / 4);
      final p1 = Offset(
        center.dx + math.cos(angle) * 16,
        center.dy + math.sin(angle) * 16,
      );
      final p2 = Offset(
        center.dx + math.cos(angle) * 23,
        center.dy + math.sin(angle) * 23,
      );
      canvas.drawLine(p1, p2, rayPaint);
    }

    canvas.drawCircle(
      center,
      11.5,
      Paint()..color = const Color(0xFFFFF1A8).withValues(alpha: opacity),
    );
  }

  void _drawMoon(
    Canvas canvas,
    Offset center,
    double phase, {
    double opacity = 1.0,
  }) {
    final moonGlow = Paint()
      ..color = const Color(0xFFFFF3C4).withValues(alpha: 0.18 * opacity)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
    canvas.drawCircle(center, 18, moonGlow);

    final moonPaint = Paint()
      ..color = const Color(0xFFFFF4CC).withValues(alpha: opacity);
    final moonPath = Path()
      ..addOval(Rect.fromCircle(center: center, radius: 11));

    // Near full moon (0.38..0.62) render full glowing disc, else crescent
    if (phase >= 0.38 && phase <= 0.62) {
      canvas.drawPath(moonPath, moonPaint);
      return;
    }

    final waxing = phase < 0.5;
    final cutOffset = waxing ? 4.8 : -4.8;
    final cutPath = Path()
      ..addOval(Rect.fromCircle(
        center: Offset(center.dx + cutOffset, center.dy - 2.2),
        radius: 9.4,
      ));
    final crescent = Path.combine(PathOperation.difference, moonPath, cutPath);
    canvas.drawPath(crescent, moonPaint);
  }

  void _drawCloud(Canvas canvas, Offset center, double radius, Color color) {
    final paint = Paint()
      ..color = color
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
    canvas.drawOval(
      Rect.fromCenter(center: center, width: radius * 2.6, height: radius * 0.68),
      paint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx - radius * 0.38, center.dy - radius * 0.18),
        width: radius * 1.45,
        height: radius * 0.60,
      ),
      paint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx + radius * 0.35, center.dy - radius * 0.10),
        width: radius * 1.25,
        height: radius * 0.50,
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _LiveWeatherSkyPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.palette != palette ||
        oldDelegate.weather?.weatherCode != weather?.weatherCode ||
        oldDelegate.weather?.isDay != weather?.isDay ||
        oldDelegate.now.hour != now.hour;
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

class _RainDropSeed {
  const _RainDropSeed({
    required this.x,
    required this.yOffset,
    required this.speed,
    required this.length,
    required this.opacity,
  });

  final double x;
  final double yOffset;
  final double speed;
  final double length;
  final double opacity;
}
