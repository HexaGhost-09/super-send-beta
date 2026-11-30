import 'package:flutter/material.dart';
import 'app_palette.dart';

const String kAppName = 'Super Send';
const String kAppVersion = 'v0.2.0';

class AppTheme {
  static ThemeData get light => _build(Brightness.light, AppPalette.light);
  static ThemeData get dark => _build(Brightness.dark, AppPalette.dark);

  static ThemeData _build(Brightness b, AppPalette p) => ThemeData(
    useMaterial3: true,
    brightness: b,
    // Inter is bundled under its open font licence. SF Pro is not embedded:
    // Apple's licence restricts it to Apple-platform UI mockups.
    fontFamily: 'Inter',
    textTheme: const TextTheme(
      displayLarge: TextStyle(fontWeight: FontWeight.w700, letterSpacing: -1.1),
      displayMedium: TextStyle(fontWeight: FontWeight.w700, letterSpacing: -0.8),
      displaySmall: TextStyle(fontWeight: FontWeight.w700, letterSpacing: -0.5),
      headlineLarge: TextStyle(fontWeight: FontWeight.w700, letterSpacing: -0.6),
      headlineMedium: TextStyle(fontWeight: FontWeight.w600, letterSpacing: -0.35),
      headlineSmall: TextStyle(fontWeight: FontWeight.w600, letterSpacing: -0.2),
      titleLarge: TextStyle(fontWeight: FontWeight.w600, letterSpacing: -0.2),
      titleMedium: TextStyle(fontWeight: FontWeight.w600),
      titleSmall: TextStyle(fontWeight: FontWeight.w500),
      bodyLarge: TextStyle(fontWeight: FontWeight.w400, height: 1.35),
      bodyMedium: TextStyle(fontWeight: FontWeight.w400, height: 1.35),
      bodySmall: TextStyle(fontWeight: FontWeight.w400, height: 1.3),
      labelLarge: TextStyle(fontWeight: FontWeight.w600),
      labelMedium: TextStyle(fontWeight: FontWeight.w500),
      labelSmall: TextStyle(fontWeight: FontWeight.w500),
    ),
    scaffoldBackgroundColor: p.background,
    colorScheme: ColorScheme.fromSeed(seedColor: p.accent, brightness: b)
        .copyWith(primary: p.accent, secondary: p.accentEnd, error: p.danger),
    inputDecorationTheme: InputDecorationTheme(
      border: InputBorder.none,
      hintStyle: TextStyle(color: p.textSecondary),
    ),
    extensions: [p],
  );
}
