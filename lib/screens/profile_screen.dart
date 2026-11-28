import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import '../widgets/glass.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SafeArea(
      bottom: false,
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 24, 20, 120), children: [
        Text('Profile', style: ts(context, 34, FontWeight.w700)),
        const SizedBox(height: 20),
        Center(child: CircleAvatar(radius: 44, backgroundColor: p.accentTint, child: Icon(Icons.person_rounded, size: 44, color: p.accent))),
        const SizedBox(height: 14),
        Center(child: Text('AKK', style: ts(context, 22, FontWeight.w600))),
        const SizedBox(height: 5),
        Center(child: Text('akk@icloud.com', style: ts(context, 15, FontWeight.w400, color: p.textSecondary))),
        const SizedBox(height: 26),
        GlassCard(
          fillOpacity: .68,
          shadowOpacity: 0,
          padding: const EdgeInsets.all(20),
          child: Row(children: [
            SizedBox(
              width: 84,
              height: 84,
              child: CustomPaint(
                painter: _Ring(.64, p.segmentTrack, p.accent),
                child: Center(child: Text('64%', style: ts(context, 20, FontWeight.w600))),
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Room for more.', style: ts(context, 17, FontWeight.w600)),
                const SizedBox(height: 6),
                Text('6.4 GB of 10 GB used', style: ts(context, 13, FontWeight.w400, color: p.textSecondary)),
                const SizedBox(height: 10),
                Row(children: [
                  Text('Upgrade storage', style: ts(context, 15, FontWeight.w600, color: p.accent)),
                  const Spacer(),
                  Icon(Icons.chevron_right_rounded, size: 18, color: p.accent),
                ]),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 28),
        Padding(padding: const EdgeInsets.only(left: 12), child: Text('YOUR PREFERENCES', style: ts(context, 12, FontWeight.w600, color: p.textSecondary))),
        const SizedBox(height: 14),
        SolidCard(
          child: Column(children: [
            _tile(context, Icons.person_rounded, p.accent, 'Account details', false),
            _tile(context, Icons.notifications_rounded, p.accentEnd, 'Notifications', false),
            _tile(context, Icons.shield_rounded, const Color(0xFF34A975), 'Privacy & security', true),
          ]),
        ),
        const SizedBox(height: 24),
        Center(child: Text('$kAppName $kAppVersion · Made to connect', style: ts(context, 13, FontWeight.w400, color: p.textSecondary))),
      ]),
    );
  }

  Widget _tile(BuildContext c, IconData i, Color bg, String t, bool last) {
    final p = c.palette;
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: p.separator))),
      child: Row(children: [
        Container(width: 28, height: 28, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)), child: Icon(i, size: 16, color: Colors.white)),
        const SizedBox(width: 14),
        Expanded(child: Text(t, style: ts(c, 17, FontWeight.w400))),
        Icon(Icons.chevron_right_rounded, size: 20, color: p.chevron),
      ]),
    );
  }
}

class _Ring extends CustomPainter {
  _Ring(this.v, this.track, this.fill);
  final double v;
  final Color track, fill;
  @override
  void paint(Canvas canvas, Size s) {
    const w = 7.0;
    final r = Rect.fromLTWH(w / 2, w / 2, s.width - w, s.height - w);
    final base = Paint()..style = PaintingStyle.stroke..strokeWidth = w..color = track;
    final arc = Paint()..style = PaintingStyle.stroke..strokeWidth = w..strokeCap = StrokeCap.round..color = fill;
    canvas.drawArc(r, 0, math.pi * 2, false, base);
    canvas.drawArc(r, -math.pi / 2, math.pi * 2 * v, false, arc);
  }

  @override
  bool shouldRepaint(_Ring o) => o.v != v || o.track != track || o.fill != fill;
}
