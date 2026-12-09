import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import '../widgets/glass.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.next, this.duration = const Duration(milliseconds: 2200)});
  final WidgetBuilder next;
  final Duration duration;
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..forward();
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer(widget.duration, () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        pageBuilder: (c, _, __) => widget.next(c),
        transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
        transitionDuration: const Duration(milliseconds: 400),
      ));
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fade = CurvedAnimation(parent: _c, curve: Curves.easeOut);
    return Scaffold(
      backgroundColor: p.splashTop,
      body: SizedBox.expand(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [p.splashTop, p.splashBottom],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned(left: -180, top: 100, child: _glow(500, context.isDark ? const Color(0xFF1E3E8A) : const Color(0xFF9CC8FF), 100)),
              Positioned(right: -187, top: 400, child: _glow(400, context.isDark ? const Color(0xFF3B2F8F) : const Color(0xFFB5A8F7), 100)),
              SafeArea(
                child: FadeTransition(
                  opacity: fade,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Spacer(flex: 5),
                        _icon(context),
                        const SizedBox(height: 28),
                        Text(kAppName, textAlign: TextAlign.center, style: ts(context, 34, FontWeight.w700)),
                        const SizedBox(height: 10),
                        Text(
                          'Good things. Shared simply.',
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          style: ts(context, 17, FontWeight.w400, color: p.textSecondary),
                        ),
                        const Spacer(flex: 6),
                        GlassCard(
                          radius: 18,
                          fillOpacity: .25,
                          shadowOpacity: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.shield_outlined, size: 17, color: p.textTertiary),
                            const SizedBox(width: 8),
                            Text('Private by design', style: ts(context, 13, FontWeight.w500, color: p.textTertiary)),
                          ]),
                        ),
                        const SizedBox(height: 18),
                        Text('Made for your everyday', textAlign: TextAlign.center, style: ts(context, 13, FontWeight.w400, color: p.textTertiary)),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _glow(double size, Color c, double blur) => IgnorePointer(
    child: ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: blur / 2, sigmaY: blur / 2),
      child: Container(width: size, height: size, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
    ),
  );

  Widget _icon(BuildContext context) => GlassCard(
    radius: 36, fillOpacity: .28, shadowOpacity: .12, shadowDy: 15, shadowBlur: 32,
    padding: const EdgeInsets.all(27),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Image.asset('assets/branding/app_icon.png', width: 79, height: 79, fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => const Icon(Icons.swap_horiz_rounded, size: 64)),
    ),
  );
}
