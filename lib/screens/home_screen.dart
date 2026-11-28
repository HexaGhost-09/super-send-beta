import 'package:flutter/material.dart';
import '../theme/app_palette.dart';
import '../widgets/glass.dart';
import 'share_sheet.dart';

/// Sample data - replace with your real transfer history / user name.
const _userName = 'AKK';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SafeArea(
      bottom: false,
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 120), children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('MONDAY, JUNE 16', style: ts(context, 12, FontWeight.w600, color: p.textSecondary)),
              const SizedBox(height: 8),
              Text('Hello, $_userName 👋', style: ts(context, 34, FontWeight.w700)),
            ]),
          ),
          CircleAvatar(radius: 24, backgroundColor: p.accentTint, child: Icon(Icons.person_rounded, color: p.accent)),
        ]),
        const SizedBox(height: 18),
        GlassCard(
          radius: 26,
          fillOpacity: .5,
          shadowOpacity: 0,
          padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 15),
          child: Row(children: [
            Icon(Icons.search_rounded, size: 22, color: p.textSecondary),
            const SizedBox(width: 11),
            Text('Search your shares', style: ts(context, 17, FontWeight.w400, color: p.textSecondary)),
          ]),
        ),
        const SizedBox(height: 32),
        _header(context, 'Recent shares', 'See all'),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: _ShareCard(title: 'Summer escape', meta: '12 photos · 48 MB', icon: Icons.image_outlined, onTap: () => showShareSheet(context))),
          const SizedBox(width: 15),
          Expanded(child: _ShareCard(title: 'Studio inspiration', meta: 'Link · Today', icon: Icons.link_rounded, onTap: () => showShareSheet(context))),
        ]),
        const SizedBox(height: 32),
        Text('Quick share', style: ts(context, 22, FontWeight.w600)),
        const SizedBox(height: 16),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: const [
          _Quick(Icons.link_rounded, 'Link'),
          _Quick(Icons.image_outlined, 'Photo'),
          _Quick(Icons.insert_drive_file_outlined, 'File'),
          _Quick(Icons.wifi_tethering_rounded, 'Nearby'),
        ]),
        const SizedBox(height: 22),
        Center(child: Text('Your next great share starts here.', style: ts(context, 13, FontWeight.w400, color: p.textSecondary))),
      ]),
    );
  }

  Widget _header(BuildContext c, String t, String a) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(t, style: ts(c, 22, FontWeight.w600)),
        Text(a, style: ts(c, 15, FontWeight.w500, color: c.palette.accent)),
      ]);
}

class _ShareCard extends StatelessWidget {
  const _ShareCard({required this.title, required this.meta, required this.icon, required this.onTap});
  final String title, meta;
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      onTap: onTap,
      child: GlassCard(
        fillOpacity: .6,
        padding: const EdgeInsets.all(8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            height: 133,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [p.accent.withAlpha(90), p.accentEnd.withAlpha(90)])),
            alignment: Alignment.bottomRight,
            padding: const EdgeInsets.all(8),
            child: GlassCard(radius: 13, fillOpacity: .72, shadowOpacity: 0, padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4), child: Icon(icon, size: 17, color: p.textPrimary)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(context, 17, FontWeight.w600)),
              const SizedBox(height: 6),
              Text(meta, style: ts(context, 12, FontWeight.w400, color: p.textSecondary)),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Quick extends StatelessWidget {
  const _Quick(this.icon, this.label);
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => Column(children: [
        GlassCard(
          radius: 32,
          fillOpacity: .58,
          shadowDy: 5,
          shadowBlur: 12,
          child: SizedBox(width: 64, height: 64, child: Icon(icon, size: 26, color: context.palette.accent)),
        ),
        const SizedBox(height: 10),
        Text(label, style: ts(context, 13, FontWeight.w500)),
      ]);
}
