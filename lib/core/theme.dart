import 'package:flutter/material.dart';

const brand = Color(0xFF4A154B); // zambarau ya ofisi

ThemeData buildTheme(Brightness b) {
  final scheme = ColorScheme.fromSeed(seedColor: brand, brightness: b);
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    // Zambarau ya app juu, hata kwenye dark mode.
    appBarTheme: AppBarTheme(
      backgroundColor: b == Brightness.light ? brand : const Color(0xFF35113A),
      foregroundColor: Colors.white,
      centerTitle: false, // kichwa kushoto kwenye vifaa vyote (Mac huweka katikati)
    ),
    inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
    cardTheme: const CardThemeData(margin: EdgeInsets.symmetric(horizontal: 12, vertical: 6)),
  );
}
