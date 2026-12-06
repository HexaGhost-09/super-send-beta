import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme/app_palette.dart';
import 'widgets/glass.dart';
const _platform = MethodChannel('com.supersend.app/platform');
const _events = EventChannel('com.supersend.app/transfer_events');

class TransferSheet extends StatefulWidget {
  const TransferSheet({super.key, required this.files});
  final List<Map<String, String>> files;
  @override
  State<TransferSheet> createState() => _TransferSheetState();
}

class _TransferSheetState extends State<TransferSheet> {
  StreamSubscription<dynamic>? _subscription;
  final Map<String, String> _devices = {};
  String? _connectedEndpoint, _requestEndpoint;
  String _connectedName = '', _requestName = '', _digits = '';
  String _status = 'Choose Send or Receive to find nearby devices.';
  double? _progress;
  bool _busy = false, _sent = false, _disconnected = false;

  @override
  void initState() {
    super.initState();
    _subscription = _events.receiveBroadcastStream().listen(_onEvent, onError: (Object e) {
      if (mounted) setState(() {
        _connectedEndpoint = null;
        _requestEndpoint = null;
        _sent = false;
        _disconnected = true;
        _status = 'Disconnected. Start again to reconnect.';
      });
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _platform.invokeMethod<void>('stopNearby');
    super.dispose();
  }

  void _onEvent(dynamic value) {
    if (value is! Map || !mounted) return;
    final event = value['event'] as String? ?? '';
    setState(() {
      switch (event) {
        case 'deviceFound':
          final id = value['endpointId'] as String?;
          if (id != null && id != _connectedEndpoint) {
            _devices[id] = value['name'] as String? ?? 'Android device';
            _status = 'Nearby devices found. Select one to connect.';
          }
          break;
        case 'deviceLost':
          _devices.remove(value['endpointId']);
          break;
        case 'connectionRequest':
          _requestEndpoint = value['endpointId'] as String?;
          _requestName = value['name'] as String? ?? 'Nearby device';
          _digits = value['digits'] as String? ?? '';
          _status = 'Verify the code on both devices.';
          break;
        case 'connected':
          _connectedEndpoint = value['endpointId'] as String?;
          _connectedName = _requestName.isNotEmpty ? _requestName : 'Nearby device';
          _requestEndpoint = null;
          _disconnected = false;
          _devices.remove(_connectedEndpoint);
          _status = 'Connected to $_connectedName.';
          break;
        case 'transferProgress':
          final total = (value['totalBytes'] as num?)?.toDouble() ?? 0;
          final done = (value['bytesTransferred'] as num?)?.toDouble() ?? 0;
          _progress = total > 0 ? (done / total).clamp(0.0, 1.0) : null;
          _status = value['direction'] == 'incoming' ? 'Receiving files…' : 'Sending files…';
          break;
        case 'fileReceived':
          _progress = 1;
          _status = 'Saved ${value['name'] ?? 'file'} to Downloads/Super Send.';
          break;
        case 'transferComplete':
          _progress = 1;
          _status = 'Transfer completed.';
          break;
        case 'connectionFailed':
          _connectedEndpoint = null;
          _requestEndpoint = null;
          _sent = false;
          _disconnected = true;
          _status = 'Disconnected. ${value['message'] as String? ?? 'Connection failed.'} Start again to reconnect.';
          _busy = false;
          break;
        case 'error':
          _status = value['message'] as String? ?? 'Transfer failed.';
          _busy = false;
          _sent = false;
          break;
        case 'disconnected':
          _connectedEndpoint = null;
          _requestEndpoint = null;
          _sent = false;
          _disconnected = true;
          _status = 'Disconnected. Start again to reconnect.';
          break;
      }
    });
    if (event == 'connected' && widget.files.isNotEmpty && !_sent) _sendFiles();
  }

  Future<void> _run(String method, {Map<String, Object?> args = const {}}) async {
    setState(() { _busy = true; _status = 'Starting nearby connection…'; });
    try {
      await _platform.invokeMethod<Object?>(method, args);
      if (!mounted) return;
      setState(() {
        _busy = false;
        if (method == 'startReceiving') { _disconnected = false; _status = 'Ready to receive. Keep this screen open.'; }
        if (method == 'startDiscovery') { _disconnected = false; _status = 'Looking for nearby Super Send devices…'; }
      });
    } on PlatformException catch (e) {
      if (mounted) setState(() {
        _busy = false;
        _sent = false;
        if (method != 'sendFiles') {
          _connectedEndpoint = null;
          _requestEndpoint = null;
          _disconnected = true;
          _status = 'Disconnected. ${e.message ?? 'Could not start nearby sharing.'} Start again to reconnect.';
        } else {
          _status = e.message ?? 'Could not send the selected files. Try again.';
        }
      });
    }
  }

  Future<void> _disconnect() async {
    final endpoint = _connectedEndpoint;
    if (endpoint == null) return;
    setState(() { _busy = true; _status = 'Disconnecting…'; });
    try {
      await _platform.invokeMethod<void>('disconnect', {'endpointId': endpoint});
      if (!mounted) return;
      setState(() {
        _connectedEndpoint = null;
        _connectedName = '';
        _sent = false;
        _busy = false;
        _disconnected = true;
        _status = 'Disconnected. Start again to reconnect.';
      });
    } on PlatformException catch (e) {
      if (mounted) setState(() { _busy = false; _status = 'Could not disconnect: ${e.message ?? 'Unknown error'}'; });
    }
  }

  Future<void> _sendFiles() async {
    final endpoint = _connectedEndpoint;
    if (endpoint == null || _sent) return;
    _sent = true;
    await _run('sendFiles', args: {'endpointId': endpoint, 'files': widget.files});
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    final kb = bytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(0)} KB';
    final mb = kb / 1024;
    if (mb < 1024) return '${mb.toStringAsFixed(mb >= 100 ? 0 : 1)} MB';
    return '${(mb / 1024).toStringAsFixed(1)} GB';
  }

  IconData _iconForFile(Map<String, String> file) {
    final type = file['mimeType'] ?? '';
    if (type.startsWith('image/')) return Icons.image_outlined;
    if (type.startsWith('video/')) return Icons.movie_outlined;
    if (type.startsWith('audio/')) return Icons.audio_file_outlined;
    if (type.contains('pdf')) return Icons.picture_as_pdf_outlined;
    return Icons.insert_drive_file_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final totalBytes = widget.files.fold<int>(
      0, (sum, file) => sum + (int.tryParse(file['size'] ?? '') ?? 0),
    );
    final firstFile = widget.files.isEmpty ? null : widget.files.first;
    return GlassCard(
      radius: 34,
      fillOpacity: .90,
      shadowOpacity: .16,
      shadowDy: -8,
      shadowBlur: 40,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20, 11, 20, 18 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44, height: 5,
                  decoration: BoxDecoration(
                    color: p.chevron,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Row(children: [
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Share something good',
                      style: ts(context, 22, FontWeight.w700)),
                    const SizedBox(height: 5),
                    Text('A little closer, in just a tap.',
                      style: ts(context, 14, FontWeight.w400, color: p.textSecondary)),
                  ],
                )),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.pop(context),
                  style: IconButton.styleFrom(
                    backgroundColor: p.chipClose,
                    foregroundColor: p.textSecondary,
                  ),
                  icon: const Icon(Icons.close_rounded, size: 19),
                ),
              ]),
              const SizedBox(height: 20),
              GlassCard(
                radius: 23,
                fillOpacity: .68,
                shadowOpacity: 0,
                padding: const EdgeInsets.all(13),
                child: Row(children: [
                  Container(
                    width: 66, height: 66,
                    decoration: BoxDecoration(
                      color: p.accentTint,
                      borderRadius: BorderRadius.circular(17),
                    ),
                    child: Icon(
                      firstFile == null ? Icons.wifi_tethering_rounded : _iconForFile(firstFile),
                      color: p.accent, size: 29,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        firstFile == null
                            ? 'Nearby sharing'
                            : (firstFile['name'] ?? 'Selected file'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(context, 16, FontWeight.w700),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        widget.files.isEmpty
                            ? 'Send files to a nearby device'
                            : '${widget.files.length} item(s) · ${_formatSize(totalBytes)}',
                        style: ts(context, 13, FontWeight.w400, color: p.textSecondary),
                      ),
                    ],
                  )),
                  Icon(
                    firstFile == null ? Icons.devices_rounded : _iconForFile(firstFile),
                    color: p.accent, size: 22,
                  ),
                ]),
              ),
              const SizedBox(height: 19),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: p.surface.withValues(alpha: context.isDark ? .72 : .76),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Icon(
                        _connectedEndpoint != null
                            ? Icons.check_circle_rounded
                            : _disconnected ? Icons.error_outline_rounded : Icons.shield_outlined,
                        color: _connectedEndpoint != null
                            ? p.green : _disconnected ? p.danger : p.accent,
                        size: 18,
                      ),
                      const SizedBox(width: 9),
                      Expanded(child: Text(_status,
                        style: ts(context, 13, FontWeight.w500, color: p.textPrimary))),
                    ]),
                    if (_progress != null) ...[
                      const SizedBox(height: 13),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: _progress,
                          minHeight: 7,
                          color: p.accent,
                          backgroundColor: p.segmentTrack,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text('${(_progress! * 100).round()}%',
                        style: ts(context, 11, FontWeight.w600, color: p.textSecondary)),
                    ],
                  ],
                ),
              ),
              if (_requestEndpoint != null) ...[
                const SizedBox(height: 15),
                GlassCard(
                  radius: 21, fillOpacity: .70, shadowOpacity: 0,
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Connection request',
                        style: ts(context, 16, FontWeight.w700)),
                      const SizedBox(height: 5),
                      Text('Request from $_requestName',
                        style: ts(context, 13, FontWeight.w400, color: p.textSecondary)),
                      const SizedBox(height: 12),
                      Center(child: Text(_digits,
                        style: ts(context, 25, FontWeight.w700, color: p.accent))),
                      const SizedBox(height: 4),
                      Center(child: Text('Verify this code on both devices',
                        style: ts(context, 12, FontWeight.w400, color: p.textSecondary))),
                      const SizedBox(height: 14),
                      Row(children: [
                        Expanded(child: OutlinedButton(
                          onPressed: _busy ? null : () async {
                            final id = _requestEndpoint;
                            if (id != null) await _run('rejectConnection', args: {'endpointId': id});
                            if (mounted) setState(() => _requestEndpoint = null);
                          },
                          child: const Text('Reject'),
                        )),
                        const SizedBox(width: 10),
                        Expanded(child: FilledButton(
                          onPressed: _busy ? null : () async {
                            final id = _requestEndpoint;
                            if (id != null) await _run('acceptConnection', args: {'endpointId': id});
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: p.accent, foregroundColor: Colors.white,
                          ),
                          child: const Text('Accept'),
                        )),
                      ]),
                    ],
                  ),
                ),
              ],
              if (_connectedEndpoint != null) ...[
                const SizedBox(height: 15),
                GlassCard(
                  radius: 20, fillOpacity: .65, shadowOpacity: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                  child: Row(children: [
                    CircleAvatar(
                      backgroundColor: p.greenTint,
                      child: Icon(Icons.phone_android_rounded, color: p.green),
                    ),
                    const SizedBox(width: 11),
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_connectedName, style: ts(context, 15, FontWeight.w600)),
                        Text('Connected', style: ts(context, 12, FontWeight.w500, color: p.green)),
                      ],
                    )),
                    OutlinedButton(
                      onPressed: _busy ? null : _disconnect,
                      child: const Text('Disconnect'),
                    ),
                  ]),
                ),
              ],
              if (_connectedEndpoint == null && _requestEndpoint == null) ...[
                const SizedBox(height: 22),
                Text('Send to', style: ts(context, 17, FontWeight.w700)),
                const SizedBox(height: 12),
                if (_devices.isEmpty)
                  GlassCard(
                    radius: 20, fillOpacity: .40, shadowOpacity: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 16),
                    child: Row(children: [
                      Icon(Icons.radar_rounded, color: p.textSecondary, size: 22),
                      const SizedBox(width: 11),
                      Expanded(child: Text(
                        'Start searching to find nearby Super Send devices.',
                        style: ts(context, 13, FontWeight.w400, color: p.textSecondary),
                      )),
                    ]),
                  )
                else
                  ..._devices.entries.map((entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(18),
                      child: ListTile(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        leading: CircleAvatar(
                          backgroundColor: p.accentTint,
                          child: Icon(Icons.phone_android_rounded, color: p.accent),
                        ),
                        title: Text(entry.value, style: ts(context, 15, FontWeight.w600)),
                        subtitle: Text('Nearby device', style: ts(context, 12, FontWeight.w400, color: p.textSecondary)),
                        trailing: Icon(Icons.chevron_right_rounded, color: p.chevron),
                        onTap: _busy ? null : () => _run('connect', args: {'endpointId': entry.key}),
                      ),
                    ),
                  )),
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(child: OutlinedButton.icon(
                    onPressed: _busy ? null : () => _run('startDiscovery'),
                    icon: const Icon(Icons.search_rounded),
                    label: const Text('Find devices'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      foregroundColor: p.accent,
                    ),
                  )),
                  const SizedBox(width: 10),
                  Expanded(child: FilledButton.icon(
                    onPressed: _busy ? null : () => _run('startReceiving'),
                    icon: const Icon(Icons.south_rounded),
                    label: const Text('Receive'),
                    style: FilledButton.styleFrom(
                      backgroundColor: p.accent, foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                  )),
                ]),
                if (_disconnected) Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text('Connection ended. Start again to reconnect.',
                    style: ts(context, 12, FontWeight.w400, color: p.textSecondary)),
                ),
              ],
              if (_connectedEndpoint != null && widget.files.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text('${widget.files.length} file(s) queued',
                  style: ts(context, 12, FontWeight.w500, color: p.textSecondary)),
                if (!_sent) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _sendFiles,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Retry sending'),
                      style: FilledButton.styleFrom(
                        backgroundColor: p.accent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 18),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.verified_user_outlined, size: 16, color: p.textSecondary),
                const SizedBox(width: 8),
                Expanded(child: Text(
                  'Transfers are sent directly between nearby devices. Check the verification code before accepting a connection.',
                  style: ts(context, 11, FontWeight.w400, color: p.textSecondary),
                )),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}
