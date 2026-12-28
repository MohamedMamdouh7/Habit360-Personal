import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../l10n/app_strings.dart';
import '../l10n/app_strings_v2.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

/// Captures a sleek achievement card to PNG via RepaintBoundary and shares it.
Future<void> showShareStatsSheet(BuildContext context, AppState state) async {
  final palette = context.palette;
  final s = AppStrings.of(context);
  final boundaryKey = GlobalKey();

  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: palette.scaffoldBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      contentPadding: const EdgeInsets.all(16),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RepaintBoundary(
            key: boundaryKey,
            child: Container(
              width: 300,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    palette.skyTop,
                    palette.cardBg,
                    palette.primaryAccent.withValues(alpha: 0.45),
                  ],
                ),
                border: Border.all(
                  color: palette.tealAccent.withValues(alpha: 0.45),
                  width: 1.5,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        color: palette.tealAccent,
                        size: 20,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        s.isAr ? 'عاداتي — Habit360' : 'Habit360 Personal',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '${(state.overallCompletionRate * 100).round()}%',
                    style: TextStyle(
                      color: palette.tealAccent,
                      fontSize: 44,
                      fontWeight: FontWeight.w900,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.overallCompletion,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: _ShareMetric(
                          label: s.bestStreak,
                          value: '${state.bestOverallStreak}',
                        ),
                      ),
                      Expanded(
                        child: _ShareMetric(
                          label: s.avgHabitScore,
                          value: '${state.averageHabitScore}%',
                        ),
                      ),
                      Expanded(
                        child: _ShareMetric(
                          label: s.totalCheckins,
                          value: '${state.totalCheckInsAllHabits}',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(s.close),
                ),
              ),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () async {
                    if (kIsWeb) {
                      Navigator.of(ctx).pop();
                      return;
                    }
                    try {
                      final boundary = boundaryKey.currentContext
                          ?.findRenderObject() as RenderRepaintBoundary?;
                      if (boundary == null) return;
                      final image = await boundary.toImage(pixelRatio: 3.0);
                      final data = await image.toByteData(
                        format: ui.ImageByteFormat.png,
                      );
                      if (data == null) return;
                      final dir = await getTemporaryDirectory();
                      final file = File('${dir.path}/habit360_progress.png');
                      await file.writeAsBytes(data.buffer.asUint8List());
                      await SharePlus.instance.share(
                        ShareParams(
                          files: [XFile(file.path, mimeType: 'image/png')],
                          text: s.isAr
                              ? 'ملخص التزامي في Habit360 Personal'
                              : 'My Habit360 Personal Progress',
                        ),
                      );
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    } catch (_) {
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    }
                  },
                  icon: const Icon(Icons.share_rounded, size: 17),
                  label: Text(s.t('Share', 'مشاركة')),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _ShareMetric extends StatelessWidget {
  const _ShareMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white60, fontSize: 10.5),
        ),
      ],
    );
  }
}
