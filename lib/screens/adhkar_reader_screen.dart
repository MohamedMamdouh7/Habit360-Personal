import 'package:material_ui/material_ui.dart';
import '../data/adhkar_data.dart';
import '../data/device_controls.dart';
import '../l10n/app_strings.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

/// Split Morning & Evening Adhkar reader with:
/// - Per-dhikr tap counter & auto-check ("تم القراءة ✓")
/// - Automatic daily resume where the user left off
/// - Font size controls (`A-` / `A+`) and Keep Screen On
/// - Reset section button
class AdhkarReaderScreen extends StatefulWidget {
  const AdhkarReaderScreen({
    super.key,
    required this.state,
    this.initialEvening = false,
  });

  final AppState state;
  final bool initialEvening;

  @override
  State<AdhkarReaderScreen> createState() => _AdhkarReaderScreenState();
}

class _AdhkarReaderScreenState extends State<AdhkarReaderScreen> {
  late bool _isEvening;

  @override
  void initState() {
    super.initState();
    _isEvening = widget.initialEvening;
    DeviceControls.setKeepScreenOn(widget.state.keepScreenOn);
  }

  @override
  void dispose() {
    DeviceControls.setKeepScreenOn(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final today = widget.state.logicalToday();

    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final list = _isEvening ? kEveningAdhkar : kMorningAdhkar;
        final doneCount = list
            .where((e) => widget.state.adhkarCountFor(today, e.id) >= e.count)
            .length;
        final ratio = list.isEmpty ? 0.0 : doneCount / list.length;
        final fontSize = widget.state.dhikrFontSize;

        return Scaffold(
          appBar: AppBar(
            title: Text(s.isAr ? 'أذكار الصباح والمساء' : 'Morning & Evening Adhkar'),
            centerTitle: true,
            leading: IconButton(
              icon: const Icon(Icons.chevron_left_rounded, size: 28),
              onPressed: () => Navigator.of(context).pop(),
            ),
            actions: [
              IconButton(
                tooltip: 'A-',
                onPressed: fontSize > 16
                    ? () => widget.state.setDhikrFontSize(fontSize - 2)
                    : null,
                icon: const Text('A-', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
              IconButton(
                tooltip: 'A+',
                onPressed: fontSize < 36
                    ? () => widget.state.setDhikrFontSize(fontSize + 2)
                    : null,
                icon: const Text('A+', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
              IconButton(
                tooltip: s.isAr ? 'إعادة ضبط' : 'Reset',
                icon: const Icon(Icons.refresh_rounded),
                onPressed: () => widget.state.resetAdhkarSection(
                  today,
                  list.map((e) => e.id).toList(),
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              // Morning / Evening toggle tabs
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                child: SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(
                      value: false,
                      icon: const Icon(Icons.wb_twilight_rounded, size: 18),
                      label: Text(s.isAr ? 'الصباح' : 'Morning'),
                    ),
                    ButtonSegment(
                      value: true,
                      icon: const Icon(Icons.nights_stay_rounded, size: 18),
                      label: Text(s.isAr ? 'المساء' : 'Evening'),
                    ),
                  ],
                  selected: {_isEvening},
                  onSelectionChanged: (set) => setState(() => _isEvening = set.first),
                ),
              ),

              // Progress summary bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          s.isAr
                              ? 'التقدم: $doneCount من ${list.length}'
                              : 'Progress: $doneCount / ${list.length}',
                          style: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${(ratio * 100).round()}%',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            color: palette.tealAccent,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 7,
                        backgroundColor: palette.divider.withValues(alpha: 0.45),
                        valueColor: AlwaysStoppedAnimation(palette.tealAccent),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final entry = list[index];
                    final done = widget.state.adhkarCountFor(today, entry.id);
                    final left = (entry.count - done).clamp(0, entry.count);
                    final isComplete = done >= entry.count;

                    return Material(
                      color: isComplete
                          ? palette.tealAccent.withValues(alpha: 0.10)
                          : palette.cardBg,
                      borderRadius: BorderRadius.circular(18),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: isComplete
                            ? null
                            : () => widget.state.tapAdhkarItem(
                                  today,
                                  entry.id,
                                  entry.count,
                                ),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: isComplete
                                  ? palette.tealAccent.withValues(alpha: 0.45)
                                  : palette.divider.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                entry.text,
                                textAlign: TextAlign.right,
                                textDirection: TextDirection.rtl,
                                style: TextStyle(
                                  color: isComplete
                                      ? palette.textSecondary
                                      : palette.textPrimary,
                                  fontSize: fontSize * 0.85,
                                  height: 1.75,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (entry.note.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  entry.note,
                                  style: TextStyle(
                                    color: palette.textMuted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  if (isComplete) ...[
                                    Icon(
                                      Icons.check_circle_rounded,
                                      color: palette.tealAccent,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      s.isAr ? 'تم القراءة ✓' : 'Completed ✓',
                                      style: TextStyle(
                                        color: palette.tealAccent,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ] else ...[
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: palette.tealAccent
                                            .withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        s.isAr
                                            ? 'اضغط للعد · المتبقي $left'
                                            : 'Tap · $left left',
                                        style: TextStyle(
                                          color: palette.tealAccent,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ],
                                  const Spacer(),
                                  Text(
                                    '$done / ${entry.count}',
                                    textDirection: TextDirection.ltr,
                                    style: TextStyle(
                                      color: isComplete
                                          ? palette.tealAccent
                                          : palette.textSecondary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
