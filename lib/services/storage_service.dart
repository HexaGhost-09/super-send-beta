import 'package:flutter/services.dart';

class DeviceStorage {
  const DeviceStorage({required this.totalBytes, required this.availableBytes, required this.usedBytes});
  final int totalBytes, availableBytes, usedBytes;
  double get usedFraction => totalBytes <= 0 ? 0 : (usedBytes / totalBytes).clamp(0.0, 1.0).toDouble();
  static String formatBytes(int bytes) {
    const gib = 1024 * 1024 * 1024;
    final value = bytes / gib;
    return value.toStringAsFixed(value >= 100 ? 0 : 1) + ' GB';
  }
  factory DeviceStorage.fromMap(Map<dynamic, dynamic> value) {
    final total = (value['totalBytes'] as num?)?.toInt() ?? 0;
    final available = (value['availableBytes'] as num?)?.toInt() ?? 0;
    final used = (value['usedBytes'] as num?)?.toInt() ?? (total - available);
    return DeviceStorage(totalBytes: total, availableBytes: available, usedBytes: used);
  }
}

class StorageService {
  static const _channel = MethodChannel('com.supersend.app/platform');
  static Future<DeviceStorage> load() async {
    final result = await _channel.invokeMapMethod<dynamic, dynamic>('getStorageInfo');
    if (result == null) {
      throw PlatformException(code: 'STORAGE_INFO_EMPTY', message: 'Android did not return storage information.');
    }
    return DeviceStorage.fromMap(result);
  }
}