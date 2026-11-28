import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_palette.dart';

/// Soft blue/violet glows behind every screen (Figma "ambient glow").
class AmbientBackground extends StatelessWidget {
  const AmbientBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ColoredBox(
      color: p.background,
      child: Stack(children: [
        Positioned(left: -120, top: -120, child: _glow(470, 370, p.glowBlue, 64)),
        Positioned(right: -97, top: 395, child: _glow(260, 360, p.glowViolet, 70)),
        Positioned.fill(child: child),
      ]),
    );
  }

  Widget _glow(double w, double h, Color c, double blur) => IgnorePointer(
        child: ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: blur / 2, sigmaY: blur / 2),
          child: Container(width: w, height: h, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
        ),
      );
}

/// Frosted glass surface: translucent fill, 1px light stroke, soft shadow.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.radius = 24,
    this.padding,
    this.fillOpacity,
    this.shadowOpacity = .05,
    this.shadowDy = 6,
    this.shadowBlur = 18,
  });
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;
  /// Light-mode white opacity override (Figma uses .25–.88 per component).
  final double? fillOpacity;
  final double shadowOpacity, shadowDy, shadowBlur;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final dark = context.isDark;
    final fill = (fillOpacity == null || dark) ? p.glassFill : alpha(Colors.white, fillOpacity!);
    final r = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: [
          BoxShadow(color: alpha(p.shadow, dark ? shadowOpacity * 4 : shadowOpacity), offset: Offset(0, shadowDy), blurRadius: shadowBlur),
        ],
      ),
      child: ClipRRect(
        borderRadius: r,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(color: fill, borderRadius: r, border: Border.all(color: p.glassStroke)),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Solid grouped card for list sections (Today / Yesterday / Settings).
class SolidCard extends StatelessWidget {
  const SolidCard({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(color: context.palette.surface, borderRadius: BorderRadius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: child,
      );
}

LinearGradient accentGradient(BuildContext c) {
  final p = c.palette;
  return LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, colors: [p.accent, p.accentEnd]);
}

TextStyle ts(BuildContext c, double size, FontWeight w, {Color? color}) =>
    TextStyle(fontSize: size, fontWeight: w, color: color ?? c.palette.textPrimary, height: 1.2);
