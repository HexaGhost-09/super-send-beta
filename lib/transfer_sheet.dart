import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'services/transfer_history_service.dart';
import 'theme/app_palette.dart';
import 'widgets/glass.dart';

const _platform = MethodChannel('com.supersend.app/platform');
const _events = EventChannel('com.supersend.app/transfer_events');

class TransferSheet extends StatefulWidget {
  const TransferSheet({
    super.key,
    required this.files,
    this.webShare = false,
  });

  final List<Map<String, String>> files;
  final bool webShare;

  @override
  State<TransferSheet> createState() => _TransferSheetState();
}

class _TransferSheetState extends State<TransferSheet> {
  StreamSubscription<dynamic>? _subscription;
  final Map<String, String> _devices = {};
  final _ipController = TextEditingController();

  String? _connectedEndpoint, _requestEndpoint;
  String _connectedName = '', _requestName = '', _digits = '';
  String _status = 'Choose Find devices or Receive over high-speed Wi-Fi.';
  String? _webShareUrl;
  String? _localAddress;
  String _activeFileName = '';
  double? _progress;
  int _bytesTransferred = 0;
  int _totalBytes = 0;
  int _speedBps = 0;
  bool _busy = false;
  bool _sent = false;
  bool _disconnected = false;
  bool _outgoingRequest = false;
  bool _showDirectIp = false;

  @override
  void initState() {
    super.initState();
    _subscription = _events.receiveBroadcastStream().listen(
      _onEvent,
      onError: (Object e) {
        if (!mounted) return;
        setState(() {
          _connectedEndpoint = null;
          _requestEndpoint = null;
          _sent = false;
          _disconnected = true;
          _status = 'Disconnected. Start again to reconnect.';
        });
      },
    );
    _loadLocalInfo();
    if (widget.webShare && widget.files.isNotEmpty) {
      _startWebShare();
    } else if (widget.files.isNotEmpty) {
      _run('startDiscovery');
    }
  }

  @override
  void dispose() {
    _ipController.dispose();
    _subscription?.cancel();
    _platform.invokeMethod<void>('stopNearby');
    super.dispose();
  }

  Future<void> _loadLocalInfo() async {
    try {
      final info = await _platform.invokeMapMethod<dynamic, dynamic>('getConnectionInfo');
      if (!mounted || info == null) return;
      final ip = info['ip'] as String?;
      final port = info['port'];
      if (ip != null && port != null) {
        setState(() => _localAddress = '$ip:$port');
      }
    } catch (_) {}
  }

