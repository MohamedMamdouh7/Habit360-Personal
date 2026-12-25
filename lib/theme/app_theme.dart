import 'package:material_ui/material_ui.dart';

/// The 5 signature themes inspired by Habit360.
enum AppThemeMode {
  darkBlue,
  dark,
  purple,
  pink,
  light,
}

class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.scaffoldBg,
    required this.headerBg,
    required this.cardBg,
    required this.cardElevated,
    required this.navBarBg,
    required this.tealAccent,
    required this.primaryAccent,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.divider,
    required this.quoteCardBg,
    required this.quoteCardText,
    required this.danger,
    required this.warning,
    required this.skyTop,
    required this.skyBottom,
    required this.mountainFar,
    required this.mountainNear,
    required this.isLight,
  });

  final Color scaffoldBg;
  final Color headerBg;
  final Color cardBg;
  final Color cardElevated;
  final Color navBarBg;
  final Color tealAccent;
  final Color primaryAccent;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color divider;
  final Color quoteCardBg;
  final Color quoteCardText;
  final Color danger;
  final Color warning;
  final Color skyTop;
  final Color skyBottom;
  final Color mountainFar;
  final Color mountainNear;
  final bool isLight;

  static const darkBlue = AppPalette(
    scaffoldBg: Color(0xFF0E1621),
    headerBg: Color(0xFF0B121B),
    cardBg: Color(0xFF182433),
    cardElevated: Color(0xFF202F42),
    navBarBg: Color(0xFF0B121B),
    tealAccent: Color(0xFF00BFA5),
    primaryAccent: Color(0xFF6C72FF),
    textPrimary: Color(0xFFF3F6FA),
    textSecondary: Color(0xFF9FB0C4),
    textMuted: Color(0xFF64778E),
    divider: Color(0xFF223244),
    quoteCardBg: Color(0xFFB5BDC6),
    quoteCardText: Color(0xFF121C27),
    danger: Color(0xFFFF6B7A),
    warning: Color(0xFFFFC15E),
    skyTop: Color(0xFF060B16),
    skyBottom: Color(0xFF14243A),
    mountainFar: Color(0xFF102033),
    mountainNear: Color(0xFF0E1621),
    isLight: false,
  );

  static const dark = AppPalette(
    scaffoldBg: Color(0xFF0D0D10),
    headerBg: Color(0xFF08080A),
    cardBg: Color(0xFF18181D),
    cardElevated: Color(0xFF222229),
    navBarBg: Color(0xFF0A0A0D),
    tealAccent: Color(0xFF00C4A7),
    primaryAccent: Color(0xFF7B80FF),
    textPrimary: Color(0xFFF5F5F7),
    textSecondary: Color(0xFFA0A0AD),
    textMuted: Color(0xFF686875),
    divider: Color(0xFF26262F),
    quoteCardBg: Color(0xFFB8BCC2),
    quoteCardText: Color(0xFF121216),
    danger: Color(0xFFFF6B7A),
    warning: Color(0xFFFFC15E),
    skyTop: Color(0xFF040407),
    skyBottom: Color(0xFF171722),
    mountainFar: Color(0xFF13131A),
    mountainNear: Color(0xFF0D0D10),
    isLight: false,
  );

  static const purple = AppPalette(
    scaffoldBg: Color(0xFF150E24),
    headerBg: Color(0xFF100A1C),
    cardBg: Color(0xFF221838),
    cardElevated: Color(0xFF2D204A),
    navBarBg: Color(0xFF100A1C),
    tealAccent: Color(0xFF1CD6B8),
    primaryAccent: Color(0xFF9B72FF),
    textPrimary: Color(0xFFF6F2FF),
    textSecondary: Color(0xFFB7A8D6),
    textMuted: Color(0xFF7D6B9E),
    divider: Color(0xFF322552),
    quoteCardBg: Color(0xFFC9C0DB),
    quoteCardText: Color(0xFF1A112B),
    danger: Color(0xFFFF6B8B),
    warning: Color(0xFFFFCA68),
    skyTop: Color(0xFF0A0516),
    skyBottom: Color(0xFF261647),
    mountainFar: Color(0xFF1C1133),
    mountainNear: Color(0xFF150E24),
    isLight: false,
  );

  static const pink = AppPalette(
    scaffoldBg: Color(0xFF1E101B),
    headerBg: Color(0xFF160B14),
    cardBg: Color(0xFF2E1A2A),
    cardElevated: Color(0xFF3B2236),
    navBarBg: Color(0xFF160B14),
    tealAccent: Color(0xFFFF6CA8),
    primaryAccent: Color(0xFFFF5C93),
    textPrimary: Color(0xFFFFF3F8),
    textSecondary: Color(0xFFD4A8BC),
    textMuted: Color(0xFF966A7F),
    divider: Color(0xFF45283F),
    quoteCardBg: Color(0xFFE0C5D2),
    quoteCardText: Color(0xFF24101E),
    danger: Color(0xFFFF5E7E),
    warning: Color(0xFFFFC266),
    skyTop: Color(0xFF110710),
    skyBottom: Color(0xFF3A1A32),
    mountainFar: Color(0xFF291324),
    mountainNear: Color(0xFF1E101B),
    isLight: false,
  );

  static const light = AppPalette(
    scaffoldBg: Color(0xFFF3F6FA),
    headerBg: Color(0xFFFFFFFF),
    cardBg: Color(0xFFFFFFFF),
    cardElevated: Color(0xFFECF1F7),
    navBarBg: Color(0xFFFFFFFF),
    tealAccent: Color(0xFF00A896),
    primaryAccent: Color(0xFF5B61F6),
    textPrimary: Color(0xFF131D29),
    textSecondary: Color(0xFF54667A),
    textMuted: Color(0xFF8A99AA),
    divider: Color(0xFFE1E8F0),
    quoteCardBg: Color(0xFFE4EBF3),
    quoteCardText: Color(0xFF1B2A3A),
    danger: Color(0xFFE5485D),
    warning: Color(0xFFE09622),
    skyTop: Color(0xFF10223A),
    skyBottom: Color(0xFF284B70),
    mountainFar: Color(0xFF496D91),
    mountainNear: Color(0xFFF3F6FA),
    isLight: true,
  );

  static AppPalette ofMode(AppThemeMode mode) {
    return switch (mode) {
      AppThemeMode.darkBlue => darkBlue,
      AppThemeMode.dark => dark,
      AppThemeMode.purple => purple,
      AppThemeMode.pink => pink,
      AppThemeMode.light => light,
    };
  }

  @override
  AppPalette copyWith({
    Color? scaffoldBg,
    Color? headerBg,
    Color? cardBg,
    Color? cardElevated,
    Color? navBarBg,
    Color? tealAccent,
    Color? primaryAccent,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? divider,
    Color? quoteCardBg,
    Color? quoteCardText,
    Color? danger,
    Color? warning,
    Color? skyTop,
    Color? skyBottom,
    Color? mountainFar,
    Color? mountainNear,
    bool? isLight,
  }) {
    return AppPalette(
      scaffoldBg: scaffoldBg ?? this.scaffoldBg,
      headerBg: headerBg ?? this.headerBg,
      cardBg: cardBg ?? this.cardBg,
      cardElevated: cardElevated ?? this.cardElevated,
      navBarBg: navBarBg ?? this.navBarBg,
      tealAccent: tealAccent ?? this.tealAccent,
      primaryAccent: primaryAccent ?? this.primaryAccent,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      divider: divider ?? this.divider,
      quoteCardBg: quoteCardBg ?? this.quoteCardBg,
      quoteCardText: quoteCardText ?? this.quoteCardText,
      danger: danger ?? this.danger,
      warning: warning ?? this.warning,
      skyTop: skyTop ?? this.skyTop,
      skyBottom: skyBottom ?? this.skyBottom,
      mountainFar: mountainFar ?? this.mountainFar,
      mountainNear: mountainNear ?? this.mountainNear,
      isLight: isLight ?? this.isLight,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      scaffoldBg: Color.lerp(scaffoldBg, other.scaffoldBg, t)!,
      headerBg: Color.lerp(headerBg, other.headerBg, t)!,
      cardBg: Color.lerp(cardBg, other.cardBg, t)!,
      cardElevated: Color.lerp(cardElevated, other.cardElevated, t)!,
      navBarBg: Color.lerp(navBarBg, other.navBarBg, t)!,
      tealAccent: Color.lerp(tealAccent, other.tealAccent, t)!,
      primaryAccent: Color.lerp(primaryAccent, other.primaryAccent, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      quoteCardBg: Color.lerp(quoteCardBg, other.quoteCardBg, t)!,
      quoteCardText: Color.lerp(quoteCardText, other.quoteCardText, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      skyTop: Color.lerp(skyTop, other.skyTop, t)!,
      skyBottom: Color.lerp(skyBottom, other.skyBottom, t)!,
      mountainFar: Color.lerp(mountainFar, other.mountainFar, t)!,
      mountainNear: Color.lerp(mountainNear, other.mountainNear, t)!,
      isLight: t < 0.5 ? isLight : other.isLight,
    );
  }
}

extension AppPaletteContext on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.darkBlue;
}

ThemeData buildAppTheme(AppThemeMode mode, {int? customAccentValue}) {
  final base = AppPalette.ofMode(mode);
  final p = customAccentValue != null
      ? base.copyWith(primaryAccent: Color(customAccentValue))
      : base;
  final brightness = p.isLight ? Brightness.light : Brightness.dark;
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: 'Cairo',
    scaffoldBackgroundColor: p.scaffoldBg,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: p.primaryAccent,
      onPrimary: Colors.white,
      secondary: p.tealAccent,
      onSecondary: p.isLight ? Colors.white : const Color(0xFF0A141E),
      error: p.danger,
      onError: Colors.white,
      surface: p.cardBg,
      onSurface: p.textPrimary,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: p.textPrimary,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        color: p.textPrimary,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
    ),
    cardTheme: CardThemeData(
      color: p.cardBg,
      elevation: p.isLight ? 1 : 0,
      shadowColor: Colors.black.withValues(alpha: 0.06),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    dividerColor: p.divider,
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.cardElevated,
      contentTextStyle: TextStyle(color: p.textPrimary),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    extensions: [p],
  );
}
