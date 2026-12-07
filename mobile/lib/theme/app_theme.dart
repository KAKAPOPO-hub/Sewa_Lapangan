import 'package:flutter/material.dart';

abstract final class CourtColors {
  static const primary = Color(0xFF137A45);
  static const primaryDark = Color(0xFF0C5A33);
  static const secondary = Color(0xFF2A9D64);
  static const lightGreen = Color(0xFFE7F4EC);
  static const background = Color(0xFFF4F7F4);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFEDF3EE);
  static const primaryText = Color(0xFF17211B);
  static const secondaryText = Color(0xFF5D6A61);
  static const border = Color(0xFFDDE6DF);
  static const controlBorder = Color(0xFF7B8D81);
  static const success = Color(0xFF137A45);
  static const successSurface = Color(0xFFE7F4EC);
  static const warning = Color(0xFF8A5700);
  static const warningSurface = Color(0xFFFFF3DA);
  static const error = Color(0xFFB93D3D);
  static const errorSurface = Color(0xFFFCEDED);
}

abstract final class CourtSpacing {
  static const small = 8.0;
  static const medium = 13.0;
  static const large = 21.0;
  static const extraLarge = 34.0;
}

abstract final class CourtRadius {
  static const small = 8.0;
  static const control = 14.0;
  static const card = 18.0;
  static const sheet = 28.0;
  static const banner = 24.0;
}

abstract final class CourtTheme {
  static ThemeData get light {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: CourtColors.primary,
          brightness: Brightness.light,
        ).copyWith(
          primary: CourtColors.primary,
          onPrimary: Colors.white,
          secondary: CourtColors.secondary,
          surface: CourtColors.surface,
          error: CourtColors.error,
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: CourtColors.background,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      appBarTheme: const AppBarTheme(
        backgroundColor: CourtColors.background,
        foregroundColor: CourtColors.primaryText,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 20,
        titleTextStyle: TextStyle(
          color: CourtColors.primaryText,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
        iconTheme: IconThemeData(color: CourtColors.primaryText),
      ),
      cardTheme: CardThemeData(
        color: CourtColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: CourtSpacing.medium),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CourtRadius.card),
          side: const BorderSide(color: CourtColors.border),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: CourtColors.border,
        thickness: 1,
        space: 1,
      ),
      iconTheme: const IconThemeData(color: CourtColors.primaryText),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: CourtColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: CourtSpacing.large,
          vertical: 17,
        ),
        labelStyle: const TextStyle(
          color: CourtColors.secondaryText,
          fontWeight: FontWeight.w600,
        ),
        floatingLabelStyle: const TextStyle(
          color: CourtColors.primary,
          fontWeight: FontWeight.w700,
        ),
        hintStyle: const TextStyle(color: CourtColors.secondaryText),
        prefixIconColor: CourtColors.secondaryText,
        suffixIconColor: CourtColors.secondaryText,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(CourtRadius.control),
          borderSide: const BorderSide(color: CourtColors.controlBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(CourtRadius.control),
          borderSide: const BorderSide(color: CourtColors.controlBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(CourtRadius.control),
          borderSide: const BorderSide(color: CourtColors.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(CourtRadius.control),
          borderSide: const BorderSide(color: CourtColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(CourtRadius.control),
          borderSide: const BorderSide(color: CourtColors.error, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: CourtColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: CourtColors.primary.withValues(alpha: 0.38),
          disabledForegroundColor: Colors.white.withValues(alpha: 0.8),
          minimumSize: const Size(0, 52),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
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
          minimumSize: const Size(0, 48),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
          side: const BorderSide(color: CourtColors.controlBorder, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(CourtRadius.control),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: CourtSpacing.large,
            vertical: CourtSpacing.medium,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: CourtColors.primary,
          minimumSize: const Size(44, 44),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(CourtRadius.small),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: CourtColors.surface,
        selectedColor: CourtColors.lightGreen,
        side: const BorderSide(color: CourtColors.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CourtRadius.small),
        ),
        labelStyle: const TextStyle(
          color: CourtColors.primaryText,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: const TextStyle(
          color: CourtColors.primary,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: CourtColors.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: false,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(CourtRadius.sheet),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: CourtColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CourtRadius.card),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: CourtColors.primaryText,
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CourtRadius.control),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: CourtColors.primary,
        linearTrackColor: CourtColors.lightGreen,
        circularTrackColor: CourtColors.lightGreen,
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: CourtColors.surface,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: CourtColors.primary,
        headerForegroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CourtRadius.card),
        ),
      ),
      textTheme: const TextTheme(
        displaySmall: TextStyle(
          color: CourtColors.primaryText,
          fontSize: 32,
          height: 1.15,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.8,
        ),
        headlineMedium: TextStyle(
          color: CourtColors.primaryText,
          fontSize: 28,
          height: 1.2,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
        ),
        headlineSmall: TextStyle(
          color: CourtColors.primaryText,
          fontSize: 24,
          height: 1.25,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
        titleLarge: TextStyle(
          color: CourtColors.primaryText,
          fontSize: 20,
          height: 1.3,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
        titleMedium: TextStyle(
          color: CourtColors.primaryText,
          fontSize: 16,
          height: 1.35,
          fontWeight: FontWeight.w700,
        ),
        titleSmall: TextStyle(
          color: CourtColors.primaryText,
          fontSize: 14,
          height: 1.35,
          fontWeight: FontWeight.w700,
        ),
        bodyLarge: TextStyle(
          color: CourtColors.primaryText,
          fontSize: 16,
          height: 1.5,
        ),
        bodyMedium: TextStyle(
          color: CourtColors.primaryText,
          fontSize: 14,
          height: 1.45,
        ),
        bodySmall: TextStyle(
          color: CourtColors.secondaryText,
          fontSize: 13,
          height: 1.45,
        ),
        labelLarge: TextStyle(
          color: CourtColors.primaryText,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
        labelMedium: TextStyle(
          color: CourtColors.secondaryText,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
