import 'package:flutter/material.dart';

const brand = Color(0xFF4A154B); // zambarau ya Bizality: rangi moja ya wino (spot colour)

const serif = 'Fraunces'; // vichwa, kama gazeti/kitabu
const sans = 'IBMPlexSans'; // maandishi ya kawaida
const mono = 'IBMPlexMono'; // bei, namba, saa: kama risiti ya mashine

/// Mtindo wa "tactile print": karatasi, wino na rangi moja ya riso.
class Tone {
  const Tone({
    required this.bg,
    required this.card,
    required this.subtle,
    required this.ink,
    required this.muted,
    required this.rule,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.shadow,
    required this.grain,
  });

  final Color bg; // karatasi ya ukurasa
  final Color card; // karatasi nyeupe zaidi (kadi, viputo)
  final Color subtle; // karatasi iliyokolea (sehemu za kuandika)
  final Color ink; // maandishi, mipaka na vivuli vigumu
  final Color muted; // wino uliofifia
  final Color rule; // mistari ya kukata (perforation)
  final Color accent; // wino wa zambarau
  final Color onAccent;
  final Color accentSoft; // zambarau iliyochapishwa hafifu
  final Color shadow; // kivuli kigumu (bila blur)
  final double grain; // uzito wa chembe za karatasi

  static const light = Tone(
    bg: Color(0xFFF1EBDD),
    card: Color(0xFFFBF7EE),
    subtle: Color(0xFFE8E0CE),
    ink: Color(0xFF1E1B17),
    muted: Color(0xFF6A6256),
    rule: Color(0x591E1B17),
    accent: brand,
    onAccent: Color(0xFFFBF7EE),
    accentSoft: Color(0xFFE5D7E3),
    shadow: Color(0xFF1E1B17),
    grain: 0.55,
  );

  static const dark = Tone(
    bg: Color(0xFF1A1815),
    card: Color(0xFF24211D),
    subtle: Color(0xFF2E2A24),
    ink: Color(0xFFEEE6D4),
    muted: Color(0xFFA69C8B),
    rule: Color(0x59EEE6D4),
    accent: Color(0xFFD8B4E4),
    onAccent: Color(0xFF1E1220),
    accentSoft: Color(0xFF3A2B3C),
    shadow: Color(0xFF000000),
    grain: 0.35,
  );

  static Tone of(BuildContext context) => Theme.of(context).brightness == Brightness.dark ? dark : light;
}

RoundedRectangleBorder _cut(double r, [BorderSide side = BorderSide.none]) =>
    RoundedRectangleBorder(borderRadius: BorderRadius.circular(r), side: side);

