import 'package:flutter/material.dart';
import '../theme/app_palette.dart';
import '../widgets/glass.dart';

Future<void> showShareSheet(BuildContext context) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: context.palette.scrim,
      builder: (_) => const _ShareSheet(),
    );

class _ShareSheet extends StatefulWidget {
  const _ShareSheet();
  @override
  State<_ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends State<_ShareSheet> {
  // Sample contacts - replace with discovered nearby devices.
  final _contacts = const ['Maya', 'Leo', 'Sophie'];
  int _sel = 0;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GlassCard(
      radius: 36,
      fillOpacity: .88,
      shadowOpacity: .16,
      shadowDy: -8,
      shadowBlur: 40,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: Container(width: 45, height: 5, decoration: BoxDecoration(color: p.chevron, borderRadius: BorderRadius.circular(3)))),
            const SizedBox(height: 22),
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Share something good', style: ts(context, 22, FontWeight.w600)),
                  const SizedBox(height: 5),
                  Text('A little closer, in just a tap.', style: ts(context, 15, FontWeight.w400, color: p.textSecondary)),
                ]),
              ),
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(width: 36, height: 36, decoration: BoxDecoration(color: p.chipClose, shape: BoxShape.circle), child: Icon(Icons.close_rounded, size: 16, color: p.textSecondary)),
              ),
            ]),
            const SizedBox(height: 22),
            SolidCard(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Container(width: 80, height: 80, decoration: BoxDecoration(color: p.accentTint, borderRadius: BorderRadius.circular(16)), child: Icon(Icons.image_outlined, color: p.accent, size: 30)),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Summer escape', style: ts(context, 17, FontWeight.w600)),
                      const SizedBox(height: 6),
                      Text('12 photos · 48 MB', style: ts(context, 13, FontWeight.w400, color: p.textSecondary)),
                    ]),
                  ),
                  Icon(Icons.image_outlined, color: p.accent, size: 22),
                ]),
              ),
            ),
            const SizedBox(height: 28),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('Send to', style: ts(context, 17, FontWeight.w600)),
              Text('See all', style: ts(context, 15, FontWeight.w500, color: p.accent)),
            ]),
            const SizedBox(height: 16),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              for (var i = 0; i < _contacts.length; i++) _contact(context, i),
              _more(context),
            ]),
            const SizedBox(height: 28),
            GlassCard(
              radius: 24,
              fillOpacity: .65,
              shadowOpacity: 0,
              padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 13),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.link_rounded, size: 20, color: p.accent),
                const SizedBox(width: 11),
                Text('Copy link', style: ts(context, 17, FontWeight.w500, color: p.accent)),
              ]),
            ),
            const SizedBox(height: 18),
            Row(children: [
              Icon(Icons.shield_outlined, size: 17, color: p.textSecondary),
              const SizedBox(width: 8),
              Text('Only people with the link can view', style: ts(context, 13, FontWeight.w400, color: p.textSecondary)),
            ]),
            const SizedBox(height: 18),
            GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: Container(
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(gradient: accentGradient(context), borderRadius: BorderRadius.circular(28), boxShadow: [BoxShadow(color: alpha(p.shadow, .14), offset: const Offset(0, 7), blurRadius: 16)]),
                child: Text('Send to ${_contacts[_sel]}', style: ts(context, 17, FontWeight.w600, color: Colors.white)),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _contact(BuildContext context, int i) {
    final p = context.palette;
    final sel = i == _sel;
    return GestureDetector(
      onTap: () => setState(() => _sel = i),
      child: Column(children: [
        Stack(clipBehavior: Clip.none, children: [
          CircleAvatar(radius: 30, backgroundColor: p.accentTint, child: Text(_contacts[i][0], style: ts(context, 22, FontWeight.w600, color: p.accent))),
          if (sel)
            Positioned(
              right: -3,
              bottom: -3,
              child: Container(width: 23, height: 23, decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle, border: Border.all(color: p.surface, width: 3)), child: const Icon(Icons.check_rounded, size: 12, color: Colors.white)),
            ),
        ]),
        const SizedBox(height: 10),
        Text(_contacts[i], style: ts(context, 13, sel ? FontWeight.w600 : FontWeight.w400, color: sel ? p.accent : p.textPrimary)),
      ]),
    );
  }

  Widget _more(BuildContext context) {
    final p = context.palette;
    return Column(children: [
      CircleAvatar(radius: 30, backgroundColor: p.accentTint, child: Icon(Icons.more_horiz_rounded, color: p.accent)),
      const SizedBox(height: 10),
      Text('More', style: ts(context, 13, FontWeight.w400)),
    ]);
  }
}
