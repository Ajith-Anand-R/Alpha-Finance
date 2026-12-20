import 'package:flutter/material.dart';

/// Flagship Material 3 Design System for Alpha Finance.
/// Inspired by modern fintech design: deep emerald-obsidian contrast, warm gold
/// accents, crisp hairline borders, generous spacing, and high accessibility.
class AlphaTheme {
  static const emerald = Color(0xFF0B8A6E);
  static const emeraldDeep = Color(0xFF062C27);
  static const emeraldMid = Color(0xFF0A4F45);
  static const emeraldBright = Color(0xFF2EE59D);
  static const gold = Color(0xFFD98A1F);
  static const goldSoft = Color(0xFFF6C453);
  static const coral = Color(0xFFE04F5F);
  static const incomeTeal = Color(0xFF0EA97D);
  static const indigo = Color(0xFF4263EB);
  static const violet = Color(0xFF7C3AED);
  static const slate = Color(0xFF64748B);

  static const lightBg = Color(0xFFF4F7F6);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightBorder = Color(0xFFE4ECEA);
  static const lightTextPrimary = Color(0xFF0B1F1C);
  static const lightTextSecondary = Color(0xFF5A6E6A);

  static const darkBg = Color(0xFF070C0B);
  static const darkSurface = Color(0xFF0F1817);
  static const darkSurfaceElevated = Color(0xFF152220);
  static const darkBorder = Color(0xFF1F312E);
  static const darkTextPrimary = Color(0xFFECF4F2);
  static const darkTextSecondary = Color(0xFF93AAA5);

  static const chartPalette = [
    Color(0xFF0B8A6E),
    Color(0xFF4263EB),
    Color(0xFFD98A1F),
    Color(0xFF7C3AED),
    Color(0xFFE04F5F),
    Color(0xFF0891B2),
    Color(0xFF65A30D),
  ];

