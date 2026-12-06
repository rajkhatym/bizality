import 'package:flutter/material.dart';

const brand = Color(0xFF4A154B); // zambarau ya Bizality: kwa uangalifu

const serif = 'Inter'; // vichwa na namba: Inter nzito kidogo, imebanwa
const sans = 'Inter'; // maandishi ya kawaida

/// Mtindo wa kitaalamu: weusi juu ya weupe wenye joto kidogo, mistari hafifu,
/// na fonti moja (Inter) kwa uzito tofauti.
class Tone {
  const Tone({
    required this.bg,
    required this.side,
    required this.card,
    required this.hover,
    required this.line,
    required this.ink,
    required this.muted,
    required this.faint,
    required this.pen,
    required this.redPen,
    required this.marker,
    required this.mine,
  });

  final Color bg; // ukurasa
  final Color side; // pembeni (sidebar), kama Notion
  final Color card; // kadi/viputo vya wengine
  final Color hover; // sehemu za kuandika, kilichochaguliwa
  final Color line; // mistari hafifu ya daftari
  final Color ink; // maandishi makuu
  final Color muted; // maandishi ya pili
  final Color faint; // vidokezo, saa
  final Color pen; // rangi kuu (navy)
  final Color redPen; // kalamu nyekundu: tahadhari
  final Color marker; // dhahabu: kilichochaguliwa, viungo kama "Ona zote"
  final Color mine; // viputo vyako

  static const light = Tone(
    bg: Color(0xFFFFFFFF),
    side: Color(0xFFF6F7FB),
    card: Color(0xFFFFFFFF),
    hover: Color(0xFFEEEFF6),
    line: Color(0xFFE8E9F1),
    ink: Color(0xFF1D1D2B),
    muted: Color(0xFF6E6E80),
    faint: Color(0xFF9A9AAB),
    pen: Color(0xFF23206E), // navy: rangi kuu ya app
    redPen: Color(0xFFD64545),
    marker: Color(0xFFF4A51C), // dhahabu: kilichochaguliwa, viungo
    mine: Color(0xFFE9E8F7),
  );

  static const dark = Tone(
    bg: Color(0xFF0F1020),
    side: Color(0xFF15162A),
    card: Color(0xFF1A1B31),
    hover: Color(0xFF25274A),
    line: Color(0xFF2A2C4A),
    ink: Color(0xFFECECF5),
    muted: Color(0xFFA6A7BF),
    faint: Color(0xFF77789A),
    pen: Color(0xFFA5A2FF),
    redPen: Color(0xFFFF7B7B),
    marker: Color(0xFFF7B544),
    mine: Color(0xFF2A2862),
  );

  /// Navy ya kadi ya muhtasari na kitufe cha katikati (sawa kwenye mwanga na giza).
  static const navy = Color(0xFF23206E);

  /// Kivuli laini cha kadi nyeupe.
  List<BoxShadow> get cardShadow => identical(this, dark)
      ? const []
      : const [BoxShadow(color: Color(0x141D1D2B), blurRadius: 18, offset: Offset(0, 4))];

  static Tone of(BuildContext context) => Theme.of(context).brightness == Brightness.dark ? dark : light;
}

RoundedRectangleBorder _r(double r, [BorderSide side = BorderSide.none]) =>
    RoundedRectangleBorder(borderRadius: BorderRadius.circular(r), side: side);

