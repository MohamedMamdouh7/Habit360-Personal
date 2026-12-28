import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Immutable snapshot matching the exact `habits360_summary.json` contract for Do7a Hub.
class Do7aSummary {
  const Do7aSummary({
    required this.date,
    required this.totalHabits,
    required this.doneToday,
    required this.skippedToday,
    required this.completionPct,
    required this.bestStreak,
    required this.hash,
    required this.updatedAt,
  });

  static const int schemaVersion = 1;
  static const String appId = 'habits360';
  static const String fileName = 'habits360_summary.json';

  final String date;
  final int totalHabits;
  final int doneToday;
  final int skippedToday;
  final int completionPct;
  final int bestStreak;
  final String hash;
  final String updatedAt;

  /// Computes deterministic SHA-256 strictly over the summary fields (excluding `updatedAt` & `hash`).
  static String computeHash({
    required String date,
    required int totalHabits,
    required int doneToday,
    required int skippedToday,
    required int completionPct,
    required int bestStreak,
  }) {
    final canonicalPayload = jsonEncode({
      'schemaVersion': schemaVersion,
      'app': appId,
      'date': date,
      'totalHabits': totalHabits,
      'doneToday': doneToday,
      'skippedToday': skippedToday,
      'completionPct': completionPct,
      'bestStreak': bestStreak,
    });
    return sha256.convert(utf8.encode(canonicalPayload)).toString();
  }

  factory Do7aSummary.build({
    required String date,
    required int totalHabits,
    required int doneToday,
    required int skippedToday,
    required int completionPct,
    required int bestStreak,
    DateTime? now,
  }) {
    final hash = computeHash(
      date: date,
      totalHabits: totalHabits,
      doneToday: doneToday,
      skippedToday: skippedToday,
      completionPct: completionPct,
      bestStreak: bestStreak,
    );
    return Do7aSummary(
      date: date,
      totalHabits: totalHabits,
      doneToday: doneToday,
      skippedToday: skippedToday,
      completionPct: completionPct,
      bestStreak: bestStreak,
      hash: hash,
      updatedAt: (now ?? DateTime.now()).toUtc().toIso8601String(),
    );
  }

  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        'app': appId,
        'updatedAt': updatedAt,
        'hash': hash,
        'date': date,
        'totalHabits': totalHabits,
        'doneToday': doneToday,
        'skippedToday': skippedToday,
        'completionPct': completionPct,
        'bestStreak': bestStreak,
      };

  String toPrettyJson() => const JsonEncoder.withIndent('  ').convert(toJson());
}

enum Do7aSyncStatus {
  synced,
  skippedUnchanged,
  queuedCloud,
  missingFolder,
  missingDriveToken,
  error,
}

class Do7aSyncResult {
  const Do7aSyncResult({
    required this.status,
    this.localWritten = false,
    this.cloudUploaded = false,
    this.cloudQueued = false,
    this.hash = '',
    this.detail,
  });

  final Do7aSyncStatus status;
  final bool localWritten;
  final bool cloudUploaded;
  final bool cloudQueued;
  final String hash;
  final String? detail;
}

/// Platform bridge for SAF local folder persistence + Android WorkManager Google Drive push.
class Do7aSyncService {
  Do7aSyncService._();

  static const MethodChannel _channel =
      MethodChannel('com.personal.habittracker/do7a_sync');

  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<String?> pickSafFolder() async {
    if (!_isAndroid) return null;
    try {
      return await _channel
          .invokeMethod<String>('pickSafFolder')
          .timeout(const Duration(minutes: 2));
    } catch (_) {
      return null;
    }
  }

  static Future<String?> getSafFolderName() async {
    if (!_isAndroid) return null;
    try {
      return await _channel
          .invokeMethod<String>('getSafFolderName')
          .timeout(const Duration(seconds: 2));
    } catch (_) {
      return null;
    }
  }

  static Future<void> clearSafFolder() async {
    if (!_isAndroid) return;
    try {
      await _channel
          .invokeMethod<void>('clearSafFolder')
          .timeout(const Duration(seconds: 2));
    } catch (_) {}
  }

  static Future<bool> writeLocalSummary(
    String jsonContent, {
    String fileName = Do7aSummary.fileName,
  }) async {
    if (!_isAndroid) return false;
    try {
      final ok = await _channel
          .invokeMethod<bool>('writeLocalSummary', {
            'fileName': fileName,
            'content': jsonContent,
          })
          .timeout(const Duration(seconds: 5));
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> enqueueCloudSync({
    required String jsonContent,
    required String hash,
    required String accessToken,
    required bool useAppDataFolder,
  }) async {
    if (!_isAndroid) return false;
    try {
      final ok = await _channel
          .invokeMethod<bool>('enqueueCloudSync', {
            'fileName': Do7aSummary.fileName,
            'content': jsonContent,
            'hash': hash,
            'accessToken': accessToken,
            'useAppDataFolder': useAppDataFolder,
          })
          .timeout(const Duration(seconds: 3));
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }
}
