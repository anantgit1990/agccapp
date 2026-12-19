import 'package:flutter/material.dart';

/// AG Capital Connect palette: deep navy with a gold accent, used by all three modules.
class AppColors {
  static const navy = Color(0xFF0B2545);
  static const navyDark = Color(0xFF071A33);
  static const navyLight = Color(0xFF1D3B66);
  static const gold = Color(0xFFC9A24D);
  static const goldLight = Color(0xFFF3E7C6);
  static const background = Color(0xFFF4F6FA);
  static const border = Color(0xFFDDE3EC);
  static const muted = Color(0xFF5F6B7A);

  static const success = Color(0xFF1E7B45);
  static const successBg = Color(0xFFE3F5E9);
  static const warning = Color(0xFF9A6200);
  static const warningBg = Color(0xFFFFF3D6);
  static const danger = Color(0xFFB3261E);
  static const dangerBg = Color(0xFFFCE6E6);
  static const info = Color(0xFF1F5FA8);
  static const infoBg = Color(0xFFE2EEFB);
  static const neutralBg = Color(0xFFEDEFF3);
}

ThemeData buildTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: AppColors.navy,
        primary: AppColors.navy,
        onPrimary: Colors.white,
        secondary: AppColors.gold,
        onSecondary: AppColors.navyDark,
        surface: Colors.white,
      ).copyWith(
        primaryContainer: const Color(0xFFDCE6F5),
        onPrimaryContainer: AppColors.navyDark,
      );

  final rounded = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
  );
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.navyDark,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w700,
        color: AppColors.navyDark,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.navy, width: 1.6),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        textStyle: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600),
        shape: rounded,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 46),
        foregroundColor: AppColors.navy,
        side: const BorderSide(color: AppColors.border),
        shape: rounded,
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: StadiumBorder(side: BorderSide(color: AppColors.border)),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: AppColors.navy,
      unselectedLabelColor: AppColors.muted,
      indicatorColor: AppColors.gold,
      labelStyle: TextStyle(fontWeight: FontWeight.w700),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: AppColors.goldLight,
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    ),
  );
}

/// Gold call-to-action, as on the welcome and login screens.
final goldButtonStyle = FilledButton.styleFrom(
  backgroundColor: AppColors.gold,
  foregroundColor: AppColors.navyDark,
  minimumSize: const Size.fromHeight(50),
  textStyle: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
);
