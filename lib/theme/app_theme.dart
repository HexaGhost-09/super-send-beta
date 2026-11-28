import 'package:flutter/material.dart';
import 'app_palette.dart';

const String kAppName = 'Super Send';
const String kAppVersion = 'v0.1.6';

class AppTheme {
  static ThemeData get light => _build(Brightness.light, AppPalette.light);
  static ThemeData get dark => _build(Brightness.dark, AppPalette.dark);

  static ThemeData _build(Brightness b, AppPalette p) {
    return ThemeData(
      useMaterial3: true,
      brightness: b,
      fontFamily: 'Inter', // bundle Inter in pubspec (see README)
      scaffoldBackgroundColor: p.background,
      colorScheme: ColorScheme.fromSeed(seedColor: p.accent, brightness: b)
          .copyWith(primary: p.accent, secondary: p.accentEnd, error: p.danger),
      extensions: [p],
    );
  }
}
