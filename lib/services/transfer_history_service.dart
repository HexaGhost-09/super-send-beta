import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TransferRecord {
  const TransferRecord({
    required this.id,
    required this.name,
    required this.uri,
    required this.mimeType,
    required this.size,
    required this.direction,
    required this.peerName,
    required this.timestampMs,
    this.speedBytesPerSec = 0,
  });

  final String id;
  final String name;
  final String uri;
  final String mimeType;
  final int size;
  final String direction; // 'sent' | 'received'
  final String peerName;
  final int timestampMs;
  final int speedBytesPerSec;

  bool get isSent => direction == 'sent';

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'uri': uri,
    'mimeType': mimeType,
    'size': size,
    'direction': direction,
    'peerName': peerName,
    'timestampMs': timestampMs,
    'speedBytesPerSec': speedBytesPerSec,
  };

  factory TransferRecord.fromJson(Map<String, dynamic> json) => TransferRecord(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? 'Shared file',
    uri: json['uri'] as String? ?? '',
    mimeType: json['mimeType'] as String? ?? 'application/octet-stream',
    size: (json['size'] as num?)?.toInt() ?? 0,
    direction: json['direction'] as String? ?? 'received',
    peerName: json['peerName'] as String? ?? 'Wi-Fi Device',
    timestampMs: (json['timestampMs'] as num?)?.toInt() ?? 0,
    speedBytesPerSec: (json['speedBytesPerSec'] as num?)?.toInt() ?? 0,
  );

  static String formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    final kb = bytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(0)} KB';
    final mb = kb / 1024;
    if (mb < 1024) return '${mb.toStringAsFixed(mb >= 100 ? 0 : 1)} MB';
    return '${(mb / 1024).toStringAsFixed(2)} GB';
  }

  static String formatSpeed(int bytesPerSec) {
    if (bytesPerSec <= 0) return '';
    final mbps = bytesPerSec / (1024 * 1024);
    if (mbps >= 1) return '${mbps.toStringAsFixed(1)} MB/s';
    final kbps = bytesPerSec / 1024;
    return '${kbps.toStringAsFixed(0)} KB/s';
  }
}

class TransferHistoryService {
  static const _storageKey = 'super_send_transfer_history_v1';
  static const _platform = MethodChannel('com.supersend.app/platform');
  static final ValueNotifier<List<TransferRecord>> records =
      ValueNotifier<List<TransferRecord>>(const []);
  static bool _loaded = false;

  static Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getStringList(_storageKey) ?? const [];
      final parsed = raw
          .map((item) => TransferRecord.fromJson(
              jsonDecode(item) as Map<String, dynamic>))
          .toList();
      records.value = parsed;
    } catch (_) {
      records.value = const [];
    }
  }

  static Future<void> addRecord(TransferRecord record) async {
    await load();
    final next = [record, ...records.value].take(100).toList();
    records.value = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _storageKey,
        next.map((r) => jsonEncode(r.toJson())).toList(),
      );
    } catch (_) {}
  }

  static Future<void> clear() async {
    records.value = const [];
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_storageKey);
    } catch (_) {}
  }

  static Future<void> openFile(TransferRecord record) async {
    if (record.uri.isEmpty) return;
    await _platform.invokeMethod<void>('openFile', {
      'uri': record.uri,
      'mimeType': record.mimeType,
    });
  }
}