ThemeData buildTheme(Brightness b) {
  final t = b == Brightness.dark ? Tone.dark : Tone.light;
  final hairline = BorderSide(color: t.line);
  final scheme = ColorScheme.fromSeed(seedColor: brand, brightness: b).copyWith(
    primary: t.pen,
    onPrimary: b == Brightness.dark ? Tone.navy : Colors.white,
    primaryContainer: t.hover,
    onPrimaryContainer: t.ink,
    secondary: t.marker,
    secondaryContainer: t.hover,
    onSecondaryContainer: t.ink,
    surface: t.bg,
    onSurface: t.ink,
    onSurfaceVariant: t.muted,
    surfaceContainerLowest: t.bg,
    surfaceContainerLow: t.side,
    surfaceContainer: t.side,
    surfaceContainerHigh: t.card,
    surfaceContainerHighest: t.hover,
    outline: t.faint,
    outlineVariant: t.line,
    error: t.redPen,
    surfaceTint: Colors.transparent,
  );

  final base = ThemeData(colorScheme: scheme, useMaterial3: true, brightness: b, fontFamily: sans);
  TextStyle? head(TextStyle? s, double size, [FontWeight w = FontWeight.w600]) => s?.copyWith(
    fontFamily: serif,
    fontSize: size,
    fontWeight: w,
    letterSpacing: -0.025 * size,
    height: 1.2,
    color: t.ink,
  );
  final text = base.textTheme
      .apply(bodyColor: t.ink, displayColor: t.ink, fontFamily: sans)
      .copyWith(
        displaySmall: head(base.textTheme.displaySmall, 36),
        headlineMedium: head(base.textTheme.headlineMedium, 28),
        headlineSmall: head(base.textTheme.headlineSmall, 22),
        titleLarge: head(base.textTheme.titleLarge, 19),
        titleMedium: base.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
          color: t.ink,
          letterSpacing: -0.1,
        ),
        // Inter haihitaji nafasi ya ziada ya Material kati ya herufi.
        bodyLarge: base.textTheme.bodyLarge?.copyWith(letterSpacing: -0.1, height: 1.45, color: t.ink),
        bodyMedium: base.textTheme.bodyMedium?.copyWith(letterSpacing: 0, height: 1.45, color: t.ink),
        bodySmall: base.textTheme.bodySmall?.copyWith(letterSpacing: 0, color: t.muted),
        labelLarge: base.textTheme.labelLarge?.copyWith(letterSpacing: 0),
        labelMedium: base.textTheme.labelMedium?.copyWith(letterSpacing: 0),
        labelSmall: base.textTheme.labelSmall?.copyWith(letterSpacing: 0.1),
      );
  final button = ButtonStyle(
    shape: WidgetStatePropertyAll(_r(10)),
    elevation: const WidgetStatePropertyAll(0),
    minimumSize: const WidgetStatePropertyAll(Size(48, 44)),
    textStyle: const WidgetStatePropertyAll(TextStyle(fontFamily: sans, fontWeight: FontWeight.w500, fontSize: 14.5)),
  );

  return base.copyWith(
    scaffoldBackgroundColor: t.bg,
    canvasColor: t.bg,
    textTheme: text,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    splashFactory: NoSplash.splashFactory, // hover/press ya kimya, kama Notion
    highlightColor: t.hover,
    hoverColor: t.hover.withValues(alpha: 0.7),
    appBarTheme: AppBarTheme(
      backgroundColor: t.bg,
      foregroundColor: t.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true, // kichwa katikati, kama app za iPhone
      titleTextStyle: TextStyle(
        fontFamily: serif,
        fontSize: 19,
        fontWeight: FontWeight.w700,
        color: t.ink,
        letterSpacing: -0.3,
      ),
    ),
    // Mabadiliko ya kurasa: Android = predictive back, iOS = swipe, web/desktop = fade.
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
      },
    ),
    dividerTheme: DividerThemeData(color: t.line, thickness: 1, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: t.card,
      hintStyle: TextStyle(color: t.faint),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: t.line, width: 1.4),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: t.line, width: 1.4),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: t.pen, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: t.redPen),
      ),
    ),
    cardTheme: CardThemeData(
      color: t.card,
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: _r(14, hairline),
    ),
    filledButtonTheme: FilledButtonThemeData(style: button),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: button.copyWith(foregroundColor: WidgetStatePropertyAll(t.ink), side: WidgetStatePropertyAll(hairline)),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(style: button),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(foregroundColor: WidgetStatePropertyAll(t.muted), shape: WidgetStatePropertyAll(_r(10))),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(shape: WidgetStatePropertyAll(_r(10)), foregroundColor: WidgetStatePropertyAll(t.muted)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        side: WidgetStatePropertyAll(hairline),
        shape: WidgetStatePropertyAll(_r(10)),
        backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? t.hover : t.bg),
      ),
    ),
    chipTheme: ChipThemeData(shape: _r(8), side: BorderSide.none, backgroundColor: t.hover),
    dialogTheme: DialogThemeData(
      backgroundColor: t.card,
      elevation: 8,
      shadowColor: Colors.black26,
      shape: _r(18, hairline),
      titleTextStyle: TextStyle(fontFamily: serif, fontSize: 19, fontWeight: FontWeight.w600, color: t.ink),
    ),
    snackBarTheme: SnackBarThemeData(
      shape: _r(12),
      behavior: SnackBarBehavior.floating,
      elevation: 2,
      backgroundColor: t.ink,
      contentTextStyle: TextStyle(fontFamily: sans, color: t.bg, fontSize: 14),
      actionTextColor: b == Brightness.dark ? brand : Tone.dark.pen,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: t.card,
      elevation: 8,
      shadowColor: Colors.black26,
      showDragHandle: true, // shika na uvute chini kufunga
      dragHandleColor: t.line,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: t.card,
      elevation: 6,
      shadowColor: Colors.black26,
      shape: _r(14, hairline),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: t.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 64,
      indicatorColor: t.hover,
      indicatorShape: _r(10),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: s.contains(WidgetState.selected) ? t.ink : t.faint),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 12,
          color: s.contains(WidgetState.selected) ? t.ink : t.faint,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: t.side,
      elevation: 0,
      indicatorColor: t.hover,
      indicatorShape: _r(10),
      selectedIconTheme: IconThemeData(color: t.ink),
      unselectedIconTheme: IconThemeData(color: t.faint),
      selectedLabelTextStyle: TextStyle(fontSize: 12, color: t.ink, fontWeight: FontWeight.w600),
      unselectedLabelTextStyle: TextStyle(fontSize: 12, color: t.faint),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: t.ink,
      unselectedLabelColor: t.faint,
      indicator: UnderlineTabIndicator(borderSide: BorderSide(color: t.marker, width: 2.5)),
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: Colors.transparent,
      labelStyle: const TextStyle(fontFamily: sans, fontWeight: FontWeight.w600, fontSize: 14),
      unselectedLabelStyle: const TextStyle(fontFamily: sans, fontWeight: FontWeight.w400, fontSize: 14),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    listTileTheme: ListTileThemeData(iconColor: t.faint, selectedColor: t.ink, selectedTileColor: t.hover),
    badgeTheme: BadgeThemeData(backgroundColor: t.redPen, textColor: Colors.white),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: t.pen),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: t.ink, borderRadius: BorderRadius.circular(8)),
      textStyle: TextStyle(color: t.bg, fontFamily: sans, fontSize: 12),
    ),
  );
}
