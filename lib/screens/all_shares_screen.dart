import 'package:flutter/material.dart';
import '../theme/app_palette.dart';
import '../widgets/glass.dart';

class AllSharesScreen extends StatelessWidget {
  const AllSharesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 120),
        children: [
          Text('All Shares', style: ts(context, 34, FontWeight.w700)),
          const SizedBox(height: 8),
          Text('Your transfer library', style: ts(context, 15, FontWeight.w400, color: p.textSecondary)),
          const SizedBox(height: 28),
          GlassCard(
            fillOpacity: .5, shadowOpacity: 0,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
            child: Column(children: [
              Icon(Icons.folder_open_rounded, size: 38, color: p.textSecondary),
              const SizedBox(height: 14),
              Text('No transfers yet', style: ts(context, 19, FontWeight.w600)),
              const SizedBox(height: 7),
              Text('Files you send or receive will be listed here when transfer history is available.',
                  textAlign: TextAlign.center,
                  style: ts(context, 14, FontWeight.w400, color: p.textSecondary)),
            ]),
          ),
        ],
      ),
    );
  }
}