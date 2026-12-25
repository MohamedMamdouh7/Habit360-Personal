import 'package:material_ui/material_ui.dart';
import '../l10n/app_strings.dart';
import '../theme/app_theme.dart';

/// Habit360-style daily motivational quote banner with oversized quotation marks.
class QuoteCard extends StatelessWidget {
  const QuoteCard({super.key, required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);
    final quote = s.quoteForDate(date);
    final text = s.isAr ? quote.ar : quote.en;
    final author = s.isAr ? quote.arAuthor : quote.enAuthor;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: palette.quoteCardBg,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            Icons.format_quote_rounded,
            size: 28,
            color: palette.quoteCardText.withValues(alpha: 0.30),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              children: [
                Text(
                  text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: palette.quoteCardText,
                    fontSize: 14.5,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '-$author-',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: palette.quoteCardText.withValues(alpha: 0.72),
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            Icons.format_quote_rounded,
            size: 28,
            color: palette.quoteCardText.withValues(alpha: 0.30),
          ),
        ],
      ),
    );
  }
}
