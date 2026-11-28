import 'package:flutter/material.dart';
import '../theme/app_palette.dart';
import '../widgets/glass.dart';

enum _Kind { photo, file, link }

class _Item {
  const _Item(this.title, this.meta, this.kind, this.sent);
  final String title, meta;
  final _Kind kind;
  final bool sent;
}

// Sample data - replace with real transfer history.
const _today = [
  _Item('Summer escape', '48 MB · Today, 9:30 AM', _Kind.photo, true),
  _Item('Project proposal.pdf', '2.4 MB · Today, 8:45 AM', _Kind.file, false),
  _Item('Studio inspiration', 'Link · Today, 8:12 AM', _Kind.link, true),
];
const _yesterday = [_Item('Family trip', '120 MB · Yesterday, 6:10 PM', _Kind.photo, true)];

class AllSharesScreen extends StatefulWidget {
  const AllSharesScreen({super.key});
  @override
  State<AllSharesScreen> createState() => _AllSharesScreenState();
}

class _AllSharesScreenState extends State<AllSharesScreen> {
  int _filter = 0;
  static const _filters = ['All', 'Sent', 'Received'];

  List<_Item> _apply(List<_Item> l) => l.where((e) => _filter == 0 || (_filter == 1 ? e.sent : !e.sent)).toList();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = _apply(_today), y = _apply(_yesterday);
    return SafeArea(
      bottom: false,
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 120), children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('LIBRARY', style: ts(context, 12, FontWeight.w600, color: p.textSecondary)),
              const SizedBox(height: 8),
              Text('All Shares', style: ts(context, 34, FontWeight.w700)),
            ]),
          ),
          GlassCard(radius: 22, fillOpacity: .6, shadowOpacity: 0, child: SizedBox(width: 44, height: 44, child: Icon(Icons.add_rounded, color: p.accent))),
        ]),
        const SizedBox(height: 22),
        Container(
          height: 40,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: p.segmentTrack, borderRadius: BorderRadius.circular(20)),
          child: Row(children: [
            for (var i = 0; i < _filters.length; i++)
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _filter = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: i == _filter ? p.surface : Colors.transparent, borderRadius: BorderRadius.circular(16)),
                    child: Text(_filters[i], style: ts(context, 15, i == _filter ? FontWeight.w600 : FontWeight.w400)),
                  ),
                ),
              ),
          ]),
        ),
        if (t.isNotEmpty) ..._section(context, 'TODAY', t),
        if (y.isNotEmpty) ..._section(context, 'YESTERDAY', y),
        const SizedBox(height: 22),
        Center(child: Text('Swipe left on a share for more options', style: ts(context, 13, FontWeight.w400, color: p.textSecondary))),
      ]),
    );
  }

  List<Widget> _section(BuildContext c, String label, List<_Item> items) => [
        const SizedBox(height: 30),
        Padding(padding: const EdgeInsets.only(left: 12), child: Text(label, style: ts(c, 12, FontWeight.w600, color: c.palette.textSecondary))),
        const SizedBox(height: 14),
        SolidCard(child: Column(children: [for (var i = 0; i < items.length; i++) _Row(items[i], last: i == items.length - 1)])),
      ];
}

class _Row extends StatelessWidget {
  const _Row(this.item, {required this.last});
  final _Item item;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final green = !item.sent;
    final tint = green ? p.greenTint : p.accentTint;
    final fg = green ? p.green : p.accent;
    final icon = switch (item.kind) { _Kind.photo => Icons.image_outlined, _Kind.file => Icons.insert_drive_file_outlined, _Kind.link => Icons.link_rounded };
    return Dismissible(
      key: ValueKey(item.title),
      direction: DismissDirection.endToStart,
      background: Container(color: p.danger, alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 24), child: const Icon(Icons.delete_outline_rounded, color: Colors.white)),
      confirmDismiss: (_) async => false, // wire to real delete
      child: Container(
        height: 90,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: p.separator))),
        child: Row(children: [
          Container(width: 44, height: 44, decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(13)), child: Icon(icon, size: 22, color: fg)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(context, 17, FontWeight.w500)),
              const SizedBox(height: 5),
              Text(item.meta, style: ts(context, 12, FontWeight.w400, color: p.textSecondary)),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(12)),
                child: Text(item.sent ? 'Sent' : 'Received', style: ts(context, 11, FontWeight.w600, color: fg)),
              ),
            ]),
          ),
          Icon(Icons.chevron_right_rounded, size: 20, color: p.chevron),
        ]),
      ),
    );
  }
}