  Future<void> _startWebShare() async {
    setState(() {
      _busy = true;
      _status = 'Starting Wi-Fi Web Share server…';
    });
    try {
      final res = await _platform.invokeMapMethod<dynamic, dynamic>(
        'stageWebShare',
        {'files': widget.files},
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _webShareUrl = res?['url'] as String?;
        _status = _webShareUrl != null
            ? 'Open this link in any browser on the same Wi-Fi or Hotspot.'
            : 'Web Share ready.';
      });
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _status = e.message ?? 'Could not start Web Share.';
      });
    }
  }

  void _onEvent(dynamic value) {
    if (value is! Map || !mounted) return;
    final event = value['event'] as String? ?? '';
    setState(() {
      switch (event) {
        case 'deviceFound':
          final id = value['endpointId'] as String?;
          if (id != null && id != _connectedEndpoint) {
            _devices[id] = value['name'] as String? ?? 'Wi-Fi device';
            _status = 'Wi-Fi devices found. Tap one to connect.';
          }
          break;
        case 'deviceLost':
          _devices.remove(value['endpointId']);
          break;
        case 'connectionRequest':
          _requestEndpoint = value['endpointId'] as String?;
          _requestName = value['name'] as String? ?? 'Wi-Fi device';
          _digits = value['digits'] as String? ?? '';
          _outgoingRequest = value['outgoing'] == true;
          _status = _outgoingRequest
              ? 'Waiting for $_requestName to accept (Code: $_digits)…'
              : 'Verify code $_digits and accept connection.';
          break;
        case 'connected':
          _connectedEndpoint = value['endpointId'] as String?;
          final name = value['name'] as String? ?? '';
          _connectedName = name.isNotEmpty
              ? name
              : (_requestName.isNotEmpty ? _requestName : 'Wi-Fi device');
          _requestEndpoint = null;
          _outgoingRequest = false;
          _disconnected = false;
          _busy = false;
          _devices.remove(_connectedEndpoint);
          _status = 'Connected to $_connectedName over Wi-Fi High-Speed.';
          break;
        case 'transferProgress':
          _totalBytes = (value['totalBytes'] as num?)?.toInt() ?? 0;
          _bytesTransferred = (value['bytesTransferred'] as num?)?.toInt() ?? 0;
          _speedBps = (value['speedBytesPerSec'] as num?)?.toInt() ?? 0;
          _activeFileName = value['fileName'] as String? ?? '';
          _progress = _totalBytes > 0
              ? (_bytesTransferred / _totalBytes).clamp(0.0, 1.0)
              : null;
          final dir = value['direction'] == 'incoming' ? 'Receiving' : 'Sending';
          _status = _activeFileName.isNotEmpty
              ? '$dir $_activeFileName…'
              : '$dir files over Wi-Fi…';
          break;
        case 'fileReceived':
          final name = value['name'] as String? ?? 'file';
          final uri = value['uri'] as String? ?? '';
          final size = (value['size'] as num?)?.toInt() ?? 0;
          final mimeType = value['mimeType'] as String? ?? 'application/octet-stream';
          final peerName = value['peerName'] as String? ?? _connectedName;
          _progress = 1;
          _status = 'Saved $name to Downloads/Super Send.';
          TransferHistoryService.addRecord(
            TransferRecord(
              id: '${DateTime.now().microsecondsSinceEpoch}_rx',
              name: name,
              uri: uri,
              mimeType: mimeType,
              size: size,
              direction: 'received',
              peerName: peerName.isEmpty ? 'Wi-Fi Device' : peerName,
              timestampMs: DateTime.now().millisecondsSinceEpoch,
              speedBytesPerSec: _speedBps,
            ),
          );
          break;
        case 'fileSent':
          final name = value['name'] as String? ?? 'file';
          final uri = value['uri'] as String? ?? '';
          final size = (value['size'] as num?)?.toInt() ?? 0;
          final mimeType = value['mimeType'] as String? ?? 'application/octet-stream';
          final peerName = value['peerName'] as String? ?? _connectedName;
          final speed = (value['speedBytesPerSec'] as num?)?.toInt() ?? _speedBps;
          TransferHistoryService.addRecord(
            TransferRecord(
              id: '${DateTime.now().microsecondsSinceEpoch}_tx',
              name: name,
              uri: uri,
              mimeType: mimeType,
              size: size,
              direction: 'sent',
              peerName: peerName.isEmpty ? 'Wi-Fi Device' : peerName,
              timestampMs: DateTime.now().millisecondsSinceEpoch,
              speedBytesPerSec: speed,
            ),
          );
          break;
        case 'transferComplete':
          _progress = 1;
          _busy = false;
          _status = 'High-speed Wi-Fi transfer completed.';
          break;
        case 'connectionFailed':
          _connectedEndpoint = null;
          _requestEndpoint = null;
          _outgoingRequest = false;
          _sent = false;
          _disconnected = true;
          _status = '${value['message'] as String? ?? 'Connection failed.'}';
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
          _outgoingRequest = false;
          _sent = false;
          _disconnected = true;
          _status = 'Disconnected. Start again to reconnect.';
          break;
      }
    });
    if (event == 'connected' && widget.files.isNotEmpty && !_sent) _sendFiles();
  }

  Future<void> _run(String method, {Map<String, Object?> args = const {}}) async {
    setState(() {
      _busy = true;
      _status = method == 'startReceiving'
          ? 'Starting Wi-Fi receiver…'
          : method == 'startDiscovery'
              ? 'Scanning Wi-Fi for Super Send devices…'
              : 'Connecting over Wi-Fi…';
    });
    try {
      await _platform.invokeMethod<Object?>(method, args);
      if (!mounted) return;
      setState(() {
        _busy = false;
        if (method == 'startReceiving') {
          _disconnected = false;
          _status = _localAddress != null
              ? 'Ready to receive on $_localAddress'
              : 'Ready to receive over Wi-Fi. Keep this screen open.';
        } else if (method == 'startDiscovery') {
          _disconnected = false;
          _status = 'Looking for Super Send devices on Wi-Fi…';
        }
      });
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _sent = false;
        if (method != 'sendFiles') {
          _connectedEndpoint = null;
          _requestEndpoint = null;
          _disconnected = true;
          _status = e.message ?? 'Could not start Wi-Fi transfer.';
        } else {
          _status = e.message ?? 'Could not send the selected files. Try again.';
        }
      });
    }
  }

  Future<void> _disconnect() async {
    final endpoint = _connectedEndpoint;
    if (endpoint == null) return;
    setState(() {
      _busy = true;
      _status = 'Disconnecting…';
    });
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
      if (!mounted) return;
      setState(() {
        _busy = false;
        _status = 'Could not disconnect: ${e.message ?? 'Unknown error'}';
      });
    }
  }

  Future<void> _sendFiles() async {
    final endpoint = _connectedEndpoint;
    if (endpoint == null || _sent) return;
    _sent = true;
    await _run('sendFiles', args: {'endpointId': endpoint, 'files': widget.files});
  }

  IconData _iconForFile(Map<String, String> file) {
    final type = file['mimeType'] ?? '';
    if (type.startsWith('image/')) return Icons.image_outlined;
    if (type.startsWith('video/')) return Icons.movie_outlined;
    if (type.startsWith('audio/')) return Icons.audio_file_outlined;
    if (type.contains('android.package-archive')) return Icons.android_rounded;
    if (type.contains('pdf')) return Icons.picture_as_pdf_outlined;
    return Icons.insert_drive_file_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final totalBytes = widget.files.fold<int>(
      0,
      (sum, file) => sum + (int.tryParse(file['size'] ?? '') ?? 0),
    );
    final firstFile = widget.files.isEmpty ? null : widget.files.first;
    final speedLabel = TransferRecord.formatSpeed(_speedBps);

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
            20,
            11,
            20,
            18 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: p.chevron,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.webShare ? 'Share via Wi-Fi Link' : 'Wi-Fi High-Speed',
                          style: ts(context, 22, FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Direct TCP/HTTP streaming — zero Bluetooth.',
                          style: ts(context, 13, FontWeight.w400, color: p.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    style: IconButton.styleFrom(
                      backgroundColor: p.chipClose,
                      foregroundColor: p.textSecondary,
                    ),
                    icon: const Icon(Icons.close_rounded, size: 19),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              GlassCard(
                radius: 23,
                fillOpacity: .68,
                shadowOpacity: 0,
                padding: const EdgeInsets.all(13),
                child: Row(
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: p.accentTint,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        firstFile == null ? Icons.wifi_rounded : _iconForFile(firstFile),
                        color: p.accent,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            firstFile == null
                                ? 'Receive over Wi-Fi'
                                : (firstFile['name'] ?? 'Selected file'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ts(context, 16, FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.files.isEmpty
                                ? (_localAddress != null
                                    ? 'Listening at $_localAddress'
                                    : 'Same Wi-Fi or Mobile Hotspot')
                                : '${widget.files.length} item(s) · ${TransferRecord.formatSize(totalBytes)}',
                            style: ts(context, 13, FontWeight.w400, color: p.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    if (widget.files.isNotEmpty)
                      IconButton(
                        tooltip: 'Share via Browser Link',
                        onPressed: _busy ? null : _startWebShare,
                        icon: Icon(Icons.link_rounded, color: p.accent),
                      ),
                  ],
                ),
              ),
              if (_webShareUrl != null) ...[
                const SizedBox(height: 14),
                GlassCard(
                  radius: 20,
                  fillOpacity: .72,
                  shadowOpacity: 0,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Browser Download Link', style: ts(context, 14, FontWeight.w700)),
                      const SizedBox(height: 6),
                      SelectableText(
                        _webShareUrl!,
                        style: ts(context, 14, FontWeight.w600, color: p.accent),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: _webShareUrl!));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Link copied to clipboard')),
                            );
                          },
                          icon: const Icon(Icons.copy_rounded, size: 18),
                          label: const Text('Copy Link'),
                          style: FilledButton.styleFrom(
                            backgroundColor: p.accent,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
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
                    Row(
                      children: [
                        Icon(
                          _connectedEndpoint != null
                              ? Icons.check_circle_rounded
                              : _disconnected
                                  ? Icons.error_outline_rounded
                                  : Icons.bolt_rounded,
                          color: _connectedEndpoint != null
                              ? p.green
                              : _disconnected
                                  ? p.danger
                                  : p.accent,
                          size: 18,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            _status,
                            style: ts(context, 13, FontWeight.w500, color: p.textPrimary),
                          ),
                        ),
                      ],
                    ),
                    if (_progress != null) ...[
                      const SizedBox(height: 12),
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
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${(_progress! * 100).round()}% · ${TransferRecord.formatSize(_bytesTransferred)} / ${TransferRecord.formatSize(_totalBytes)}',
                            style: ts(context, 11, FontWeight.w600, color: p.textSecondary),
                          ),
                          if (speedLabel.isNotEmpty)
                            Text(
                              speedLabel,
                              style: ts(context, 11, FontWeight.w700, color: p.accent),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (_requestEndpoint != null) ...[
                const SizedBox(height: 14),
                GlassCard(
                  radius: 21,
                  fillOpacity: .70,
                  shadowOpacity: 0,
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _outgoingRequest ? 'Pairing with $_requestName' : 'Connection request',
                        style: ts(context, 16, FontWeight.w700),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        _outgoingRequest
                            ? 'Confirm this code on $_requestName'
                            : 'Request from $_requestName',
                        style: ts(context, 13, FontWeight.w400, color: p.textSecondary),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: Text(
                          _digits,
                          style: ts(context, 26, FontWeight.w700, color: p.accent),
                        ),
                      ),
                      if (!_outgoingRequest) ...[
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _busy
                                    ? null
                                    : () async {
                                        final id = _requestEndpoint;
                                        if (id != null) {
                                          await _run('rejectConnection', args: {'endpointId': id});
                                        }
                                        if (mounted) setState(() => _requestEndpoint = null);
                                      },
                                child: const Text('Reject'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: FilledButton(
                                onPressed: _busy
                                    ? null
                                    : () async {
                                        final id = _requestEndpoint;
                                        if (id != null) {
                                          await _run('acceptConnection', args: {'endpointId': id});
                                        }
                                      },
                                style: FilledButton.styleFrom(
                                  backgroundColor: p.accent,
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text('Accept'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              if (_connectedEndpoint != null) ...[
                const SizedBox(height: 14),
                GlassCard(
                  radius: 20,
                  fillOpacity: .65,
                  shadowOpacity: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: p.greenTint,
                        child: Icon(Icons.wifi_rounded, color: p.green),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_connectedName, style: ts(context, 15, FontWeight.w600)),
                            Text(
                              'Wi-Fi High-Speed Connected',
                              style: ts(context, 12, FontWeight.w500, color: p.green),
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton(
                        onPressed: _busy ? null : _disconnect,
                        child: const Text('Disconnect'),
                      ),
                    ],
                  ),
                ),
              ],
              if (_connectedEndpoint == null && _requestEndpoint == null && !widget.webShare) ...[
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Devices on Wi-Fi', style: ts(context, 17, FontWeight.w700)),
                    TextButton(
                      onPressed: () => setState(() => _showDirectIp = !_showDirectIp),
                      child: Text(_showDirectIp ? 'Hide IP' : 'Enter IP'),
                    ),
                  ],
                ),
                if (_showDirectIp) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: p.surface,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: TextField(
                            controller: _ipController,
                            keyboardType: TextInputType.url,
                            decoration: const InputDecoration(hintText: '192.168.43.1:45456'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: _busy
                            ? null
                            : () => _run('connectDirect', args: {'address': _ipController.text}),
                        style: FilledButton.styleFrom(
                          backgroundColor: p.accent,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Join'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                if (_devices.isEmpty)
                  GlassCard(
                    radius: 20,
                    fillOpacity: .40,
                    shadowOpacity: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 16),
                    child: Row(
                      children: [
                        Icon(Icons.wifi_find_rounded, color: p.textSecondary, size: 22),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Text(
                            'Connect both phones to the same Wi-Fi or Mobile Hotspot, then tap Find devices or Receive.',
                            style: ts(context, 13, FontWeight.w400, color: p.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ..._devices.entries.map(
                    (entry) => Padding(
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
                          subtitle: Text(
                            'Wi-Fi (${entry.key})',
                            style: ts(context, 12, FontWeight.w400, color: p.textSecondary),
                          ),
                          trailing: Icon(Icons.chevron_right_rounded, color: p.chevron),
                          onTap: _busy ? null : () => _run('connect', args: {'endpointId': entry.key}),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _busy ? null : () => _run('startDiscovery'),
                        icon: const Icon(Icons.search_rounded),
                        label: const Text('Find devices'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          foregroundColor: p.accent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _busy ? null : () => _run('startReceiving'),
                        icon: const Icon(Icons.south_rounded),
                        label: const Text('Receive'),
                        style: FilledButton.styleFrom(
                          backgroundColor: p.accent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (_connectedEndpoint != null && widget.files.isNotEmpty && !_sent) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _sendFiles,
                    icon: const Icon(Icons.send_rounded),
                    label: const Text('Send now'),
                    style: FilledButton.styleFrom(
                      backgroundColor: p.accent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.verified_user_outlined, size: 16, color: p.textSecondary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Transfers stream directly over local Wi-Fi / Hotspot TCP. Received files are saved to Downloads/Super Send.',
                      style: ts(context, 11, FontWeight.w400, color: p.textSecondary),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
