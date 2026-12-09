import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_palette.dart';
import 'glass.dart';

const _platform = MethodChannel('com.supersend.app/platform');

class AppPickerSheet extends StatefulWidget {
  const AppPickerSheet({super.key});

  @override
  State<AppPickerSheet> createState() => _AppPickerSheetState();
}

class _AppPickerSheetState extends State<AppPickerSheet> {
  final _search = TextEditingController();
  final Set<String> _selected = {};
  List<Map<dynamic, dynamic>> _apps = [];
  bool _loading = true;
  bool _exporting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadApps();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadApps() async {
    try {
      final list = await _platform.invokeMethod<List<dynamic>>('getInstalledApps') ?? [];
      if (!mounted) return;
      setState(() {
        _apps = list.whereType<Map<dynamic, dynamic>>().toList();
        _loading = false;
      });
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message ?? 'Could not load installed apps.';
        _loading = false;
      });
    }
  }

  Future<void> _exportAndReturn() async {
    if (_selected.isEmpty || _exporting) return;
    setState(() => _exporting = true);
    try {
      final files = <Map<String, String>>[];
      for (final pkg in _selected) {
        final apks = await _platform.invokeMethod<List<dynamic>>(
              'getAppApk',
              {'packageName': pkg},
            ) ??
            [];
        for (final item in apks.whereType<Map>()) {
          files.add(item.map((k, v) => MapEntry(k.toString(), v.toString())));
        }
      }
      if (!mounted) return;
      Navigator.pop(context, files);
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        _exporting = false;
        _error = e.message ?? 'Could not prepare APK.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final q = _search.text.trim().toLowerCase();
    final filtered = q.isEmpty
        ? _apps
        : _apps.where((a) {
            final name = (a['name'] as String? ?? '').toLowerCase();
            final pkg = (a['packageName'] as String? ?? '').toLowerCase();
            return name.contains(q) || pkg.contains(q);
          }).toList();

    return GlassCard(
      radius: 34,
      fillOpacity: .92,
      shadowOpacity: .16,
      shadowDy: -8,
      shadowBlur: 40,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.78,
          child: Column(
            children: [
              const SizedBox(height: 11),
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: p.chevron,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 14, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Share Apps (APK)', style: ts(context, 21, FontWeight.w700)),
                          const SizedBox(height: 3),
                          Text(
                            'Select installed apps to send over Wi-Fi',
                            style: ts(context, 13, FontWeight.w400, color: p.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      hintText: 'Search apps…',
                      icon: Icon(Icons.search_rounded),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(_error!, textAlign: TextAlign.center),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final app = filtered[index];
                              final pkg = app['packageName'] as String? ?? '';
                              final name = app['name'] as String? ?? pkg;
                              final iconBytes = app['icon'] as Uint8List?;
                              final checked = _selected.contains(pkg);
                              return ListTile(
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                leading: iconBytes != null
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: Image.memory(iconBytes, width: 40, height: 40),
                                      )
                                    : Icon(Icons.android_rounded, color: p.accent),
                                title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
                                subtitle: Text(
                                  pkg,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: ts(context, 11, FontWeight.w400, color: p.textSecondary),
                                ),
                                trailing: Checkbox(
                                  value: checked,
                                  activeColor: p.accent,
                                  onChanged: (_) => setState(() {
                                    if (checked) {
                                      _selected.remove(pkg);
                                    } else {
                                      _selected.add(pkg);
                                    }
                                  }),
                                ),
                                onTap: () => setState(() {
                                  if (checked) {
                                    _selected.remove(pkg);
                                  } else {
                                    _selected.add(pkg);
                                  }
                                }),
                              );
                            },
                          ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _selected.isEmpty || _exporting ? null : _exportAndReturn,
                    icon: _exporting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.send_rounded),
                    label: Text(
                      _exporting
                          ? 'Preparing APK…'
                          : _selected.isEmpty
                              ? 'Select apps to send'
                              : 'Send ${_selected.length} app(s)',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: p.accent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
