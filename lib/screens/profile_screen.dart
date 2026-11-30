import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';
import '../widgets/device_storage_card.dart';
import '../widgets/glass.dart';

const _platform = MethodChannel('com.supersend.app/platform');

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _username = 'Creating profile…';

  @override
  void initState() {
    super.initState();
    _loadUsername();
  }

  Future<void> _loadUsername() async {
    try {
      final name = await _platform.invokeMethod<String>('getDeviceName');
      if (mounted && name != null && name.isNotEmpty) setState(() => _username = name);
    } on PlatformException {
      if (mounted) setState(() => _username = 'Offline profile');
    }
  }

  void _privacyInfo(BuildContext context) {
    final p = context.palette;
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: p.surface,
        title: const Text('Privacy & security'),
        content: const Text('Your profile name is generated and stored on this device. Nearby transfers are established between devices. No account or cloud profile is required.'),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
      ),
    );
  }

  void _showAppearance(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.palette.surface,
      showDragHandle: true,
      builder: (sheetContext) => ValueListenableBuilder<ThemeMode>(
        valueListenable: ThemeController.mode,
        builder: (context, mode, _) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Appearance', style: ts(context, 22, FontWeight.w700)),
              const SizedBox(height: 8),
              Text('Choose how Super Send looks.', style: ts(context, 14, FontWeight.w400, color: context.palette.textSecondary)),
              const SizedBox(height: 14),
              RadioListTile<ThemeMode>(
                value: ThemeMode.light, groupValue: mode,
                title: const Text('White Mode'),
                secondary: const Icon(Icons.light_mode_outlined),
                onChanged: (value) { if (value != null) ThemeController.setMode(value); },
              ),
              RadioListTile<ThemeMode>(
                value: ThemeMode.dark, groupValue: mode,
                title: const Text('Dark Mode'),
                secondary: const Icon(Icons.dark_mode_outlined),
                onChanged: (value) { if (value != null) ThemeController.setMode(value); },
              ),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 26, 22, 126),
        children: [
          Text('Profile', style: ts(context, 34, FontWeight.w700)),
          const SizedBox(height: 28),
          Center(child: Column(children: [
            Container(
              width: 104, height: 104,
              decoration: BoxDecoration(shape: BoxShape.circle, color: p.accentTint, border: Border.all(color: p.glassStroke, width: 2)),
              child: Icon(Icons.phone_iphone_rounded, size: 45, color: p.accent),
            ),
            const SizedBox(height: 14),
            Text(_username, style: ts(context, 22, FontWeight.w700)),
            const SizedBox(height: 5),
            Text('Offline profile · This device', style: ts(context, 14, FontWeight.w400, color: p.textSecondary)),
          ])),
          const SizedBox(height: 28),
          const DeviceStorageCard(),
          const SizedBox(height: 28),
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Text('YOUR PREFERENCES', style: ts(context, 12, FontWeight.w600, color: p.textSecondary)),
          ),
          const SizedBox(height: 12),
          SolidCard(child: Column(children: [
            _PreferenceRow(icon: Icons.palette_outlined, color: p.accent, title: 'Appearance', trailing: context.isDark ? 'Dark' : 'White', onTap: () => _showAppearance(context)),
            Divider(height: 1, indent: 58, color: p.separator),
            _PreferenceRow(icon: Icons.privacy_tip_outlined, color: p.green, title: 'Privacy & security', onTap: () => _privacyInfo(context)),
            Divider(height: 1, indent: 58, color: p.separator),
            _PreferenceRow(icon: Icons.info_outline_rounded, color: p.accent, title: 'About Super Send', trailing: kAppVersion,
              onTap: () => showAboutDialog(context: context, applicationName: 'Super Send', applicationVersion: kAppVersion)),
          ])),
          const SizedBox(height: 22),
          Center(child: Text('Private, peer-to-peer sharing.', style: ts(context, 13, FontWeight.w400, color: p.textSecondary))),
        ],
      ),
    );
  }
}

class _PreferenceRow extends StatelessWidget {
  const _PreferenceRow({required this.icon, required this.color, required this.title, required this.onTap, this.trailing});
  final IconData icon;
  final Color color;
  final String title;
  final String? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.surface,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
        leading: Container(
          width: 34, height: 34,
          decoration: BoxDecoration(color: alpha(color, .12), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 19),
        ),
        title: Text(title, style: ts(context, 15, FontWeight.w500)),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          if (trailing != null) Text(trailing!, style: ts(context, 12, FontWeight.w500, color: p.textSecondary)),
          const SizedBox(width: 8),
          Icon(Icons.chevron_right_rounded, color: p.chevron),
        ]),
        onTap: onTap,
      ),
    );
  }
}
