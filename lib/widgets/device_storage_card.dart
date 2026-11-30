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
      radius: 26, fillOpacity: .58, shadowOpacity: 0,
      padding: const EdgeInsets.all(19),
      child: FutureBuilder<DeviceStorage>(
        future: _storage,
        builder: (context, snapshot) {
          final data = snapshot.data;
          if (snapshot.connectionState == ConnectionState.waiting && data == null) {
            return const SizedBox(height: 132, child: Center(child: CircularProgressIndicator(strokeWidth: 2)));
          }
          if (snapshot.hasError || data == null || data.totalBytes <= 0) {
            return Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Device storage', style: ts(context, 18, FontWeight.w700)),
                const SizedBox(height: 6),
                Text('Storage information is unavailable.', style: ts(context, 13, FontWeight.w400, color: p.textSecondary)),
                TextButton(onPressed: _refresh, child: const Text('Try again')),
              ])),
              Icon(Icons.storage_rounded, color: p.textSecondary, size: 30),
            ]);
          }
          final percent = (data.usedFraction * 100).round();
          return Row(children: [
            SizedBox(
              width: 104, height: 104,
              child: Stack(alignment: Alignment.center, children: [
                SizedBox.expand(child: CircularProgressIndicator(
                  value: data.usedFraction, strokeWidth: 7,
                  backgroundColor: p.segmentTrack,
                  valueColor: AlwaysStoppedAnimation<Color>(p.accent),
                  strokeCap: StrokeCap.round,
                )),
                Text('$percent%', style: ts(context, 21, FontWeight.w700)),
              ]),
            ),
            const SizedBox(width: 19),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Room for more.', style: ts(context, 18, FontWeight.w700)),
              const SizedBox(height: 6),
              Text('${DeviceStorage.formatBytes(data.usedBytes)} of ${DeviceStorage.formatBytes(data.totalBytes)} used',
                  style: ts(context, 13, FontWeight.w400, color: p.textSecondary)),
              const SizedBox(height: 9),
              Row(children: [
                Expanded(child: Text('${DeviceStorage.formatBytes(data.availableBytes)} available',
                    style: ts(context, 12, FontWeight.w500, color: p.green))),
                IconButton(tooltip: 'Refresh storage', onPressed: _refresh,
                    icon: Icon(Icons.refresh_rounded, color: p.accent, size: 20)),
              ]),
            ])),
          ]);
        },
      ),
    );
  }
}
