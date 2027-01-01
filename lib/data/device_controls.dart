import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Native Android bridge for:
/// - Keep screen on (`FLAG_KEEP_SCREEN_ON`) during Counter & Focus sessions
/// - Volume button counting inside CounterScreen
/// - Native RTL Arabic PDF generation via Android's `PdfDocument` + `StaticLayout`
class DeviceControls {
  DeviceControls._();

  static const MethodChannel _channel =
      MethodChannel('com.personal.habittracker/device');

  static final StreamController<void> _volumeTapController =
      StreamController<void>.broadcast();
  static bool _handlerRegistered = false;

  static Stream<void> get onVolumeButtonPressed {
    _ensureHandler();
    return _volumeTapController.stream;
  }

  static void _ensureHandler() {
    if (_handlerRegistered || kIsWeb) return;
    _handlerRegistered = true;
    try {
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'onVolumeButton') {
          _volumeTapController.add(null);
        }
      });
    } catch (_) {}
  }

  static Future<void> setKeepScreenOn(bool enabled) async {
    if (kIsWeb) return;
    try {
      await _channel.invokeMethod<void>('setKeepScreenOn', {'enabled': enabled});
    } catch (_) {}
  }

  static Future<void> setVolumeCountingEnabled(bool enabled) async {
    if (kIsWeb) return;
    _ensureHandler();
    try {
      await _channel.invokeMethod<void>(
        'setVolumeCountingEnabled',
        {'enabled': enabled},
      );
    } catch (_) {}
  }

  /// Plays a gentle native Tasbih bead tick ('softBead', 'system', or 'off').
  static Future<void> playTasbihTick(String style) async {
    if (kIsWeb || style == 'off') return;
    try {
      await _channel.invokeMethod<void>('playTasbihTick', {'style': style});
    } catch (_) {}
  }

  /// Renders a native Arabic RTL PDF report into cacheDir and returns the absolute file path.
  static Future<String?> exportArabicPdf({
    required String fileName,
    required String title,
    required String subtitle,
    required List<String> lines,
  }) async {
    if (kIsWeb) return null;
    try {
      return await _channel.invokeMethod<String>('exportArabicPdf', {
        'fileName': fileName,
        'title': title,
        'subtitle': subtitle,
        'lines': lines,
      });
    } catch (_) {
      return null;
    }
  }
}
