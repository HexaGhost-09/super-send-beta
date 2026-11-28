import 'package:flutter/material.dart';

/// Colors read from the Figma file (light) plus a matching dark set.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.glowBlue,
    required this.glowViolet,
    required this.splashTop,
    required this.splashBottom,
    required this.glassFill,
    required this.glassStroke,
    required this.surface,
    required this.separator,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.chevron,
    required this.accent,
    required this.accentEnd,
    required this.accentTint,
    required this.tabSelected,
    required this.segmentTrack,
    required this.green,
    required this.greenTint,
    required this.danger,
    required this.shadow,
    required this.scrim,
    required this.chipClose,
  });

  final Color background, glowBlue, glowViolet, splashTop, splashBottom;
  final Color glassFill, glassStroke, surface, separator;
  final Color textPrimary, textSecondary, textTertiary, chevron;
  final Color accent, accentEnd, accentTint, tabSelected, segmentTrack;
  final Color green, greenTint, danger, shadow, scrim, chipClose;

  static const light = AppPalette(
    background: Color(0xFFF2F2F7),
    glowBlue: Color(0xFFDFEAFF),
    glowViolet: Color(0xFFE7E2FF),
    splashTop: Color(0xFFDCEEFF),
    splashBottom: Color(0xFFE9E2FF),
    glassFill: Color(0x99FFFFFF),
    glassStroke: Color(0xD9FFFFFF),
    surface: Color(0xFFFFFFFF),
    separator: Color(0xFFECECF1),
    textPrimary: Color(0xFF000000),
    textSecondary: Color(0xFF73737C),
    textTertiary: Color(0xFF747589),
    chevron: Color(0xFFB1B1B8),
    accent: Color(0xFF007AFF),
    accentEnd: Color(0xFF5E5CE6),
    accentTint: Color(0xFFEDF4FF),
    tabSelected: Color(0xCCDCE7FF),
    segmentTrack: Color(0xFFE4E5ED),
    green: Color(0xFF2A7950),
    greenTint: Color(0xFFEAF4EE),
    danger: Color(0xFFFF3B30),
    shadow: Color(0xFF263366),
    scrim: Color(0x2E263356),
    chipClose: Color(0xFFE7E8F0),
  );

  /// Dark variant (not in the Figma file; derived from the same system).
  static const dark = AppPalette(
    background: Color(0xFF07080D),
    glowBlue: Color(0xFF16275A),
    glowViolet: Color(0xFF2B2260),
    splashTop: Color(0xFF0B1426),
    splashBottom: Color(0xFF1A1535),
    glassFill: Color(0x1FFFFFFF),
    glassStroke: Color(0x29FFFFFF),
    surface: Color(0xFF1C1C1E),
    separator: Color(0xFF2C2C30),
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xFF9B9BA6),
    textTertiary: Color(0xFF9A9BB5),
    chevron: Color(0xFF5A5A63),
    accent: Color(0xFF0A84FF),
    accentEnd: Color(0xFF7D7AFF),
    accentTint: Color(0xFF14243F),
    tabSelected: Color(0xCC1E3A6B),
    segmentTrack: Color(0xFF1C1C1E),
    green: Color(0xFF4CD08A),
    greenTint: Color(0xFF12281D),
    danger: Color(0xFFFF453A),
    shadow: Color(0xFF000000),
    scrim: Color(0x99000000),
    chipClose: Color(0xFF2C2C30),
  );

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) =>
      t < 0.5 ? this : (other as AppPalette? ?? this);
}

extension PaletteX on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}

Color alpha(Color c, double o) => c.withAlpha((o * 255).round());
