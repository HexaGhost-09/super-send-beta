import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_palette.dart';
import '../widgets/device_storage_card.dart';
import '../widgets/glass.dart';
import '../transfer_sheet.dart';

const _platform = MethodChannel('com.supersend.app/platform');

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _busy = false;

  Future<void> _pickAndSend() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final picked = await _platform.invokeMethod<List<dynamic>>('pickFiles') ?? [];
      if (!mounted || picked.isEmpty) return;
      final files = picked.whereType<Map>().map((item) =>
        item.map((key, value) => MapEntry(key.toString(), value.toString()))
      ).toList();
      if (!mounted || files.isEmpty) return;
      await showModalBottomSheet<void>(
        context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
        builder: (_) => TransferSheet(files: files),
      );
    } on PlatformException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message ?? 'Could not open files.')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _receive() => showModalBottomSheet<void>(
    context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
    builder: (_) => const TransferSheet(files: []),
  );

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final now = DateTime.now();
    const weekdays = ['MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY', 'FRIDAY', 'SATURDAY', 'SUNDAY'];
    const months = ['JANUARY', 'FEBRUARY', 'MARCH', 'APRIL', 'MAY', 'JUNE', 'JULY', 'AUGUST', 'SEPTEMBER', 'OCTOBER', 'NOVEMBER', 'DECEMBER'];
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
        children: [
          Text(weekdays[now.weekday - 1] + ', ' + months[now.month - 1] + ' ' + now.day.toString(),
              style: ts(context, 12, FontWeight.w600, color: p.textSecondary)),
          const SizedBox(height: 8),
          Text('Share without limits.', style: ts(context, 32, FontWeight.w700)),
          const SizedBox(height: 22),
          const DeviceStorageCard(),
          const SizedBox(height: 30),
          Text('Quick share', style: ts(context, 22, FontWeight.w600)),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _Action(icon: Icons.folder_open_rounded, label: _busy ? 'Opening…' : 'Choose files', onTap: _busy ? null : _pickAndSend)),
            const SizedBox(width: 12),
            Expanded(child: _Action(icon: Icons.south_rounded, label: 'Receive', onTap: _receive)),
          ]),
          const SizedBox(height: 30),
          Text('Recent transfers', style: ts(context, 22, FontWeight.w600)),
          const SizedBox(height: 12),
          GlassCard(
            fillOpacity: .48, shadowOpacity: 0,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
            child: Row(children: [
              Icon(Icons.swap_horiz_rounded, color: p.textSecondary, size: 25),
              const SizedBox(width: 13),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('No transfers yet', style: ts(context, 16, FontWeight.w600)),
                const SizedBox(height: 4),
                Text('Your completed sends and receives will appear here.',
                    style: ts(context, 13, FontWeight.w400, color: p.textSecondary)),
              ])),
            ]),
          ),
        ],
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      onTap: onTap,
      child: GlassCard(
        radius: 22, fillOpacity: .58, shadowOpacity: 0,
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
        child: Column(children: [
          Icon(icon, color: p.accent, size: 27),
          const SizedBox(height: 10),
          Text(label, style: ts(context, 14, FontWeight.w600)),
        ]),
      ),
    );
  }
}