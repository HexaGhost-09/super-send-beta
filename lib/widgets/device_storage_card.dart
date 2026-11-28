import 'package:flutter/material.dart';
import '../services/storage_service.dart';
import '../theme/app_palette.dart';
import 'glass.dart';

class DeviceStorageCard extends StatefulWidget {
  const DeviceStorageCard({super.key});
  @override
  State<DeviceStorageCard> createState() => _DeviceStorageCardState();
}

class _DeviceStorageCardState extends State<DeviceStorageCard> {
  late Future<DeviceStorage> _storage = StorageService.load();
  void _refresh() => setState(() => _storage = StorageService.load());

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GlassCard(
      radius: 25, fillOpacity: .68, shadowOpacity: 0, padding: const EdgeInsets.all(19),
      child: FutureBuilder<DeviceStorage>(
        future: _storage,
        builder: (context, snapshot) {
          final data = snapshot.data;
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text('Internal storage', style: ts(context, 19, FontWeight.w600))),
              IconButton(tooltip: 'Refresh storage', onPressed: _refresh, icon: Icon(Icons.refresh_rounded, color: p.textSecondary, size: 21)),
            ]),
            if (snapshot.connectionState == ConnectionState.waiting && data == null)
              const Padding(padding: EdgeInsets.symmetric(vertical: 22), child: LinearProgressIndicator())
            else if (snapshot.hasError || data == null)
              Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [
                Expanded(child: Text('Storage information is unavailable.', style: ts(context, 14, FontWeight.w400, color: p.textSecondary))),
                TextButton(onPressed: _refresh, child: const Text('Retry')),
              ]))
            else ...[
              Text(DeviceStorage.formatBytes(data.totalBytes), style: ts(context, 32, FontWeight.w700)),
              const SizedBox(height: 4),
              Text('Total phone storage reported by Android', style: ts(context, 13, FontWeight.w400, color: p.textSecondary)),
              const SizedBox(height: 18),
              ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(
                minHeight: 9, value: data.usedFraction, backgroundColor: p.segmentTrack,
                valueColor: AlwaysStoppedAnimation<Color>(p.accent),
              )),
              const SizedBox(height: 15),
              Row(children: [
                _metric(context, 'Used', data.usedBytes, p.accent),
                const SizedBox(width: 24),
                _metric(context, 'Available', data.availableBytes, p.green),
              ]),
              const SizedBox(height: 8),
              Text('Read from the Android data partition. System-reserved space may be reported separately by device Settings.', style: ts(context, 11, FontWeight.w400, color: p.textTertiary)),
            ],
          ]);
        },
      ),
    );
  }

  Widget _metric(BuildContext context, String label, int bytes, Color color) => Expanded(
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(DeviceStorage.formatBytes(bytes), style: ts(context, 18, FontWeight.w600, color: color)),
      const SizedBox(height: 3),
      Text(label, style: ts(context, 12, FontWeight.w500, color: context.palette.textSecondary)),
    ]),
  );
}