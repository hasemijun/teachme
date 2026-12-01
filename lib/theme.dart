import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// App palette: off-white background with a slate-blue and an orange accent.
class AppColors {
  AppColors._();

  /// Page background (off-white).
  static const cream = Color(0xFFE8D8C9);

  /// Raised tiles and cards, a little lighter than the background.
  static const tile = Color(0xFFF5EEE7);

  /// Small circles that hold icons.
  static const bubble = Color(0xFFFFFAF5);

  /// Accent 1: highlighted tiles, primary buttons, selected items.
  static const blue = Color(0xFF4B607F);

  /// Accent 2: the summary card, progress, badges. Always use [ink] on it.
  static const orange = Color(0xFFF3701E);

  /// Main text.
  static const ink = Color(0xFF1F1D1B);

  /// Secondary text on [cream] and [tile].
  static const muted = Color(0xFF5C5249);

  /// Secondary text on [orange].
  static const onOrangeMuted = Color(0xFF3D2414);

  /// Hairlines and dashed dividers.
  static const line = Color(0x1F1F1D1B);
}

/// Large text and large touch targets for older users.
ThemeData buildTheme() {
  // Android's system font, named so button labels match the rest of the text.
  const buttonText = TextStyle(
    fontFamily: 'Roboto',
    fontSize: 20,
    fontWeight: FontWeight.w700,
  );
  const stadium = StadiumBorder();

  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.blue,
    onPrimary: Colors.white,
    primaryContainer: AppColors.blue,
    onPrimaryContainer: Colors.white,
    secondary: AppColors.orange,
    onSecondary: AppColors.ink,
    secondaryContainer: AppColors.orange,
    onSecondaryContainer: AppColors.ink,
    tertiary: AppColors.blue,
    onTertiary: Colors.white,
    error: Color(0xFFB3261E),
    onError: Colors.white,
    surface: AppColors.cream,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.muted,
    surfaceContainerLowest: AppColors.bubble,
    surfaceContainerLow: AppColors.tile,
    surfaceContainer: AppColors.tile,
    surfaceContainerHigh: AppColors.tile,
    surfaceContainerHighest: AppColors.tile,
    outline: AppColors.muted,
    outlineVariant: AppColors.line,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.cream,
    textTheme: const TextTheme(
      displaySmall: TextStyle(
        fontSize: 52,
        fontWeight: FontWeight.w900,
        letterSpacing: -1.5,
        height: 1.0,
      ),
      headlineMedium: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.8,
      ),
      titleLarge: TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
      ),
      titleMedium: TextStyle(
        fontSize: 21,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.2,
        height: 1.2,
      ),
      bodyLarge: TextStyle(fontSize: 21, height: 1.4),
      bodyMedium: TextStyle(fontSize: 18, height: 1.35),
      bodySmall: TextStyle(fontSize: 16, height: 1.3),
      labelLarge: buttonText,
    ).apply(bodyColor: AppColors.ink, displayColor: AppColors.ink),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.cream,
      foregroundColor: AppColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'Roboto',
        fontSize: 22,
        fontWeight: FontWeight.w800,
        color: AppColors.ink,
      ),
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
    ),
    cardTheme: const CardThemeData(
      color: AppColors.tile,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(28)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.blue,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(60),
        textStyle: buttonText,
        shape: stadium,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.ink,
        minimumSize: const Size.fromHeight(60),
        textStyle: buttonText,
        shape: stadium,
        side: const BorderSide(color: AppColors.ink, width: 1.5),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.blue,
        minimumSize: const Size.fromHeight(52),
        textStyle: buttonText,
        shape: stadium,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: AppColors.tile,
        foregroundColor: AppColors.ink,
        selectedBackgroundColor: AppColors.blue,
        selectedForegroundColor: Colors.white,
        side: BorderSide.none,
        minimumSize: const Size(0, 56),
        textStyle: buttonText,
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: AppColors.tile,
      labelStyle: TextStyle(fontFamily: 'Roboto', fontSize: 19, color: AppColors.muted),
      floatingLabelStyle: TextStyle(fontFamily: 'Roboto', fontSize: 19, color: AppColors.blue),
      contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(20)),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(20)),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(20)),
        borderSide: BorderSide(color: AppColors.blue, width: 2),
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.orange,
      linearTrackColor: AppColors.line,
      circularTrackColor: AppColors.line,
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: AppColors.ink,
      contentTextStyle: TextStyle(fontFamily: 'Roboto', fontSize: 18, color: Colors.white),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(18)),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: AppColors.tile,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(28)),
      ),
      titleTextStyle: TextStyle(
        fontFamily: 'Roboto',
        fontSize: 24,
        fontWeight: FontWeight.w800,
        color: AppColors.ink,
      ),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.line, thickness: 1),
    expansionTileTheme: const ExpansionTileThemeData(
      shape: Border(),
      collapsedShape: Border(),
      iconColor: AppColors.blue,
      collapsedIconColor: AppColors.ink,
      tilePadding: EdgeInsets.symmetric(horizontal: 20, vertical: 6),
    ),
  );
}