  static const LinearGradient heroGradient = LinearGradient(
    colors: [emeraldDeep, emeraldMid, Color(0xFF0C6B58)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient authGradient = LinearGradient(
    colors: [Color(0xFF041C19), Color(0xFF073A32), Color(0xFF0B6E59)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: emerald,
      brightness: Brightness.light,
      primary: emerald,
      secondary: gold,
      tertiary: indigo,
      error: coral,
      surface: lightSurface,
      onSurface: lightTextPrimary,
      onSurfaceVariant: lightTextSecondary,
      surfaceContainerHighest: const Color(0xFFEAF1EF),
      primaryContainer: const Color(0xFFDDF3EC),
      onPrimaryContainer: emeraldDeep,
      secondaryContainer: const Color(0xFFFDF2DF),
      onSecondaryContainer: const Color(0xFF5C3A05),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: lightBg,
      textTheme: _buildTextTheme(lightTextPrimary, lightTextSecondary),
      appBarTheme: const AppBarTheme(
        backgroundColor: lightBg,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: lightTextPrimary,
          fontSize: 21,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
        iconTheme: IconThemeData(color: lightTextPrimary),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: lightSurface,
        surfaceTintColor: Colors.transparent,
        margin: const EdgeInsets.symmetric(vertical: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: lightBorder, width: 1),
        ),
      ),
      dividerTheme: const DividerThemeData(color: lightBorder, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF8FBFA),
        hintStyle: const TextStyle(color: lightTextSecondary, fontSize: 14),
        labelStyle: const TextStyle(color: lightTextSecondary, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFD5E2DF)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFD5E2DF)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: emerald, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: coral, width: 1.4),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 50),
          backgroundColor: emerald,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: 0.1),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          foregroundColor: lightTextPrimary,
          side: const BorderSide(color: Color(0xFFCCDAD7)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: const BorderSide(color: lightBorder),
        selectedColor: emerald.withValues(alpha: 0.14),
        labelStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: lightTextPrimary),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        backgroundColor: lightSurface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: emerald.withValues(alpha: 0.14),
        indicatorShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: 0,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? emerald : lightTextSecondary,
            size: 23,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 11,
            color: states.contains(WidgetState.selected) ? emerald : lightTextSecondary,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: emerald,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: lightSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: lightSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: emeraldDeep,
        contentTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: emerald,
        unselectedLabelColor: lightTextSecondary,
        indicatorColor: emerald,
        indicatorSize: TabBarIndicatorSize.label,
        labelStyle: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
        unselectedLabelStyle: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
      ),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: emeraldBright,
      brightness: Brightness.dark,
      primary: emeraldBright,
      secondary: goldSoft,
      tertiary: const Color(0xFF818CF8),
      error: const Color(0xFFFF6B7B),
      surface: darkSurface,
      onSurface: darkTextPrimary,
      onSurfaceVariant: darkTextSecondary,
      surfaceContainerHighest: darkSurfaceElevated,
      primaryContainer: const Color(0xFF10312A),
      onPrimaryContainer: emeraldBright,
      secondaryContainer: const Color(0xFF2D2412),
      onSecondaryContainer: goldSoft,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: darkBg,
      textTheme: _buildTextTheme(darkTextPrimary, darkTextSecondary),
      appBarTheme: const AppBarTheme(
        backgroundColor: darkBg,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: darkTextPrimary,
          fontSize: 21,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
        iconTheme: IconThemeData(color: darkTextPrimary),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: darkSurface,
        surfaceTintColor: Colors.transparent,
        margin: const EdgeInsets.symmetric(vertical: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: darkBorder, width: 1),
        ),
      ),
      dividerTheme: const DividerThemeData(color: darkBorder, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF0B1312),
        hintStyle: const TextStyle(color: darkTextSecondary, fontSize: 14),
        labelStyle: const TextStyle(color: darkTextSecondary, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF253A37)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF253A37)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: emeraldBright, width: 1.8),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 50),
          backgroundColor: emeraldBright,
          foregroundColor: const Color(0xFF04211A),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: 0.1),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          foregroundColor: darkTextPrimary,
          side: const BorderSide(color: Color(0xFF2B423E)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: const BorderSide(color: darkBorder),
        selectedColor: emeraldBright.withValues(alpha: 0.16),
        labelStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: darkTextPrimary),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        backgroundColor: const Color(0xFF0B1211),
        surfaceTintColor: Colors.transparent,
        indicatorColor: emeraldBright.withValues(alpha: 0.16),
        indicatorShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: 0,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? emeraldBright : darkTextSecondary,
            size: 23,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 11,
            color: states.contains(WidgetState.selected) ? emeraldBright : darkTextSecondary,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: emeraldBright,
        foregroundColor: const Color(0xFF04211A),
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: darkSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: darkSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: darkSurfaceElevated,
        contentTextStyle: const TextStyle(color: darkTextPrimary, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: emeraldBright,
        unselectedLabelColor: darkTextSecondary,
        indicatorColor: emeraldBright,
        indicatorSize: TabBarIndicatorSize.label,
        labelStyle: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
        unselectedLabelStyle: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
      ),
    );
  }

  static ThemeData amoled() {
    final theme = dark();
    const panel = Color(0xFF0B0B0B);
    return theme.copyWith(
      scaffoldBackgroundColor: Colors.black,
      colorScheme: theme.colorScheme.copyWith(surface: Colors.black, surfaceContainer: panel),
      appBarTheme: theme.appBarTheme.copyWith(backgroundColor: Colors.black),
      cardTheme: theme.cardTheme.copyWith(color: panel),
      navigationBarTheme: theme.navigationBarTheme.copyWith(backgroundColor: Colors.black),
      dialogTheme: theme.dialogTheme.copyWith(backgroundColor: panel),
      bottomSheetTheme: theme.bottomSheetTheme.copyWith(backgroundColor: panel),
    );
  }

  static TextTheme _buildTextTheme(Color primary, Color secondary) => TextTheme(
        headlineMedium: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: primary, letterSpacing: -0.6),
        titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: primary, letterSpacing: -0.4),
        titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: primary, letterSpacing: -0.2),
        bodyLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: primary),
        bodyMedium: TextStyle(fontSize: 13.5, color: secondary),
        labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: primary),
        labelSmall: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: secondary, letterSpacing: 0.4),
      );
}
