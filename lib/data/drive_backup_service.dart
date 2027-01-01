import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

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

class GoogleDriveSignInResult {
  const GoogleDriveSignInResult({
    required this.ok,
    this.email,
    this.accessToken,
    this.errorMessage,
    this.cancelled = false,
  });

  final bool ok;
  final String? email;
  final String? accessToken;
  final String? errorMessage;
  final bool cancelled;
}

/// Manages one-tap Google Sign-In and automatic token refresh for Drive `appDataFolder`.
class GoogleDriveAuthService {
  GoogleDriveAuthService._();

  static const String driveAppDataScope =
      'https://www.googleapis.com/auth/drive.appdata';
  static const String serverClientId =
      '774154145515-lpt2gfkqmpsl52li2oqcsvprfgkgplmj.apps.googleusercontent.com';

  static bool _initialized = false;
  static GoogleSignInAccount? _cachedAccount;

  static Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await GoogleSignIn.instance.initialize(
      serverClientId: serverClientId,
    );
    _initialized = true;
  }

  /// Launches Google Sign-In and requests only the private `drive.appdata` scope.
  static Future<GoogleDriveSignInResult> signIn({required bool isAr}) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return GoogleDriveSignInResult(
        ok: false,
        errorMessage: isAr
            ? 'تسجيل الدخول المباشر متاح على أندرويد فقط'
            : 'Direct Google Sign-In is available on Android only',
      );
    }
    try {
      await _ensureInitialized();
      final account = await GoogleSignIn.instance.authenticate(
        scopeHint: const [driveAppDataScope],
      );
      _cachedAccount = account;

      final auth = await account.authorizationClient.authorizationForScopes(
            const [driveAppDataScope],
          ) ??
          await account.authorizationClient.authorizeScopes(
            const [driveAppDataScope],
          );

      final token = auth.accessToken.trim();
      if (token.isEmpty) {
        return GoogleDriveSignInResult(
          ok: false,
          errorMessage: isAr
              ? 'تعذر الحصول على صلاحية Google Drive'
              : 'Could not obtain Google Drive access token',
        );
      }

      return GoogleDriveSignInResult(
        ok: true,
        email: account.email,
        accessToken: token,
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return GoogleDriveSignInResult(
          ok: false,
          cancelled: true,
          errorMessage: isAr ? 'تم إلغاء تسجيل الدخول' : 'Sign-in cancelled',
        );
      }
      final detail = e.description ?? e.code.name;
      return GoogleDriveSignInResult(
        ok: false,
        errorMessage: isAr
            ? 'فشل تسجيل الدخول بـ Google ($detail). تأكد من إعداد OAuth Client ID وبصمة SHA-1 في Google Cloud.'
            : 'Google Sign-In failed ($detail). Check OAuth Client ID & SHA-1 in Google Cloud.',
      );
    } catch (e) {
      return GoogleDriveSignInResult(
        ok: false,
        errorMessage: isAr
            ? 'تعذر الاتصال بخدمة Google ($e)'
            : 'Could not connect to Google ($e)',
      );
    }
  }

  /// Attempts to silently refresh the Drive access token without showing UI.
  static Future<String?> refreshTokenSilently() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    try {
      await _ensureInitialized();
      GoogleSignInAccount? account = _cachedAccount;
      if (account == null) {
        final attempt = GoogleSignIn.instance.attemptLightweightAuthentication();
        if (attempt != null) {
          account = await attempt;
          _cachedAccount = account;
        }
      }
      if (account == null) return null;
      final auth = await account.authorizationClient.authorizationForScopes(
        const [driveAppDataScope],
      );
      final token = auth?.accessToken.trim();
      return (token != null && token.isNotEmpty) ? token : null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> signOut() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _ensureInitialized();
      _cachedAccount = null;
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
  }
}

/// Bridges full-app JSON backup & cross-device restore to Google Drive `appDataFolder`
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
