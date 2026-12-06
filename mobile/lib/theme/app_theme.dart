import 'package:flutter/material.dart';

abstract final class CourtColors {
  static const primary = Color(0xFF16834A);
  static const secondary = Color(0xFF25A866);
  static const lightGreen = Color(0xFFE8F5EC);
  static const background = Color(0xFFF5F8F5);
  static const surface = Color(0xFFFFFFFF);
  static const primaryText = Color(0xFF202820);
  static const secondaryText = Color(0xFF78847B);
  static const border = Color(0xFFE5ECE6);
  static const error = Color(0xFFD94A4A);
}

abstract final class CourtSpacing {
  static const small = 8.0;
  static const medium = 13.0;
  static const large = 21.0;
  static const extraLarge = 34.0;
}

abstract final class CourtRadius {
  static const small = 8.0;
  static const control = 13.0;
  static const card = 21.0;
  static const banner = 34.0;
}

abstract final class CourtTheme {
  static ThemeData get light {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: CourtColors.primary,
          brightness: Brightness.light,
        ).copyWith(
          primary: CourtColors.primary,
          secondary: CourtColors.secondary,
          surface: CourtColors.surface,
          error: CourtColors.error,
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: CourtColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: CourtColors.background,
        foregroundColor: CourtColors.primaryText,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: CourtColors.primaryText,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: CourtColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: CourtSpacing.medium),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CourtRadius.card),
          side: const BorderSide(color: CourtColors.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: CourtColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: CourtSpacing.large,
          vertical: CourtSpacing.medium,
        ),
        hintStyle: const TextStyle(color: CourtColors.secondaryText),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(CourtRadius.control),
          borderSide: const BorderSide(color: CourtColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(CourtRadius.control),
          borderSide: const BorderSide(color: CourtColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(CourtRadius.control),
          borderSide: const BorderSide(color: CourtColors.primary, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: CourtColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: CourtColors.primary.withValues(alpha: 0.35),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(CourtRadius.control),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: CourtSpacing.large,
            vertical: CourtSpacing.medium,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: CourtColors.primary,
          side: const BorderSide(color: CourtColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(CourtRadius.control),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: CourtSpacing.large,
            vertical: CourtSpacing.medium,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: CourtColors.primaryText,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CourtRadius.control),
        ),
      ),
      dividerTheme: const DividerThemeData(color: CourtColors.border),
      textTheme: const TextTheme(
        headlineSmall: TextStyle(
          color: CourtColors.primaryText,
          fontWeight: FontWeight.w700,
        ),
        titleLarge: TextStyle(
          color: CourtColors.primaryText,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: TextStyle(
          color: CourtColors.primaryText,
          fontWeight: FontWeight.w600,
        ),
        bodyMedium: TextStyle(color: CourtColors.primaryText),
        bodySmall: TextStyle(color: CourtColors.secondaryText),
      ),
    );
  }
}
