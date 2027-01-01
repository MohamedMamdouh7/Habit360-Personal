import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class DriveBackupInfo {
  const DriveBackupInfo({
    required this.exists,
    this.modifiedTime,
    this.sizeBytes,
  });

  final bool exists;
  final String? modifiedTime;
  final int? sizeBytes;
}

/// Bridges full-app encrypted/JSON backup & cross-device restore to Google Drive `appDataFolder`
/// using the existing native Android MethodChannel & WorkManager infrastructure.
class GoogleDriveBackupService {
  GoogleDriveBackupService._();

  static const String fileName = 'habit360_full_backup.json';
  static const MethodChannel _channel =
      MethodChannel('com.personal.habittracker/do7a_sync');

  static String computeHash(String payload) {
    return sha256.convert(utf8.encode(payload)).toString();
  }

  static Future<bool> enqueueUpload({
    required String content,
    required String hash,
    required String accessToken,
    bool force = false,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      final ok = await _channel
          .invokeMethod<bool>('enqueueFullDriveBackup', {
            'fileName': fileName,
            'content': content,
            'hash': hash,
            'accessToken': accessToken.trim(),
            'force': force,
          })
          .timeout(const Duration(seconds: 4));
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> downloadBackup({
    required String accessToken,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    try {
      return await _channel
          .invokeMethod<String>('restoreFullDriveBackup', {
            'fileName': fileName,
            'accessToken': accessToken.trim(),
          })
          .timeout(const Duration(seconds: 20));
    } catch (_) {
      return null;
    }
  }

  static Future<DriveBackupInfo?> getBackupInfo({
    required String accessToken,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    try {
      final map = await _channel
          .invokeMapMethod<String, dynamic>('getDriveBackupInfo', {
            'fileName': fileName,
            'accessToken': accessToken.trim(),
          })
          .timeout(const Duration(seconds: 12));
      if (map == null) return null;
      return DriveBackupInfo(
        exists: map['exists'] as bool? ?? false,
        modifiedTime: map['modifiedTime'] as String?,
        sizeBytes: (map['sizeBytes'] as num?)?.toInt(),
      );
    } catch (_) {
      return null;
    }
  }

  static Future<bool> writeLocalFullBackup(String content) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      final ok = await _channel
          .invokeMethod<bool>('writeLocalFullBackup', {
            'fileName': fileName,
            'content': content,
          })
          .timeout(const Duration(seconds: 5));
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }
}
