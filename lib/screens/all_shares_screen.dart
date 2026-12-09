import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/transfer_history_service.dart';
import '../theme/app_palette.dart';
import '../transfer_sheet.dart';
import '../widgets/glass.dart';

const _platform = MethodChannel('com.supersend.app/platform');

class AllSharesScreen extends StatefulWidget {
  const AllSharesScreen({super.key});
  @override
  State<AllSharesScreen> createState() => _AllSharesScreenState();
}

class _AllSharesScreenState extends State<AllSharesScreen> {
  int _filter = 0;
  bool _busy = false;

  Future<void> _addShare() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final picked = await _platform.invokeMethod<List<dynamic>>('pickFiles') ?? [];
      if (!mounted || picked.isEmpty) return;
      final files = picked
          .whereType<Map>()
          .map((item) => item.map((key, value) => MapEntry(key.toString(), value.toString())))
          .toList();
      if (!mounted || files.isEmpty) return;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => TransferSheet(files: files),
      );
    } on PlatformException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message ?? 'Could not open files.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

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
          Row(
            children: [
              Expanded(child: Text('All Shares', style: ts(context, 34, FontWeight.w700))),
              ValueListenableBuilder<List<TransferRecord>>(
                valueListenable: TransferHistoryService.records,
                builder: (context, items, _) => items.isEmpty
                    ? const SizedBox.shrink()
                    : IconButton(
                        tooltip: 'Clear history',
                        onPressed: TransferHistoryService.clear,
                        icon: Icon(Icons.delete_outline_rounded, color: p.textSecondary),
                      ),
              ),
              GlassCard(
                radius: 28,
                fillOpacity: .55,
                shadowOpacity: 0,
                child: IconButton(
                  tooltip: 'Add share',
                  onPressed: _busy ? null : _addShare,
                  icon: Icon(Icons.add_rounded, color: p.accent, size: 26),
                ),
              ),
            ],
          ),
          const SizedBox(height: 25),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: p.segmentTrack,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Row(
              children: [
                for (var i = 0; i < filters.length; i++)
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _filter = i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        decoration: BoxDecoration(
                          color: _filter == i ? p.surface : Colors.transparent,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: _filter == i
                              ? [
                                  BoxShadow(
                                    color: alpha(p.shadow, .06),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  )
                                ]
                              : [],
                        ),
                        child: Text(
                          filters[i],
                          textAlign: TextAlign.center,
                          style: ts(context, 14, _filter == i ? FontWeight.w600 : FontWeight.w500),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          ValueListenableBuilder<List<TransferRecord>>(
            valueListenable: TransferHistoryService.records,
            builder: (context, allRecords, _) {
              final filtered = _filter == 0
                  ? allRecords
                  : _filter == 1
                      ? allRecords.where((r) => r.isSent).toList()
                      : allRecords.where((r) => !r.isSent).toList();

              if (filtered.isEmpty) {
                return GlassCard(
                  radius: 26,
                  fillOpacity: .5,
                  shadowOpacity: 0,
                  padding: const EdgeInsets.fromLTRB(22, 30, 22, 30),
                  child: Column(
                    children: [
                      Container(
                        width: 62,
                        height: 62,
                        decoration: BoxDecoration(
                          color: p.accentTint,
                          borderRadius: BorderRadius.circular(21),
                        ),
                        child: Icon(Icons.folder_open_rounded, color: p.accent, size: 30),
                      ),
                      const SizedBox(height: 17),
                      Text(
                        _filter == 0
                            ? 'Your library is clear'
                            : 'No ${filters[_filter].toLowerCase()} shares yet',
                        style: ts(context, 19, FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Files you send or receive over Wi-Fi will show up here after a transfer is completed.',
                        textAlign: TextAlign.center,
                        style: ts(context, 14, FontWeight.w400, color: p.textSecondary),
                      ),
                    ],
                  ),
                );
              }

              return SolidCard(
                child: Column(
                  children: [
                    for (var i = 0; i < filtered.length; i++) ...[
                      if (i > 0) Divider(height: 1, indent: 64, color: p.separator),
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        leading: CircleAvatar(
                          backgroundColor: filtered[i].isSent ? p.accentTint : p.greenTint,
                          child: Icon(
                            filtered[i].isSent
                                ? Icons.north_east_rounded
                                : Icons.south_west_rounded,
                            color: filtered[i].isSent ? p.accent : p.green,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          filtered[i].name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ts(context, 15, FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${filtered[i].isSent ? 'Sent to' : 'From'} ${filtered[i].peerName} · ${TransferRecord.formatSize(filtered[i].size)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ts(context, 12, FontWeight.w400, color: p.textSecondary),
                        ),
                        trailing: Icon(Icons.open_in_new_rounded, size: 18, color: p.chevron),
                        onTap: () => TransferHistoryService.openFile(filtered[i]),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
          if (_busy) ...[
            const SizedBox(height: 16),
            const LinearProgressIndicator(minHeight: 2),
          ],
        ],
      ),
    );
  }
}
