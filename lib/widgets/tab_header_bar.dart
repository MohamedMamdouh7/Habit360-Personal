import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

/// Shared fixed-height top header bar used by all 4 main tabs (Today, Habits, Statistics, Settings)
/// so every tab title sits at the exact same vertical level, height, and dead-center position.
class TabHeaderBar extends StatelessWidget {
  const TabHeaderBar({
    super.key,
    required this.title,
    this.leading,
    this.trailing,
    this.titleColor,
    this.onTapTitle,
    this.horizontalPadding = 14,
  });

  static const double barHeight = 52.0;

  final String title;
  final Widget? leading;
  final Widget? trailing;
  final Color? titleColor;
  final VoidCallback? onTapTitle;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final titleWidget = Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: titleColor ?? palette.textPrimary,
        fontSize: 21,
        fontWeight: FontWeight.w800,
        height: 1.15,
      ),
    );

    return SizedBox(
      height: barHeight,
      width: double.infinity,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (leading != null)
              PositionedDirectional(
                start: 0,
                child: leading!,
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 68),
              child: onTapTitle != null
                  ? GestureDetector(
                      onTap: onTapTitle,
                      behavior: HitTestBehavior.opaque,
                      child: titleWidget,
                    )
                  : titleWidget,
            ),
            if (trailing != null)
              PositionedDirectional(
                end: 0,
                child: trailing!,
              ),
          ],
        ),
      ),
    );
  }
}
