import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Lightweight MethodChannel bridge to update the native Android Home Screen Widget
/// without any external Gradle plugin dependencies.
class HomeWidgetService {
  HomeWidgetService._();

  static const MethodChannel _channel =
      MethodChannel('com.personal.habittracker/widget');

  static Future<void> updateWidget({
    required String title,
    required String subtitle,
    required int doneCount,
    required int totalCount,
    required List<String> pendingLines,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel
          .invokeMethod<void>('updateWidget', {
            'title': title,
            'subtitle': subtitle,
            'doneCount': doneCount,
            'totalCount': totalCount,
            'pending': pendingLines.take(4).join('\n'),
          })
          .timeout(const Duration(seconds: 2));
    } catch (_) {
      // Safe no-op on tests or unsupported platforms.
    }
  }
}
