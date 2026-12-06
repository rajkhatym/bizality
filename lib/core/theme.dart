import 'package:flutter/material.dart';

import 'ux.dart';

const brand = Color(0xFF4A154B); // zambarau ya ofisi: accent tu, si mandharinyuma

/// Rangi chache za minimalist: mandharinyuma moja, uso mmoja hafifu, mstari
/// mmoja, maandishi ya aina mbili, na accent moja.
class Tone {
  const Tone({
    required this.bg,
    required this.subtle,
    required this.line,
    required this.text,
    required this.muted,
    required this.accent,
    required this.accentSoft,
  });

  final Color bg; // mandharinyuma ya kila ukurasa
  final Color subtle; // sehemu za kuandika, viputo vya wengine, skeleton
  final Color line; // mistari myembamba (hairline)
  final Color text;
  final Color muted;
  final Color accent;
  final Color accentSoft; // viputo vyako, kilichochaguliwa

  static const light = Tone(
    bg: Color(0xFFFFFFFF),
    subtle: Color(0xFFF4F4F5),
    line: Color(0xFFE8E8EA),
    text: Color(0xFF111113),
    muted: Color(0xFF6E6E76),
    accent: brand,
    accentSoft: Color(0xFFF2ECF3),
  );

  static const dark = Tone(
    bg: Color(0xFF0E0E10),
    subtle: Color(0xFF1A1A1D),
    line: Color(0xFF26262A),
    text: Color(0xFFEDEDEF),
    muted: Color(0xFF9B9BA3),
    accent: Color(0xFFD7B4E2),
    accentSoft: Color(0xFF2A2230),
  );

  static Tone of(BuildContext context) => Theme.of(context).brightness == Brightness.dark ? dark : light;
}

ThemeData buildTheme(Brightness b) {
  final t = b == Brightness.dark ? Tone.dark : Tone.light;
  final scheme = ColorScheme.fromSeed(seedColor: brand, brightness: b).copyWith(
    primary: t.accent,
    onPrimary: b == Brightness.dark ? const Color(0xFF1E0F22) : Colors.white,
    primaryContainer: t.accentSoft,
    onPrimaryContainer: t.text,
    secondaryContainer: t.subtle,
    onSecondaryContainer: t.text,
    surface: t.bg,
    onSurface: t.text,
    onSurfaceVariant: t.muted,
    surfaceContainerLowest: t.bg,
    surfaceContainerLow: t.subtle,
    surfaceContainer: t.subtle,
    surfaceContainerHigh: t.bg,
    surfaceContainerHighest: t.subtle,
    outline: t.muted,
    outlineVariant: t.line,
    surfaceTint: Colors.transparent,
  );
  final hairline = BorderSide(color: t.line);
  final button = ButtonStyle(
    shape: WidgetStatePropertyAll(smooth(12)),
    elevation: const WidgetStatePropertyAll(0),
    minimumSize: const WidgetStatePropertyAll(Size(48, 48)), // eneo la kugusa >= 48px
  );
  final base = ThemeData(colorScheme: scheme, useMaterial3: true, brightness: b);
  final text = base.textTheme.apply(bodyColor: t.text, displayColor: t.text).copyWith(
        titleLarge: base.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600, letterSpacing: -0.2),
        titleMedium: base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      );

  return base.copyWith(
    scaffoldBackgroundColor: t.bg,
    canvasColor: t.bg,
    textTheme: text,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    splashFactory: InkSparkle.splashFactory,
    // App bar tupu: rangi ileile ya ukurasa, mstari mmoja mwembamba chini.
    appBarTheme: AppBarTheme(
      backgroundColor: t.bg,
      foregroundColor: t.text,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false, // kichwa kushoto kwenye vifaa vyote (Mac huweka katikati)
      shape: Border(bottom: hairline),
      titleTextStyle: text.titleLarge?.copyWith(color: t.text, fontSize: 20),
    ),
    // Mabadiliko ya kurasa: Android = predictive back, iOS = swipe, web/desktop = fade.
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
    }),
    dividerTheme: DividerThemeData(color: t.line, thickness: 1, space: 1),
    // Sehemu za kuandika: uso hafifu bila mpaka; mstari wa accent ukiandika.
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: t.subtle,
      hintStyle: TextStyle(color: t.muted),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      focusedBorder:
          OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: t.accent, width: 1.2)),
      errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: scheme.error, width: 1.2)),
    ),
    // Kadi: hakuna kivuli wala kijaza; mstari mwembamba tu.
    cardTheme: CardThemeData(
      color: t.bg,
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: smooth(16).copyWith(side: hairline),
    ),
    filledButtonTheme: FilledButtonThemeData(style: button),
    outlinedButtonTheme: OutlinedButtonThemeData(style: button.copyWith(side: WidgetStatePropertyAll(hairline))),
    elevatedButtonTheme: ElevatedButtonThemeData(style: button),
    textButtonTheme: TextButtonThemeData(style: ButtonStyle(shape: WidgetStatePropertyAll(smooth(12)))),
    iconButtonTheme: IconButtonThemeData(style: ButtonStyle(shape: WidgetStatePropertyAll(smooth(12)))),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        side: WidgetStatePropertyAll(hairline),
        shape: WidgetStatePropertyAll(smooth(12)),
      ),
    ),
    chipTheme: ChipThemeData(shape: smooth(10), side: hairline, backgroundColor: t.bg),
    dialogTheme: DialogThemeData(
      backgroundColor: t.bg,
      elevation: 0,
      shape: smooth(24).copyWith(side: hairline),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      shape: smooth(16),
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      backgroundColor: t.text,
      foregroundColor: t.bg,
    ),
    snackBarTheme: SnackBarThemeData(
      shape: smooth(12),
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      backgroundColor: t.text,
      contentTextStyle: TextStyle(color: t.bg),
      actionTextColor: b == Brightness.dark ? brand : Tone.dark.accent,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: t.bg,
      elevation: 0,
      showDragHandle: true, // shika na uvute chini kufunga
      dragHandleColor: t.line,
      shape: const RoundedSuperellipseBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: t.bg,
      elevation: 2,
      shadowColor: Colors.black26,
      shape: smooth(12).copyWith(side: hairline),
    ),
    // Urambazaji: rangi ya ukurasa, kilichochaguliwa ni uso hafifu tu.
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: t.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 64,
      indicatorColor: t.subtle,
      indicatorShape: smooth(12),
      iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(color: s.contains(WidgetState.selected) ? t.text : t.muted)),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
            fontSize: 12,
            color: s.contains(WidgetState.selected) ? t.text : t.muted,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w400,
          )),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: t.bg,
      elevation: 0,
      indicatorColor: t.subtle,
      indicatorShape: smooth(12),
      selectedIconTheme: IconThemeData(color: t.text),
      unselectedIconTheme: IconThemeData(color: t.muted),
      selectedLabelTextStyle: TextStyle(fontSize: 12, color: t.text, fontWeight: FontWeight.w600),
      unselectedLabelTextStyle: TextStyle(fontSize: 12, color: t.muted),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: t.text,
      unselectedLabelColor: t.muted,
      indicatorColor: t.text,
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: Colors.transparent,
      labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w400, fontSize: 14),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    listTileTheme: ListTileThemeData(iconColor: t.muted, selectedColor: t.text, selectedTileColor: t.subtle),
    badgeTheme: const BadgeThemeData(backgroundColor: Color(0xFFE5484D), textColor: Colors.white),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: t.text),
  );
}
