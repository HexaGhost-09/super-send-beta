import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _accent = Color(0xFFFF784F);
const _surface = Color(0xFF1B1D22);
const _muted = Color(0xFF9A9CA5);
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
  String _requestName = '', _digits = '';
  String _status = 'Choose Send or Receive to find nearby devices.';
  double? _progress;
  bool _busy = false, _sent = false;

  @override
  void initState() {
    super.initState();
    _subscription = _events.receiveBroadcastStream().listen(_onEvent, onError: (Object e) {
      if (mounted) setState(() => _status = 'Connection error: $e');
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
          _devices[value['endpointId'] as String] = value['name'] as String? ?? 'Android device';
          _status = 'Nearby devices found. Select one to connect.';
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
          _requestEndpoint = null;
          _status = 'Connected. Preparing transfer…';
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
        case 'error':
          _status = value['message'] as String? ?? 'Transfer failed.';
          _busy = false;
          break;
        case 'disconnected':
          _connectedEndpoint = null;
          _status = 'Device disconnected.';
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
      setState(() { _busy = false; if (method == 'startReceiving') _status = 'Ready to receive. Keep this screen open.'; if (method == 'startDiscovery') _status = 'Looking for nearby Super Send devices…'; });
    } on PlatformException catch (e) {
      if (mounted) setState(() { _busy = false; _status = e.message ?? 'Could not start nearby sharing.'; });
    }
  }

  Future<void> _sendFiles() async {
    final endpoint = _connectedEndpoint;
    if (endpoint == null || _sent) return;
    _sent = true;
    await _run('sendFiles', args: {'endpointId': endpoint, 'files': widget.files});
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [const Expanded(child: Text('Nearby sharing', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700))), IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded))]),
        Container(width: double.infinity, padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: _surface, borderRadius: BorderRadius.circular(16)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_status, style: const TextStyle(fontSize: 13, height: 1.35)),
          if (_progress != null) ...[const SizedBox(height: 12), LinearProgressIndicator(value: _progress, color: _accent, backgroundColor: Colors.white12), const SizedBox(height: 4), Text('${(_progress! * 100).round()}%', style: const TextStyle(color: _muted, fontSize: 11))],
        ])),
        const SizedBox(height: 14),
        if (_requestEndpoint != null) Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: _surface, borderRadius: BorderRadius.circular(16)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Connection request from $_requestName', style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text('Verify this code on both devices: $_digits', style: const TextStyle(color: _accent, fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: 2)),
          Row(children: [
            Expanded(child: OutlinedButton(onPressed: _busy ? null : () async { await _run('rejectConnection', args: {'endpointId': _requestEndpoint}); if (mounted) setState(() => _requestEndpoint = null); }, child: const Text('Reject'))),
            const SizedBox(width: 10),
            Expanded(child: FilledButton(onPressed: _busy ? null : () async { final id = _requestEndpoint; if (id != null) await _run('acceptConnection', args: {'endpointId': id}); }, style: FilledButton.styleFrom(backgroundColor: _accent, foregroundColor: Colors.black), child: const Text('Accept'))),
          ]),
        ])),
        if (_connectedEndpoint == null && _requestEndpoint == null) ...[
          Row(children: [
            Expanded(child: OutlinedButton.icon(onPressed: _busy ? null : () => _run('startDiscovery'), icon: const Icon(Icons.search_rounded), label: const Text('Send'))),
            const SizedBox(width: 10),
            Expanded(child: FilledButton.icon(onPressed: _busy ? null : () => _run('startReceiving'), icon: const Icon(Icons.south_rounded), label: const Text('Receive'), style: FilledButton.styleFrom(backgroundColor: _accent, foregroundColor: Colors.black))),
          ]),
          if (_devices.isNotEmpty) ...[
            const SizedBox(height: 14), const Text('Nearby devices', style: TextStyle(fontWeight: FontWeight.w700)),
            ..._devices.entries.map((entry) => ListTile(contentPadding: EdgeInsets.zero, leading: const CircleAvatar(backgroundColor: _surface, child: Icon(Icons.phone_android_rounded, color: _accent)), title: Text(entry.value), subtitle: const Text('Tap to connect', style: TextStyle(color: _muted, fontSize: 12)), trailing: const Icon(Icons.chevron_right_rounded), onTap: _busy ? null : () => _run('connect', args: {'endpointId': entry.key}))),
          ],
        ],
        if (_connectedEndpoint != null && widget.files.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text('${widget.files.length} file(s) queued', style: const TextStyle(color: _muted, fontSize: 12))),
        const SizedBox(height: 8),
        const Text('Super Send uses Nearby Connections to establish an encrypted high-bandwidth peer-to-peer link, using Wi-Fi transports when available. Bluetooth may assist discovery; file data travels over the negotiated high-speed link.', style: TextStyle(color: _muted, fontSize: 11, height: 1.35)),
      ]),
    ),
  );
}
