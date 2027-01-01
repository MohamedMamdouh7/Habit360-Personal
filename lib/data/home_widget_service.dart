import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Lightweight MethodChannel bridge to update the native Android Home Screen Widget,
/// pull widget quick-complete actions, and read App Shortcut launch routes.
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
    String? topPendingHabitId,
    String? topPendingHabitTitle,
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
            'topHabitId': topPendingHabitId ?? '',
            'topHabitTitle': topPendingHabitTitle ?? '',
          })
          .timeout(const Duration(seconds: 2));
    } catch (_) {
      // Safe no-op on tests or unsupported platforms.
    }
  }

  /// Returns and clears any habit IDs completed from the home screen widget button.
  static Future<List<String>> consumePendingWidgetCompletions() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return const [];
    }
    try {
      final res = await _channel
          .invokeListMethod<String>('consumePendingWidgetCompletions')
          .timeout(const Duration(seconds: 2));
      return res ?? const [];
    } catch (_) {
      return const [];
    }
  }

  /// Returns and clears an App Shortcut launch target ('new_habit', 'focus', 'todos').
  static Future<String?> consumeLaunchRoute() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    try {
      return await _channel
          .invokeMethod<String>('consumeLaunchRoute')
          .timeout(const Duration(seconds: 2));
    } catch (_) {
      return null;
    }
  }

  static Future<void> updateTasbihWidget({
    required String habitId,
    required String title,
    required String dhikr,
    required int remaining,
    required int target,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel
          .invokeMethod<void>('updateTasbihWidget', {
            'habitId': habitId,
            'title': title,
            'dhikr': dhikr,
            'remaining': remaining,
            'target': target,
          })
          .timeout(const Duration(seconds: 2));
    } catch (_) {}
  }

  /// Returns map of `{habitId: tapCount}` queued by the native Tasbih Home Widget.
  static Future<Map<String, int>> consumePendingTasbihTaps() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return const {};
    }
    try {
      final raw = await _channel
          .invokeMapMethod<String, dynamic>('consumePendingTasbihTaps')
          .timeout(const Duration(seconds: 2));
      if (raw == null) return const {};
      return raw.map((k, v) => MapEntry(k, (v as num?)?.toInt() ?? 0));
    } catch (_) {
      return const {};
    }
  }
}
