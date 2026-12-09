import 'package:material_ui/material_ui.dart';

/// Trenser brand colours. Gold is reserved for milestone cheers.
class BrandColors {
  static const primary = Color(0xFF1D5FD1);
  static const navy = Color(0xFF0B2A5B);
  static const sky = Color(0xFFE8F0FC);
  static const gold = Color(0xFFF5B83D);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: BrandColors.primary,
    primary: BrandColors.primary,
    secondary: BrandColors.navy,
    surface: Colors.white,
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: const Color(0xFFF4F7FC),
    appBarTheme: const AppBarTheme(
      backgroundColor: BrandColors.navy,
      foregroundColor: Colors.white,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: BrandColors.primary,
        minimumSize: const Size(48, 48),
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      indicatorColor: BrandColors.sky,
    ),
  );
}
