import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_palette.dart';
import '../widgets/glass.dart';
import '../transfer_sheet.dart';

const _platform = MethodChannel('com.supersend.app/platform');

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.onSeeAll});
  final VoidCallback? onSeeAll;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _search = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _pickAndSend({String method = 'pickFiles'}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final picked = await _platform.invokeMethod<List<dynamic>>(method) ?? [];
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

  void _showLinkNotice() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Link sharing is not available yet. Use Nearby to send directly.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final now = DateTime.now();
    const weekdays = ['MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY', 'FRIDAY', 'SATURDAY', 'SUNDAY'];
    const months = ['JANUARY', 'FEBRUARY', 'MARCH', 'APRIL', 'MAY', 'JUNE', 'JULY', 'AUGUST', 'SEPTEMBER', 'OCTOBER', 'NOVEMBER', 'DECEMBER'];
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 126),
        children: [
          Text('${weekdays[now.weekday - 1]}, ${months[now.month - 1]} ${now.day}',
              style: ts(context, 12, FontWeight.w600, color: p.textSecondary)),
          const SizedBox(height: 9),
          Row(children: [
            Expanded(child: Text('Ready to share?', style: ts(context, 31, FontWeight.w700))),
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(color: p.accentTint, shape: BoxShape.circle, border: Border.all(color: p.glassStroke)),
              child: Icon(Icons.phone_iphone_rounded, color: p.accent, size: 24),
            ),
          ]),
          const SizedBox(height: 22),
          GlassCard(
            radius: 28, fillOpacity: .48, shadowOpacity: 0,
            padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 3),
            child: Row(children: [
              Icon(Icons.search_rounded, color: p.textSecondary, size: 23),
              const SizedBox(width: 11),
              Expanded(child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(hintText: 'Search your shares'),
                style: ts(context, 16, FontWeight.w400),
              )),
              if (_search.text.isNotEmpty)
                IconButton(onPressed: () { _search.clear(); setState(() {}); },
                  icon: Icon(Icons.close_rounded, color: p.textSecondary, size: 19)),
            ]),
          ),
          const SizedBox(height: 32),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Recent shares', style: ts(context, 22, FontWeight.w700)),
            GestureDetector(onTap: widget.onSeeAll, child: Text('See all', style: ts(context, 14, FontWeight.w600, color: p.accent))),
          ]),
          const SizedBox(height: 14),
          GlassCard(
            radius: 25, fillOpacity: .48, shadowOpacity: 0,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
            child: Row(children: [
              Container(width: 44, height: 44,
                decoration: BoxDecoration(color: p.accentTint, borderRadius: BorderRadius.circular(15)),
                child: Icon(Icons.swap_horiz_rounded, color: p.accent, size: 24)),
              const SizedBox(width: 13),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_search.text.isEmpty ? 'Nothing shared yet' : 'No matching shares',
                    style: ts(context, 16, FontWeight.w600)),
                const SizedBox(height: 5),
                Text('Your sent and received transfers will appear here.',
                    style: ts(context, 13, FontWeight.w400, color: p.textSecondary)),
              ])),
            ]),
          ),
          const SizedBox(height: 32),
          Text('Quick share', style: ts(context, 22, FontWeight.w700)),
          const SizedBox(height: 17),
          Row(children: [
            Expanded(child: _QuickAction(icon: Icons.link_rounded, label: 'Link', onTap: _showLinkNotice)),
            const SizedBox(width: 10),
            Expanded(child: _QuickAction(icon: Icons.photo_outlined, label: 'Photo', onTap: _busy ? null : () => _pickAndSend(method: 'pickPhotos'))),
            const SizedBox(width: 10),
            Expanded(child: _QuickAction(icon: Icons.description_outlined, label: 'File', onTap: _busy ? null : _pickAndSend)),
            const SizedBox(width: 10),
            Expanded(child: _QuickAction(icon: Icons.wifi_tethering_rounded, label: 'Nearby', onTap: _receive)),
          ]),
          const SizedBox(height: 22),
          Text('Your next great share starts here.',
              style: ts(context, 14, FontWeight.w400, color: p.textSecondary)),
          if (_busy) ...[
            const SizedBox(height: 14),
            const LinearProgressIndicator(minHeight: 2),
          ],
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      onTap: onTap,
      child: Column(children: [
        GlassCard(
          radius: 30, fillOpacity: .48, shadowOpacity: .02,
          padding: const EdgeInsets.all(17),
          child: Icon(icon, color: p.accent, size: 25),
        ),
        const SizedBox(height: 9),
        Text(label, style: ts(context, 12, FontWeight.w600)),
      ]),
    );
  }
}
