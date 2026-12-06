import 'package:flutter/material.dart';

import 'ux.dart';

const brand = Color(0xFF4A154B); // zambarau ya ofisi

ThemeData buildTheme(Brightness b) {
  final scheme = ColorScheme.fromSeed(seedColor: brand, brightness: b);
  final button = ButtonStyle(
    shape: WidgetStatePropertyAll(smooth(14)),
    minimumSize: const WidgetStatePropertyAll(Size(48, 48)), // eneo la kugusa >= 48px
  );
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    // Zambarau ya app juu, hata kwenye dark mode.
    appBarTheme: AppBarTheme(
      backgroundColor: b == Brightness.light ? brand : const Color(0xFF35113A),
      foregroundColor: Colors.white,
      centerTitle: false, // kichwa kushoto kwenye vifaa vyote (Mac huweka katikati)
    ),
    // Mabadiliko ya kurasa: Android = predictive back (unaona ukurasa wa nyuma
    // ukivuta), iOS/Mac = Cupertino swipe, web/desktop = fade laini.
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
    }),
    // Kona laini za mfululizo (superellipse) kila mahali.
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
    ),
    cardTheme: CardThemeData(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      shape: smooth(18),
    ),
    filledButtonTheme: FilledButtonThemeData(style: button),
    outlinedButtonTheme: OutlinedButtonThemeData(style: button),
    elevatedButtonTheme: ElevatedButtonThemeData(style: button),
    textButtonTheme: TextButtonThemeData(style: ButtonStyle(shape: WidgetStatePropertyAll(smooth(12)))),
    chipTheme: ChipThemeData(shape: smooth(10)),
    dialogTheme: DialogThemeData(shape: smooth(28)),
    floatingActionButtonTheme: FloatingActionButtonThemeData(shape: smooth(18)),
    snackBarTheme: SnackBarThemeData(shape: smooth(14), behavior: SnackBarBehavior.floating),
    bottomSheetTheme: const BottomSheetThemeData(
      showDragHandle: true, // shika na uvute chini kufunga
      shape: RoundedSuperellipseBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    popupMenuTheme: PopupMenuThemeData(shape: smooth(14)),
  );
}
