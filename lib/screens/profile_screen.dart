import 'package:flutter/material.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import '../widgets/device_storage_card.dart';
import '../widgets/glass.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 120),
        children: [
          Text('Profile', style: ts(context, 34, FontWeight.w700)),
          const SizedBox(height: 22),
          GlassCard(
            fillOpacity: .62, shadowOpacity: 0, padding: const EdgeInsets.all(18),
            child: Row(children: [
              CircleAvatar(radius: 28, backgroundColor: p.accentTint,
                  child: Icon(Icons.phone_android_rounded, size: 27, color: p.accent)),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('This device', style: ts(context, 18, FontWeight.w600)),
                const SizedBox(height: 4),
                Text('Super Send · Android', style: ts(context, 13, FontWeight.w400, color: p.textSecondary)),
              ])),
              Icon(Icons.verified_rounded, color: p.green, size: 21),
            ]),
          ),
          const SizedBox(height: 22),
          const DeviceStorageCard(),
          const SizedBox(height: 28),
          Padding(padding: const EdgeInsets.only(left: 12),
              child: Text('ABOUT', style: ts(context, 12, FontWeight.w600, color: p.textSecondary))),
          const SizedBox(height: 12),
          SolidCard(child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 16),
            child: Row(children: [
              Expanded(child: Text('Application version', style: ts(context, 16, FontWeight.w500))),
              Text(kAppVersion, style: ts(context, 14, FontWeight.w500, color: p.textSecondary)),
            ]),
          )),
          const SizedBox(height: 20),
          Center(child: Text('Private, peer-to-peer sharing.',
              style: ts(context, 13, FontWeight.w400, color: p.textSecondary))),
        ],
      ),
    );
  }
}