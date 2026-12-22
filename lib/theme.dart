import 'package:flutter/material.dart';

/// ParchiPe brand colours.
class Brand {
  static const ink = Color(0xFF14213D); // deep navy: trust, "pakka"
  static const marigold = Color(0xFFFCA311); // highlight / doubtful line
  static const doubt = Color(0xFFFFF3C4); // yellow row background
  static const green = Color(0xFF1B9C5A); // paid / pakka / WhatsApp-ish
  static const red = Color(0xFFD64545); // overdue / low stock
  static const paper = Color(0xFFF7F5F0); // parchi paper background
}

ThemeData buildTheme() {
  final base = ColorScheme.fromSeed(
    seedColor: Brand.ink,
    primary: Brand.ink,
    secondary: Brand.marigold,
    surface: Colors.white,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: base,
    scaffoldBackgroundColor: Brand.paper,
    appBarTheme: const AppBarTheme(
      backgroundColor: Brand.paper,
      foregroundColor: Brand.ink,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.black.withValues(alpha: 0.06)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: Color(0xFFFFE3A8),
    ),
  );
}
