import 'package:flutter/material.dart';
import '../theme/app_palette.dart';
import '../widgets/glass.dart';

class AllSharesScreen extends StatefulWidget {
  const AllSharesScreen({super.key});
  @override
  State<AllSharesScreen> createState() => _AllSharesScreenState();
}

class _AllSharesScreenState extends State<AllSharesScreen> {
  int _filter = 0;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    const filters = ['All', 'Sent', 'Received'];
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 126),
        children: [
          Text('LIBRARY', style: ts(context, 12, FontWeight.w600, color: p.textSecondary)),
          const SizedBox(height: 7),
          Text('All Shares', style: ts(context, 34, FontWeight.w700)),
          const SizedBox(height: 25),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: p.segmentTrack, borderRadius: BorderRadius.circular(28)),
            child: Row(children: [
              for (var i = 0; i < filters.length; i++)
                Expanded(child: GestureDetector(
                  onTap: () => setState(() => _filter = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    decoration: BoxDecoration(
                      color: _filter == i ? p.surface : Colors.transparent,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: _filter == i ? [BoxShadow(color: alpha(p.shadow, .06), blurRadius: 8, offset: const Offset(0, 2))] : [],
                    ),
                    child: Text(filters[i], textAlign: TextAlign.center,
                      style: ts(context, 14, _filter == i ? FontWeight.w600 : FontWeight.w500)),
                  ),
                )),
            ]),
          ),
          const SizedBox(height: 32),
          GlassCard(
            radius: 26, fillOpacity: .5, shadowOpacity: 0,
            padding: const EdgeInsets.fromLTRB(22, 30, 22, 30),
            child: Column(children: [
              Container(width: 62, height: 62,
                decoration: BoxDecoration(color: p.accentTint, borderRadius: BorderRadius.circular(21)),
                child: Icon(Icons.folder_open_rounded, color: p.accent, size: 30)),
              const SizedBox(height: 17),
              Text(_filter == 0 ? 'Your library is clear' : 'No ${filters[_filter].toLowerCase()} shares yet',
                  style: ts(context, 19, FontWeight.w700)),
              const SizedBox(height: 8),
              Text('Files you send or receive will show up here after a transfer is completed.',
                textAlign: TextAlign.center,
                style: ts(context, 14, FontWeight.w400, color: p.textSecondary)),
            ]),
          ),
          const SizedBox(height: 18),
          Center(child: Text('Swipe actions will be available with transfer history.',
            textAlign: TextAlign.center, style: ts(context, 12, FontWeight.w400, color: p.textTertiary))),
        ],
      ),
    );
  }
}