ThemeData buildTheme(Brightness b) {
  final t = b == Brightness.dark ? Tone.dark : Tone.light;
  final inkLine = BorderSide(color: t.ink, width: 1.5);
  final scheme = ColorScheme.fromSeed(seedColor: brand, brightness: b).copyWith(
    primary: t.accent,
    onPrimary: t.onAccent,
    primaryContainer: t.accentSoft,
    onPrimaryContainer: t.ink,
    secondaryContainer: t.subtle,
    onSecondaryContainer: t.ink,
    surface: t.bg,
    onSurface: t.ink,
    onSurfaceVariant: t.muted,
    surfaceContainerLowest: t.card,
    surfaceContainerLow: t.card,
    surfaceContainer: t.card,
    surfaceContainerHigh: t.card,
    surfaceContainerHighest: t.subtle,
    outline: t.ink,
    outlineVariant: t.rule,
    surfaceTint: Colors.transparent,
    shadow: t.shadow,
  );

  final base = ThemeData(colorScheme: scheme, useMaterial3: true, brightness: b, fontFamily: sans);
  TextStyle? head(TextStyle? s, {double? size, FontWeight w = FontWeight.w600}) =>
      s?.copyWith(fontFamily: serif, fontWeight: w, fontSize: size, letterSpacing: -0.3, color: t.ink);
  final text = base.textTheme
      .apply(bodyColor: t.ink, displayColor: t.ink, fontFamily: sans)
      .copyWith(
        displaySmall: head(base.textTheme.displaySmall),
        headlineMedium: head(base.textTheme.headlineMedium),
        headlineSmall: head(base.textTheme.headlineSmall),
        titleLarge: head(base.textTheme.titleLarge, size: 22),
        titleMedium: base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600, color: t.ink),
      );
  final button = ButtonStyle(
    shape: WidgetStatePropertyAll(_cut(6, inkLine)),
    elevation: const WidgetStatePropertyAll(0),
    minimumSize: const WidgetStatePropertyAll(Size(48, 48)), // eneo la kugusa >= 48px
    textStyle: const WidgetStatePropertyAll(TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
  );

  return base.copyWith(
    scaffoldBackgroundColor: t.bg,
    canvasColor: t.bg,
    textTheme: text,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    splashFactory: NoSplash.splashFactory, // karatasi haina "ripple"; vitufe vinabonyea badala yake
    highlightColor: t.ink.withValues(alpha: 0.06),
    hoverColor: t.ink.withValues(alpha: 0.04),
    // Kichwa cha ukurasa kama gazeti: serif, na mstari mzito chini.
    appBarTheme: AppBarTheme(
      backgroundColor: t.bg,
      foregroundColor: t.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false, // kichwa kushoto kwenye vifaa vyote (Mac huweka katikati)
      shape: Border(bottom: BorderSide(color: t.ink, width: 2)),
      titleTextStyle: TextStyle(
        fontFamily: serif,
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: t.ink,
        letterSpacing: -0.4,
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
    dividerTheme: DividerThemeData(color: t.rule, thickness: 1, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: t.card,
      hintStyle: TextStyle(color: t.muted),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: inkLine),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: inkLine),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: t.accent, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: scheme.error, width: 1.5),
      ),
    ),
    cardTheme: CardThemeData(
      color: t.card,
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: _cut(8, inkLine),
    ),
    filledButtonTheme: FilledButtonThemeData(style: button),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: button.copyWith(
        foregroundColor: WidgetStatePropertyAll(t.ink),
        backgroundColor: WidgetStatePropertyAll(t.card),
        side: WidgetStatePropertyAll(inkLine),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(style: button),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStatePropertyAll(t.ink),
        shape: WidgetStatePropertyAll(_cut(6)),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontWeight: FontWeight.w600, decoration: TextDecoration.underline),
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(style: ButtonStyle(shape: WidgetStatePropertyAll(_cut(6)))),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        side: WidgetStatePropertyAll(inkLine),
        shape: WidgetStatePropertyAll(_cut(6)),
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? t.accentSoft : t.card,
        ),
      ),
    ),
    chipTheme: ChipThemeData(shape: _cut(4, inkLine), backgroundColor: t.card),
    dialogTheme: DialogThemeData(
      backgroundColor: t.card,
      elevation: 0,
      shape: _cut(8, BorderSide(color: t.ink, width: 2)),
    ),
    snackBarTheme: SnackBarThemeData(
      shape: _cut(6),
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      backgroundColor: t.ink,
      contentTextStyle: TextStyle(fontFamily: sans, color: t.bg, fontSize: 14),
      actionTextColor: b == Brightness.dark ? brand : Tone.dark.accent,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: t.card,
      elevation: 0,
      showDragHandle: true, // shika na uvute chini kufunga
      dragHandleColor: t.ink,
      dragHandleSize: const Size(40, 4),
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
        side: BorderSide(color: t.ink, width: 2),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(color: t.card, elevation: 0, shape: _cut(6, inkLine)),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: t.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 66,
      indicatorColor: t.accentSoft,
      indicatorShape: _cut(6, BorderSide(color: t.ink, width: 1.2)),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: s.contains(WidgetState.selected) ? t.ink : t.muted),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 12,
          color: s.contains(WidgetState.selected) ? t.ink : t.muted,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: t.bg,
      elevation: 0,
      indicatorColor: t.accentSoft,
      indicatorShape: _cut(6, BorderSide(color: t.ink, width: 1.2)),
      selectedIconTheme: IconThemeData(color: t.ink),
      unselectedIconTheme: IconThemeData(color: t.muted),
      selectedLabelTextStyle: TextStyle(fontSize: 12, color: t.ink, fontWeight: FontWeight.w600),
      unselectedLabelTextStyle: TextStyle(fontSize: 12, color: t.muted),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: t.ink,
      unselectedLabelColor: t.muted,
      indicator: UnderlineTabIndicator(borderSide: BorderSide(color: t.accent, width: 3)),
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: Colors.transparent,
      labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w400, fontSize: 14),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    listTileTheme: ListTileThemeData(iconColor: t.muted, selectedColor: t.ink, selectedTileColor: t.accentSoft),
    badgeTheme: BadgeThemeData(backgroundColor: const Color(0xFFD1432F), textColor: t.card),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: t.ink),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: t.ink, borderRadius: BorderRadius.circular(4)),
      textStyle: TextStyle(color: t.bg, fontFamily: mono, fontSize: 12),
    ),
  );
}
